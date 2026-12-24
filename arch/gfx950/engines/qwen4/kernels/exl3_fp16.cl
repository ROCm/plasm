// Copyright (C) 2026 Advanced Micro Devices, Inc.
// SPDX-License-Identifier: MIT
//
// Kernels for EXL3's FP16 trellis format (the 4.36 bpw checkpoint) of the gfx950 qwen4 engine
// (wave64). make exl3-import compiles this file and writes kernels/k_exl3_*.asm. Work split and
// launches as in exl3_i8.cl.
//
// The arithmetic is that of arch/gfx1201/engines/qwen4-exl3/kernels/k_exl3_*.asm:
//   weight[t] = s * (1024 + sum of the 4 bytes of state(t) * 0x83DCD12D) + b, s and b the FP16 values 0x1EEE and
//     0xC931, where state(t) is a 16-bit window that moves BITS bits per weight through the 16x16 tile's
//     tail-biting bit stream (gfx1201 rounds each weight to FP16; here it stays exact);
//   y = svh * H128(W^T H128(x * suh)) / 128.
// The weight is linear in the byte sum S, so the products are integers: q = rint(H128(x * suh) * XQ / amax)
// (14 bits and sign), sum over a block of q * weight = s * (sum q S + c/s * sum q).
// The trellis is decoded while it is read.
//
// Work split: one workgroup = 128 output columns x 256 inputs (2 blocks), 4 waves: wave & 1 = which 64
// columns, wave >> 1 = which block. The K / 256 workgroups of one column block write partial sums and
// count themselves; the last one adds them, transforms and stores. Their ids differ by multiples of
// 8, so they run on one XCD and exchange through its L2.
// Every phase issues all its loads before it waits for any of them. Launches do not overlap on this
// GPU, so products that can run at the same time share one launch.
#pragma OPENCL EXTENSION cl_khr_fp16 : enable
#pragma OPENCL EXTENSION cl_khr_int64_base_atomics : enable
typedef uint u32;
typedef __global const u32 *gu;
typedef __global float *gf;
typedef __global const float *gcf;
typedef __global float4 *gf4;
typedef __global const float4 *gcf4;
typedef __global const half4 *gh4;
typedef __local float *lf;
typedef __local float4 *lf4;
typedef char4 __attribute__((aligned(2))) char4u;

#define WI() __builtin_amdgcn_workitem_id_x()
#define WG() __builtin_amdgcn_workgroup_id_x()
#define UNROLL(n) __attribute__((opencl_unroll_hint(n)))
#define KERNEL __kernel __attribute__((reqd_work_group_size(256, 1, 1))) void
#define FN static inline __attribute__((always_inline))
#define F4(h) __builtin_convertvector(h, float4)
#define MUL32 0x83DCD12Du
#define XQ 16000.0f                      /* 64 * 2 terms of XQ * 1020 fit in 31 bits */
#define WS (1.732421875f / 256)          /* 0x1EEE */
#define CS (-3.453125f / WS)             /* (1024 s + b) / s = -510.27 */
#define OUT_SCALE (WS / 128 / XQ)
#define MLOG2E as_float(0xBFB8AA3Bu)
#define SIGM(v) __builtin_amdgcn_rcpf(1.0f + __builtin_exp2f((v) * MLOG2E))
/* load / address with a uniform 64-bit base and a 32-bit byte offset per lane: one VGPR per address */
#define AT(type, base, off) (*(type)((ulong)(base) + (ulong)(u32)(off)))
#define CTR 128                          /* bytes between counters: one L2 line each */

FN void lbar(void)
{
	__builtin_amdgcn_fence(__ATOMIC_SEQ_CST, "workgroup", "local");
	__builtin_amdgcn_s_barrier();
}

/* Row t of an activation buffer: rows 4..7 (half 1 of the B = 8 verify) sit h1 bytes further. */
FN u32 row(u32 t, u32 stride, u32 h1) { return (t & 3) * stride + (t >> 2) * h1; } /* byte offset */

/* ---- trellis decode ---- */

typedef __global const uint2 *gu2;
typedef __global const uint3 *gu3;
typedef __global const uint4 *gu4;

/* byte sums of two consecutive windows, 16 bits each */
FN u32 s2(u32 st0, u32 st1)
{
	return __builtin_amdgcn_sad_hi_u8(st1 * MUL32, 0, __builtin_amdgcn_sad_u8(st0 * MUL32, 0, 0));
}

#define LO(x) ((x) & 0xffffu)
#define HI(x) ((x) >> 16)
#define BF(x, s) (((x) >> (s)) & 0xffffu)
#define AB(a, b, n) __builtin_amdgcn_alignbit(a, b, n)
#define PM(a, b, sel) __builtin_amdgcn_perm(a, b, sel)
#define ROR(v, n) __builtin_amdgcn_update_dpp(v, v, 0x120 + (n), 0xf, 0xf, 1) /* lane i <- i-n in its row of 16 */
#define SWAP1(v) __builtin_amdgcn_update_dpp(v, v, 0xB1, 0xf, 0xf, 1)          /* lane i <- i^1 */

typedef struct { uint4 w[8]; } wt;

/* A lane m of 16 holds the 16 weights 16 m .. 16 m + 15 of a tile: columns m / 2 and m / 2 + 8, inputs
 * 4 (m & 1) + 0..3 and 8 more. Issues the loads of one block: 8 tiles along K, kstep bytes apart. */
FN void load_w(wt *w, ulong base, u32 off, u32 kstep, const int bits)
{
	u32 m = WI() & 15;
	UNROLL(8) for (u32 k = 0; k < 8; k++)
	{
		ulong b = base + k * kstep;
		if (bits == 4)
			w->w[k].xy = AT(gu2, b, off + m * 8);
		else if (bits == 5) {
			typedef __global const struct { u32 a, b, c; } __attribute__((packed, aligned(4))) *g3;
			w->w[k].xyz = (uint3)(AT(g3, b, off + m * 5 / 2 * 4).a, AT(g3, b, off + m * 5 / 2 * 4).b, AT(g3, b, off + m * 5 / 2 * 4).c);
		} else
			w->w[k] = AT(gu4, b, off + m * 16);
	}
}

/* d[0..3]: weights 0..7 of the lane, d[4..7]: 8..15, two per word */
FN void decode(uint4 w, const int bits, u32 *d)
{
	if (bits == 4) {
		UNROLL(2) for (u32 i = 0; i < 2; i++)
		{
			u32 cur = i ? w.y : w.x, prev = i ? w.x : ROR(w.y, 1), a = AB(prev, cur, 12), b = AB(prev, cur, 8), c = AB(prev, cur, 4);
			d[4 * i] = s2(HI(a), HI(b));
			d[4 * i + 1] = s2(HI(c), HI(cur));
			d[4 * i + 2] = s2(LO(a), LO(b));
			d[4 * i + 3] = s2(LO(c), LO(cur));
		}
	} else if (bits == 8) {
		UNROLL(2) for (u32 i = 0; i < 2; i++)
		{
			u32 a = i ? w.z : w.x, b = i ? w.w : w.y, p = i ? w.y : ROR(w.w, 1), pa = AB(p, a, 8), ab = AB(a, b, 8);
			d[4 * i] = s2(HI(pa), HI(a));
			d[4 * i + 1] = s2(LO(pa), LO(a));
			d[4 * i + 2] = s2(HI(ab), HI(b));
			d[4 * i + 3] = s2(LO(ab), LO(b));
		}
	} else { /* 80 bits per lane; odd lanes start in the middle of their first word */
		bool odd = WI() & 1;
		u32 sel = odd ? 0x03020100u : 0x05040302u, x2 = PM(w.y, w.z, sel), x1 = PM(w.x, w.y, sel);
		u32 x0 = PM(ROR(x2, 1), w.x, odd ? 0x05040100u : 0x05040302u), m0 = AB(x0, x1, 16), m1 = AB(x1, x2, 16);
		d[0] = s2(BF(x0, 11), BF(x0, 6));
		d[1] = s2(BF(x0, 1), BF(m0, 12));
		d[2] = s2(BF(m0, 7), BF(m0, 2));
		d[3] = s2(BF(x1, 13), BF(x1, 8));
		d[4] = s2(BF(x1, 3), BF(m1, 14));
		d[5] = s2(BF(m1, 9), BF(m1, 4));
		d[6] = s2(BF(x2, 15), BF(x2, 10));
		d[7] = s2(BF(x2, 5), LO(x2));
	}
}

#define DOT2(a, b, c) __builtin_amdgcn_sdot2(as_short2(a), as_short2(b), c, 0)

/* sum[t] += amax[t] * sum_k q[t][k] * (S + c/s)[k][column of this lane] over one block of 128 inputs.
 * q: LDS words [token][64], inputs of every tile in the order 0-3 8-11 4-7 12-15; sq: sum of q per token.
 * Column of a lane: tile * 16 + m / 2 + 8 (m & 1). */
FN void block_dot(const wt *w, const int bits, __local const u32 *q, __local const float *amax, __local const int *sq,
		  const u32 nt, float *sum)
{
	int a0[8] = {0, 0, 0, 0, 0, 0, 0, 0}, a1[8] = {0, 0, 0, 0, 0, 0, 0, 0};
	u32 m = WI() & 15;
	UNROLL(8) for (u32 k = 0; k < 8; k++)
	{
		u32 d[8];
		decode(w->w[k], bits, d);
		UNROLL(8) for (u32 t = 0; t < nt; t++)
		{
			uint4 x = *(__local const uint4 *)(q + t * 64 + k * 8 + (m & 1) * 4);
			a0[t] = DOT2(d[0], x.x, a0[t]);
			a0[t] = DOT2(d[1], x.z, a0[t]);
			a0[t] = DOT2(d[4], x.y, a0[t]);
			a0[t] = DOT2(d[5], x.w, a0[t]);
			a1[t] = DOT2(d[2], x.x, a1[t]);
			a1[t] = DOT2(d[3], x.z, a1[t]);
			a1[t] = DOT2(d[6], x.y, a1[t]);
			a1[t] = DOT2(d[7], x.w, a1[t]);
		}
	}
	UNROLL(8) for (u32 t = 0; t < nt; t++)
	{
		int keep = (m & 1) ? a1[t] : a0[t], give = (m & 1) ? a0[t] : a1[t], z = sq[t];
		keep += SWAP1(give) - 510 * z;
		sum[t] += ((float)keep + (CS + 510.0f) * (float)z) * amax[t];
	}
}
/* where this lane's sum goes in a row of 128 (or, per wave, 64) columns */
#define COL(i) (((i) & ~15u) | (((i) & 15) >> 1) | ((i) & 1) << 3)

/* block_dot for n tokens, rounded up to 1, 2, 4 or 8 (the extra rows give values nobody reads) */
FN void dot_n(const wt *w, const int bits, __local const u32 *q, __local const float *amax, __local const int *sq, u32 n, float *sum)
{
	if (n > 4)
		block_dot(w, bits, q, amax, sq, 8, sum);
	else if (n > 2)
		block_dot(w, bits, q, amax, sq, 4, sum);
	else if (n > 1)
		block_dot(w, bits, q, amax, sq, 2, sum);
	else
		block_dot(w, bits, q, amax, sq, 1, sum);
}

/* ---- Hadamard transform of rows of 128 in LDS, unnormalized: radix 8 (r8: 8 consecutive values,
 * from registers), a barrier, then radix 16 (r16). ---- */

FN void r8(lf4 p, float4 x, float4 y)
{
	float4 s = x + y, d = x - y;
	s = (float4)(s.xy + s.zw, s.xy - s.zw);
	d = (float4)(d.xy + d.zw, d.xy - d.zw);
	p[0] = (float4)(s.x + s.y, s.x - s.y, s.z + s.w, s.z - s.w);
	p[1] = (float4)(d.x + d.y, d.x - d.y, d.z + d.w, d.z - d.w);
}

/* mx (if not 0): max |value| of each of a row's 8 column groups */
FN void r16(lf a, u32 m, lf mx)
{
	lbar();
	for (u32 id = WI(); id < m * 8; id += 256) {
		lf p = a + (id >> 3) * 128 + (id & 7);
		float v[16];
		UNROLL(16) for (int i = 0; i < 16; i++) v[i] = p[i * 8];
		UNROLL(4) for (int l = 1; l < 16; l <<= 1) UNROLL(16) for (int i = 0; i < 16; i++) if (!(i & l))
		{
			float x = v[i], y = v[i | l];
			v[i] = x + y;
			v[i | l] = x - y;
		}
		UNROLL(16) for (int i = 0; i < 16; i++) p[i * 8] = v[i];
		if (mx) {
			float x = 0;
			UNROLL(16) for (int i = 0; i < 16; i++) x = __builtin_fmaxf(x, __builtin_fabsf(v[i]));
			mx[id] = x;
		}
	}
	lbar();
}

/* a: m rows of 128 floats after r8 of x * suh. Finishes the transform and leaves int16 rows (64 words, the
 * inputs of every 16 in the order 0-3 8-11 4-7 12-15) in q, their sums in sq and amax per row. */
FN void quant(lf a, __local u32 *q, lf amax, __local int *sq, lf mx, u32 m)
{
	if (WI() < m)
		sq[WI()] = 0;
	r16(a, m, mx);
	for (u32 id = WI(); id < m * 32; id += 256) {
		lf4 g = (lf4)(mx + (id >> 5) * 8);
		float4 v = ((lf4)a)[id], g0 = g[0], g1 = g[1];
		float x = as_float(0x2B8CBCCCu); /* 1e-12 */
		x = __builtin_fmaxf(__builtin_fmaxf(__builtin_fmaxf(g0.x, g0.y), __builtin_fmaxf(g0.z, g0.w)), x);
		x = __builtin_fmaxf(__builtin_fmaxf(__builtin_fmaxf(g1.x, g1.y), __builtin_fmaxf(g1.z, g1.w)), x);
		v *= XQ * __builtin_amdgcn_rcpf(x);
		int i0 = (int)__builtin_rintf(v.x), i1 = (int)__builtin_rintf(v.y), i2 = (int)__builtin_rintf(v.z), i3 = (int)__builtin_rintf(v.w);
		u32 d = (id & ~3u) | (id & 1) << 1 | (id >> 1 & 1);
		((__local uint2 *)q)[d] = (uint2)(((u32)i0 & 0xffff) | (u32)i1 << 16, ((u32)i2 & 0xffff) | (u32)i3 << 16);
		__opencl_atomic_fetch_add((__local atomic_int *)&sq[id >> 5], i0 + i1 + i2 + i3, __ATOMIC_RELAXED, __OPENCL_MEMORY_SCOPE_WORK_GROUP);
		if (!(id & 31))
			amax[id >> 5] = x;
	}
	lbar();
}

/* a partial sum: read only on this XCD, so it may stay in its L2 */
FN void put_part(ulong base, u32 off, float4 v)
{
	/* s_nop: the store still reads v for two cycles, which the compiler cannot know */
	__asm__ volatile("global_store_dwordx4 %0, %1, %2\n\ts_nop 1" :: "v"(off), "v"(v), "s"(base) : "memory");
}

/* Counts this workgroup in at ctr, after all its stores reached the XCD's L2; true for the last of s,
 * which may then read what the others stored, and which sets the counter back to 0. */
FN bool last_in(ulong ctr, u32 s, __local u32 *flag)
{
	__asm__ volatile("s_waitcnt vmcnt(0)" ::: "memory");
	lbar();
	if (WI() == 0) {
		__global atomic_uint *c = (__global atomic_uint *)ctr;
		bool l = __opencl_atomic_fetch_add(c, 1u, __ATOMIC_RELAXED, __OPENCL_MEMORY_SCOPE_DEVICE) == s - 1;
		if (l)
			__opencl_atomic_store(c, 0u, __ATOMIC_RELAXED, __OPENCL_MEMORY_SCOPE_DEVICE);
		*flag = l;
	}
	lbar();
	bool r = __builtin_amdgcn_readfirstlane(*flag);
	if (r)
		__asm__ volatile("buffer_inv" ::: "memory"); /* the vector L1 may hold old partial sums; they are in this XCD's L2 */
	return r;
}

/* x, y = sum of n partial rows' float4 pair at p + off, step bytes apart (all loads first) */
FN void psum(ulong p, u32 off, u32 step, const u32 n, float4 *x, float4 *y)
{
	float4 v[32];
	UNROLL(16) for (u32 i = 0; i < n; i++)
	{
		v[2 * i] = AT(gcf4, p + i * step, off);
		v[2 * i + 1] = AT(gcf4, p + i * step + 16, off);
	}
	UNROLL(16) for (u32 i = 1; i < n; i++)
	{
		v[0] += v[2 * i];
		v[1] += v[2 * i + 1];
	}
	*x = v[0];
	*y = v[1];
}

/* ---- dense matrix-vector products, nt = 1 or 8 tokens ---- */

#define MV_LDS(nt)                                                                                                      \
	__local float4 la[2 * nt * 32];                                                                                  \
	__local uint4 lq[2 * nt * 16];                                                                                   \
	__local float4 lmx[2 * nt * 2];                                                                                  \
	__local float amax[2 * nt]; __local int sq[2 * nt];                                                                                      \
	__local u32 flag;

typedef struct { u32 nb, s, S; ulong base; u32 off, kstep; } split;

/* workgroup id -> column block, input split and weight address; false: no work */
FN bool mv_split(split *p, u32 id, ulong tr, u32 nbs, u32 K, const int bits)
{
	u32 wi = WI(), G = nbs < 8 ? 8 : nbs;
	p->nb = id & (G - 1);
	p->s = id >> __builtin_ctz(G);
	p->S = K >> 8;
	p->kstep = nbs * 8 * bits * 32;
	p->base = tr + (ulong)(p->s * 16) * p->kstep + p->nb * 8 * bits * 32;
	p->off = (wi >> 7) * 8 * p->kstep + ((wi >> 4) & 7) * bits * 32;
	return p->nb < nbs;
}

/* the part after r8 of the inputs: quantize, multiply, combine the splits, transform, store */
FN void mv_tail(const split *p, const wt *w, const int bits, ulong y, u32 ys, u32 h1, half4 vh, ulong part, ulong ctr,
		const u32 nt, lf4 la, __local u32 *q, lf amax, __local int *sq, lf mx, __local u32 *flag)
{
	u32 wi = WI(), b = wi >> 7, S = p->S;
	lf a = (lf)la;
	quant(a, q, amax, sq, mx, nt * 2);
	float sum[8] = {0, 0, 0, 0, 0, 0, 0, 0};
	block_dot(w, bits, q + b * nt * 64, amax + b * nt, sq + b * nt, nt, sum);
	UNROLL(8) for (u32 t = 0; t < nt; t++) a[(b * nt + t) * 128 + COL(wi & 127)] = sum[t];
	lbar();
	part += p->nb * S * 4096;
	if (wi < nt * 32)
		put_part(part + p->s * 4096, wi * 16, la[wi] + la[nt * 32 + wi]);
	if (!last_in(ctr + p->nb * CTR, S, flag))
		return;
	if (wi < nt * 16) {
		float4 x0, x1;
		if (S == 8)
			psum(part, wi * 32, 4096, 8, &x0, &x1);
		else if (S == 16)
			psum(part, wi * 32, 4096, 16, &x0, &x1);
		else
			psum(part, wi * 32, 4096, 2, &x0, &x1);
		r8(la + wi * 2, x0, x1);
	}
	r16(a, nt, 0);
	if (wi < nt * 32)
		AT(gf4, y + p->nb * 512, row(wi >> 5, ys, h1) + (wi & 31) * 16) = la[wi] * OUT_SCALE * F4(vh);
}

/* y = W x. Workgroup ids 0 .. max(nbs, 8) * K / 256 - 1. */
FN void mv(u32 id, ulong y, ulong tr, ulong x, ulong svh, ulong suh, ulong part, ulong ctr, u32 nbs, u32 K, u32 ys, u32 xs,
	   u32 h1, const u32 nt, const int bits, lf4 la, __local u32 *q, lf amax, __local int *sq, lf mx, __local u32 *flag)
{
	split p;
	if (!mv_split(&p, id, tr, nbs, K, bits))
		return;
	u32 wi = WI();
	float4 x0, x1;
	half4 s0, s1, vh;
	if (wi < nt * 32) { /* 16 groups of 8 values per row; rows: block * nt + token */
		u32 r = wi >> 4, k4 = (r / nt) * 32 + (wi & 15) * 2, o = row(r % nt, xs, h1) + k4 * 16;
		ulong xb = x + p.s * 1024, sb = suh + p.s * 512;
		x0 = AT(gcf4, xb, o);
		x1 = AT(gcf4, xb + 16, o);
		s0 = AT(gh4, sb, k4 * 8);
		s1 = AT(gh4, sb + 8, k4 * 8);
		vh = AT(gh4, svh + p.nb * 256, (wi & 31) * 8);
	}
	wt w;
	load_w(&w, p.base, p.off, p.kstep, bits);
	if (wi < nt * 32)
		r8(la + wi * 2, x0 * F4(s0), x1 * F4(s1));
	mv_tail(&p, &w, bits, y, ys, h1, vh, part, ctr, nt, la, q, amax, sq, mx, flag);
}

#define MV(name, nt, bits)                                                                                              \
	KERNEL name(ulong y, ulong tr, ulong x, ulong svh, ulong suh, ulong part, ulong ctr, u32 nbs, u32 K, u32 ys,     \
		    u32 xs, u32 h1)                                                                                      \
	{                                                                                                                \
		MV_LDS(nt)                                                                                               \
		mv(WG(), y, tr, x, svh, suh, part, ctr, nbs, K, ys, xs, h1, nt, bits, la, (__local u32 *)lq, amax, sq,    \
		   (lf)lmx, &flag);                                                                                      \
	}
MV(exl3_k8_b8, 8, 8)
MV(exl3_k8_b1, 1, 8)

/* y[t][r] = row r of a Q8_0 matrix (2048 columns, blocks of {half d; char q[32]}) times x[t], 8 tokens */
FN void q8_row(ulong x, ulong w, ulong y, u32 r, u32 h1, lf s, lf s2)
{
	u32 wi = WI();
	w += r * 2176ul;
	u32 b = (wi >> 2) * 34, o = b + (wi & 3) * 8;
	half d = AT(__global const half *, w, b);
	char4 q0 = AT(__global const char4u *, w + 2, o), q1 = AT(__global const char4u *, w + 6, o);
	float4 v[16];
	UNROLL(8) for (u32 t = 0; t < 8; t++)
	{
		ulong xb = x + (t & 3) * 8192 + (ulong)(t >> 2) * h1;
		v[2 * t] = AT(gcf4, xb, wi * 32);
		v[2 * t + 1] = AT(gcf4, xb + 16, wi * 32);
	}
	float4 f0 = F4(q0), f1 = F4(q1);
	UNROLL(8) for (u32 t = 0; t < 8; t++)
	{
		float4 m = v[2 * t] * f0 + v[2 * t + 1] * f1;
		s[t * 256 + wi] = (m.x + m.y + m.z + m.w) * (float)d;
	}
	lbar();
	if (wi < 128) {
		lf4 p = (lf4)(s + wi * 16);
		float4 m = p[0] + p[1] + p[2] + p[3];
		s2[wi] = m.x + m.y + m.z + m.w;
	}
	lbar();
	if (wi < 8) {
		lf4 p = (lf4)(s2 + wi * 16);
		float4 m = p[0] + p[1] + p[2] + p[3];
		AT(gf, y + r * 4, row(wi, 256, h1)) = m.x + m.y + m.z + m.w;
	}
}

/* GDN inputs, 8 tokens, 832 workgroups: 0..511 q k v (y + 0, 8192 columns), 512..767 z (y + 32768, 4096),
 * 768..831 beta and alpha (Q8_0, 64 rows -> yba). Row stride of y: 49152. */
KERNEL exl3_qz_b8(ulong x, ulong y, ulong tra, ulong va, ulong ua, ulong trb, ulong vb, ulong ub, ulong ba, ulong yba,
	     ulong part, ulong ctr, u32 h1)
{
	MV_LDS(8)
	u32 g = WG();
	if (g >= 768) {
		q8_row(x, ba, yba, g - 768, h1, (lf)la, (lf)lmx);
		return;
	}
	u32 id = g, nbs = 64;
	if (g >= 512) {
		id = g - 512;
		nbs = 32;
		y += 32768;
		tra = trb;
		va = vb;
		ua = ub;
		part += 2 << 20;
		ctr += 64 * CTR;
	}
	mv(id, y, tra, x, va, ua, part, ctr, nbs, 2048, 49152, 8192, h1, 8, 8, la, (__local u32 *)lq, amax, sq, (lf)lmx, &flag);
}

/* Attention inputs, 8 tokens, 576 workgroups: 0..511 q, then k on XCDs 0-3 and v on 4-7 (8 bits). */
KERNEL exl3_qkv_b8(ulong x, ulong yq, ulong trq, ulong vq, ulong uq, ulong yk, ulong trk, ulong vk, ulong uk, ulong yv,
	      ulong trv, ulong vv, ulong uv, ulong part, ulong ctr, u32 h1)
{
	MV_LDS(8)
	u32 g = WG();
	if (g < 512) {
		mv(g, yq, trq, x, vq, uq, part, ctr, 64, 2048, 32768, 8192, h1, 8, 8, la, (__local u32 *)lq, amax, sq, (lf)lmx, &flag);
		return;
	}
	g -= 512;
	ctr += (64 + (g & 4)) * CTR;
	part += (64 + (g & 4)) * 8 * 4096;
	if (g & 4) {
		yk = yv;
		trk = trv;
		vk = vv;
		uk = uv;
	}
	mv(g & ~4u, yk, trk, x, vk, uk, part, ctr, 4, 2048, 2048, 8192, h1, 8, 8, la, (__local u32 *)lq, amax, sq, (lf)lmx, &flag);
}

/* GDN output, 8 tokens, 256 workgroups: x = RMSNorm(out) * norm * sigmoid(z) per head (128 values = one
 * input block; out at conv + t * 32768 + 16384, z rows 49152 apart), then y = W x (8 bits, 4096 -> 2048). */
KERNEL exl3_gate_out_b8(ulong y, ulong tr, ulong conv, ulong z, ulong norm, ulong svh, ulong suh, ulong part, ulong ctr, u32 h1)
{
	MV_LDS(8)
	u32 wi = WI(), t = (wi >> 4) & 7;
	split p;
	mv_split(&p, WG(), tr, 16, 4096, 8);
	u32 j = (wi & 15) * 32, k = (wi >> 7) * 512 + j; /* bytes of f32 */
	ulong ob = conv + 16384 + p.s * 1024, zb = z + p.s * 1024, sb = suh + p.s * 512;
	u32 oo = row(t, 32768, h1) + k, zo = row(t, 49152, h1) + k;
	float4 o0 = AT(gcf4, ob, oo), o1 = AT(gcf4, ob + 16, oo), z0 = AT(gcf4, zb, zo), z1 = AT(gcf4, zb + 16, zo),
	       n0 = AT(gcf4, norm, j), n1 = AT(gcf4, norm + 16, j);
	half4 s0 = AT(gh4, sb, k / 2), s1 = AT(gh4, sb + 8, k / 2), vh = AT(gh4, svh + p.nb * 256, (wi & 31) * 8);
	wt w;
	load_w(&w, p.base, p.off, p.kstep, 8);
	float4 m = o0 * o0 + o1 * o1;
	float ss = m.x + m.y + m.z + m.w; /* the 16 lanes of a DPP row hold one (block, token) */
	ss += ROR(ss, 8);
	ss += ROR(ss, 4);
	ss += ROR(ss, 2);
	ss += ROR(ss, 1);
	float r = __builtin_amdgcn_rsqf(ss * (1.0f / 128) + as_float(0x358637BDu));
#define GATE(v) (float4)(SIGM(v.x), SIGM(v.y), SIGM(v.z), SIGM(v.w))
	r8(la + wi * 2, o0 * r * n0 * GATE(z0) * F4(s0), o1 * r * n1 * GATE(z1) * F4(s1));
	mv_tail(&p, &w, 8, y, 8192, h1, vh, part, ctr, 8, la, (__local u32 *)lq, amax, sq, (lf)lmx, &flag);
}

/* ---- experts ---- */

typedef struct { u32 id, rank, n; bool first; } elist;

/* The experts nt tokens use, each once, in order of first use. Lane = token * 8 + slot: id = its expert,
 * first = nobody before it uses that expert, rank = number of experts before it, n = how many in all. */
FN void scan_ids(elist *l, ulong ids, u32 nt, u32 h1, __local uint4 *tab)
{
	u32 wi = WI(), lane = wi & 63, id = ~0u, f = 255;
	bool on = lane < nt * 8;
	if (on)
		id = AT(gu, ids, row(lane >> 3, 32, h1) + (lane & 7) * 4);
	__local atomic_uint *t = (__local atomic_uint *)(tab + (wi & 192)); /* one table of 256 per wave */
	tab[wi] = (uint4)(255u);
	if (on) {
		__opencl_atomic_fetch_min(&t[id], lane, __ATOMIC_RELAXED, __OPENCL_MEMORY_SCOPE_WORK_GROUP);
		f = __opencl_atomic_load(&t[id], __ATOMIC_RELAXED, __OPENCL_MEMORY_SCOPE_WORK_GROUP);
	}
	l->id = id;
	l->first = f == lane;
	ulong m = __builtin_amdgcn_ballot_w64(l->first);
	l->rank = __builtin_amdgcn_mbcnt_hi((u32)(m >> 32), __builtin_amdgcn_mbcnt_lo((u32)m, 0));
	l->n = (u32)__builtin_popcountl(m);
}

/* Expert number u < n: its id; the *na tokens that use it: tok (4 bits each) and slot (its position in
 * the token's top 8, 4 bits each). */
FN u32 pick(const elist *l, u32 u, u32 *na, u32 *tok, u32 *slot)
{
	ulong m = __builtin_amdgcn_ballot_w64(l->first && l->rank == u);
	u32 e = __builtin_amdgcn_readlane(l->id, (u32)__builtin_ctzl(m)), n = 0, a = 0, b = 0;
	m = __builtin_amdgcn_ballot_w64(l->id == e);
	for (; m; m &= m - 1, n++) {
		u32 i = (u32)__builtin_ctzl(m);
		a |= (i >> 3) << (n * 4);
		b |= (i & 7) << (n * 4);
	}
	*na = n;
	*tok = a;
	*slot = b;
	return e;
}

/* Gate and up, SwiGLU: out[token][slot][512] = silu(gate) * up for every expert in use, and out2[token][512]
 * for the shared expert (the *2 pointers), which comes after them in the list. Workgroups:
 * 8 * (4 * (8 * nt + 1) rounded up to 8): XCD = id % 8, and on every XCD the 8 input splits of (list entry
 * u, column block nb) in a row, so the entries in use spread over all CUs. */
FN void gu_body(const int EB, ulong out, ulong gtr, ulong utr, ulong gsu, ulong gsv, ulong usu, ulong usv, ulong x, ulong ids, ulong part,
	     ulong ctr, ulong out2, ulong gtr2, ulong utr2, ulong gsu2, ulong gsv2, ulong usu2, ulong usv2, u32 nt, u32 h1,
		lf4 la, __local u32 *q, lf4 lmx, lf amax, __local int *sq, __local u32 *flag)
{
	lf a = (lf)la;
	u32 wi = WI(), wave = wi >> 6, lane = wi & 63, s = (WG() >> 3) & 7, g = (WG() >> 6) * 8 + (WG() & 7), u = g >> 2, nb = g & 3;
	u32 na = nt, tok = 0x76543210u, slot = 0, e = 0, os = 2048;
	elist l;
	scan_ids(&l, ids, nt, h1, (__local uint4 *)la);
	if (u > l.n)
		return;
	if (u < l.n) {
		e = pick(&l, u, &na, &tok, &slot);
		os = 16384;
	} else {
		out = out2;
		gtr = gtr2;
		utr = utr2;
		gsu = gsu2;
		gsv = gsv2;
		usu = usu2;
		usv = usv2;
	}
	u32 b = wave >> 1;
	float4 x0, x1;
	half4 g0, g1, u0, u1, gv, uv;
	if (wi < na * 32) { /* 16 groups of 8 values per row; rows: block * na + token */
		u32 r = wi >> 4, bl = r >= na, k = bl * 512 + (wi & 15) * 32, vo = (wi & 31) * 8;
		u32 o = row((tok >> ((r - bl * na) * 4)) & 15, 8192, h1) + k;
		ulong xb = x + s * 1024, gb = gsu + e * 4096 + s * 512, ub = usu + e * 4096 + s * 512;
		x0 = AT(gcf4, xb, o);
		x1 = AT(gcf4, xb + 16, o);
		g0 = AT(gh4, gb, k / 2);
		g1 = AT(gh4, gb + 8, k / 2);
		u0 = AT(gh4, ub, k / 2);
		u1 = AT(gh4, ub + 8, k / 2);
		gv = AT(gh4, gsv + e * 1024 + nb * 256, vo);
		uv = AT(gh4, usv + e * 1024 + nb * 256, vo);
	}
	wt wg, wu;
	bool sh = u == l.n;
	u32 tb = (sh ? 8 : EB) * 32; /* bytes per tile; 32 tiles per 16 inputs */
	ulong t0 = (ulong)e * (4096 * tb) + s * (512 * tb) + nb * 8 * tb;
	u32 to = (b * 256 + ((wi >> 4) & 7)) * tb;
	if (sh) {
		load_w(&wg, gtr + t0, to, 32 * tb, 8);
		load_w(&wu, utr + t0, to, 32 * tb, 8);
	} else {
		load_w(&wg, gtr + t0, to, 32 * tb, EB);
		load_w(&wu, utr + t0, to, 32 * tb, EB);
	}
	lbar(); /* la still holds the waves' expert tables */
	if (wi < na * 32) {
		r8(la + wi * 2, x0 * F4(g0), x1 * F4(g1));
		r8(la + na * 64 + wi * 2, x0 * F4(u0), x1 * F4(u1));
	}
	quant(a, q, amax, sq, (lf)lmx, na * 4);
	float sg[8] = {0, 0, 0, 0, 0, 0, 0, 0}, su[8] = {0, 0, 0, 0, 0, 0, 0, 0};
	__local const u32 *qg = q + b * na * 64, *qu = q + (2 + b) * na * 64;
	lf ag = amax + b * na, au = amax + (2 + b) * na;
	__local int *zg = sq + b * na, *zu = sq + (2 + b) * na;
	if (!sh) {
		dot_n(&wg, EB, qg, ag, zg, na, sg);
		dot_n(&wu, EB, qu, au, zu, na, su);
	} else if (nt > 1) {
		block_dot(&wg, 8, qg, ag, zg, 8, sg);
		block_dot(&wu, 8, qu, au, zu, 8, su);
	} else {
		block_dot(&wg, 8, qg, ag, zg, 1, sg);
		block_dot(&wu, 8, qu, au, zu, 1, su);
	}
	u32 col = COL((wave & 1) * 64 + lane);
	UNROLL(8) for (u32 t = 0; t < 8; t++) if (t < na)
	{
		a[(b * na + t) * 128 + col] = sg[t];
		a[((2 + b) * na + t) * 128 + col] = su[t];
	}
	lbar();
	part += g * 65536;
	if (wi < na * 32) {
		put_part(part + s * 8192, wi * 16, la[wi] + la[na * 32 + wi]);
		put_part(part + s * 8192 + 4096, wi * 16, la[na * 64 + wi] + la[na * 96 + wi]);
	}
	if (!last_in(ctr + g * CTR, 8, flag))
		return;
	u32 i = wi >> 5;
	if (wi < na * 32) {
		/* wi < na * 16: gate rows, the rest: up rows */
		u32 up = wi >= na * 16, k = wi - up * na * 16;
		psum(part, up * 4096 + k * 32, 8192, 8, &x0, &x1);
		r8(la + wi * 2, x0, x1);
	}
	r16(a, na * 2, 0);
	if (wi < na * 32) {
		float4 gt = la[wi] * OUT_SCALE * F4(gv), up = la[na * 32 + wi] * OUT_SCALE * F4(uv);
		AT(gf4, out + nb * 512, row((tok >> (i * 4)) & 15, os, h1) + ((slot >> (i * 4)) & 15) * 2048 + (wi & 31) * 16) = gt * GATE(gt) * up;
	}
}

#define GU(name, EB)                                                                                                    \
	KERNEL name(ulong out, ulong gtr, ulong utr, ulong gsu, ulong gsv, ulong usu, ulong usv, ulong x, ulong ids,     \
		    ulong part, ulong ctr, ulong out2, ulong gtr2, ulong utr2, ulong gsu2, ulong gsv2, ulong usu2,       \
		    ulong usv2, u32 nt, u32 h1)                                                                          \
	{                                                                                                                \
		__local float4 la[4 * 8 * 32];                                                                           \
		__local uint4 lq[4 * 8 * 16];                                                                            \
		__local float4 lmx[4 * 8 * 2];                                                                           \
		__local float amax[4 * 8];                                                                               \
		__local int sq[4 * 8];                                                                                   \
		__local u32 flag;                                                                                        \
		gu_body(EB, out, gtr, utr, gsu, gsv, usu, usv, x, ids, part, ctr, out2, gtr2, utr2, gsu2, gsv2, usu2,     \
			usv2, nt, h1, la, (__local u32 *)lq, lmx, amax, sq, &flag);                                      \
	}
GU(exl3_moe_gu_k4_b8, 4)
GU(exl3_moe_gu_k5_b8, 5)

/* Down of every expert, weighted, plus sigmoid(gate) * the shared expert's (the *2 pointers): y[token][2048].
 * Item i = inputs (i % 2) * 256 .. + 255 of list entry i / 2 (the shared expert is the last entry). One
 * workgroup per item and column block nb: XCD = id % 8 = nb % 8, items in order on every XCD.
 * 16 * (16 * nt + 2) workgroups. Partial sums: [nb][token][slot * 2 + half][128], slot 8 = shared. */
FN void dn_body(const int EB, ulong y, ulong tr, ulong su, ulong sv, ulong x, ulong tw, ulong ids, ulong part, ulong ctr, ulong x2,
	     ulong tr2, ulong su2, ulong sv2, ulong gate, u32 nt, u32 h1, lf4 la, __local u32 *q,
		lf4 lmx, lf amax, __local int *sq, __local u32 *flag)
{
	lf a = (lf)la;
	u32 wi = WI(), b = wi >> 7, nb = (WG() & 7) + ((WG() >> 3) & 1) * 8, i = WG() >> 4, u = i >> 1, h = i & 1;
	u32 na = nt, tok = 0x76543210u, slot = 0x88888888u, e = 0, xs = 2048, ws = 16;
	elist l;
	scan_ids(&l, ids, nt, h1, (__local uint4 *)la);
	if (u > l.n)
		return;
	bool sh = u == l.n;
	if (!sh) {
		e = pick(&l, u, &na, &tok, &slot);
		xs = 16384;
		ws = 32;
	} else {
		x = x2;
		tr = tr2;
		su = su2;
		sv = sv2;
		tw = gate;
	}
	float4 x0, x1;
	half4 s0, s1, vh;
	float wgt;
	u32 c = (wi >> 5) * 4;
	if (wi < na * 32) { /* rows: block * na + token */
		u32 r = wi >> 4, bl = r >= na, t = (r - bl * na) * 4, k = bl * 512 + (wi & 15) * 32;
		u32 o = row((tok >> t) & 15, xs, h1) + ((slot >> t) & 7) * 2048 + k;
		ulong xb = x + h * 1024, sb = su + e * 1024 + h * 512;
		x0 = AT(gcf4, xb, o);
		x1 = AT(gcf4, xb + 16, o);
		s0 = AT(gh4, sb, k / 2);
		s1 = AT(gh4, sb + 8, k / 2);
		vh = AT(gh4, sv + e * 4096 + nb * 256, (wi & 31) * 8);
		wgt = AT(gcf, tw, row((tok >> c) & 15, ws, h1) + ((slot >> c) & 7) * 4);
	}
	wt w;
	u32 tb = (sh ? 8 : EB) * 32, to = (b * 1024 + ((wi >> 4) & 7)) * tb; /* 128 tiles per 16 inputs */
	ulong t0 = tr + (ulong)e * (4096 * tb) + h * (2048 * tb) + nb * 8 * tb;
	if (sh)
		load_w(&w, t0, to, 128 * tb, 8);
	else
		load_w(&w, t0, to, 128 * tb, EB);
	lbar(); /* la still holds the waves' expert tables */
	if (wi < na * 32)
		r8(la + wi * 2, x0 * F4(s0), x1 * F4(s1));
	quant(a, q, amax, sq, (lf)lmx, na * 2);
	float sum[8] = {0, 0, 0, 0, 0, 0, 0, 0};
	if (!sh)
		dot_n(&w, EB, q + b * na * 64, amax + b * na, sq + b * na, na, sum);
	else if (nt > 1)
		block_dot(&w, 8, q + b * na * 64, amax + b * na, sq + b * na, 8, sum);
	else
		block_dot(&w, 8, q + b * na * 64, amax + b * na, sq + b * na, 1, sum);
	UNROLL(8) for (u32 t = 0; t < 8; t++) if (t < na) a[(b * na + t) * 128 + COL(wi & 127)] = sum[t];
	lbar();
	if (wi < na * 16)
		r8(la + wi * 2, la[wi * 2] + la[na * 32 + wi * 2], la[wi * 2 + 1] + la[na * 32 + wi * 2 + 1]);
	r16(a, na, 0);
	part += nb * (8 * 18 * 512);
	if (wi < na * 32) {
		float f = OUT_SCALE * (sh ? SIGM(wgt) : wgt);
		put_part(part, (((tok >> c) & 15) * 18 + ((slot >> c) & 15) * 2 + h) * 512 + (wi & 31) * 16, la[wi] * F4(vh) * f);
	}
	if (!last_in(ctr + nb * CTR, 2 * l.n + 2, flag))
		return;
	if (wi < nt * 32) {
		float4 v[18];
		UNROLL(18) for (u32 k = 0; k < 18; k++) v[k] = AT(gcf4, part + k * 512, (wi >> 5) * (18 * 512) + (wi & 31) * 16);
		UNROLL(18) for (u32 k = 1; k < 18; k++) v[0] += v[k];
		AT(gf4, y + nb * 512, row(wi >> 5, 8192, h1) + (wi & 31) * 16) = v[0];
	}
}

#define DN(name, EB)                                                                                                    \
	KERNEL name(ulong y, ulong tr, ulong su, ulong sv, ulong x, ulong tw, ulong ids, ulong part, ulong ctr, ulong x2, \
		    ulong tr2, ulong su2, ulong sv2, ulong gate, u32 nt, u32 h1)                                         \
	{                                                                                                                \
		__local float4 la[2 * 8 * 32];                                                                           \
		__local uint4 lq[2 * 8 * 16];                                                                            \
		__local float4 lmx[2 * 8 * 2];                                                                           \
		__local float amax[2 * 8];                                                                               \
		__local int sq[2 * 8];                                                                                   \
		__local u32 flag;                                                                                        \
		dn_body(EB, y, tr, su, sv, x, tw, ids, part, ctr, x2, tr2, su2, sv2, gate, nt, h1, la, (__local u32 *)lq, \
			lmx, amax, sq, &flag);                                                                           \
	}
DN(exl3_moe_dn_k4_b8, 4)
DN(exl3_moe_dn_k5_b8, 5)
