"""Ergo TEP4 combine and sublayer-boundary kernels for gfx1250 (Gluon).

Sequence-parallel boundaries: rank o owns rows [o * R, (o + 1) * R) of the S
verify rows (R = S / 4). Partial outputs go to the owner's inbox, the owner
reduces them (bf16 in, fp32 accumulate), applies the boundary, and pushes the
next projection input to every rank's x buffer (all-gather).

Transport is Lamport-style, as in muse_spark's k_cb_lamp_* kernels: every
inbox element starts as bf16 -0.0 (0x8000), producers turn -0.0 into +0.0,
and the reader polls until no element is -0.0, then writes -0.0 back.

_ergo_moe_combine (one program a row t, every rank):
    acc = sum over t's local picks k in top-k order of
          bf16(y * rsqrt(mean(y^2) + eps) * scale_e) * w[t, k]   (fp32)
    -> bf16 routed partial -> owner's inbox; the shared-expert partial row
    (bf16, TP4 shard) goes to the owner's shared inbox.
    This is vLLM's _post_expert_finalize_loop_kernel with round_routes=True.

_ergo_boundary (one program an owned row, every rank):
    branch = bf16(sum of 4 routed partials); shared likewise (MoE layers)
    then vLLM's _residual_norm_kernel: branch = bf16(branch +
    bf16(shared / rms(shared) * shared_scale)); branch = rmsnorm(branch) *
    post_w; residual = bc * branch + rc * residual (fp32, owned rows);
    x = bf16(rmsnorm(residual) * next_w) -> row t of every rank's x buffer.
"""

from triton.experimental import gluon
from triton.experimental.gluon import language as gl

SENT = gl.constexpr(-32768)  # bf16 -0.0 as int16


@gluon.jit
def _sanitize(v_bf16):
    bits = v_bf16.to(gl.int16, bitcast=True)
    return gl.where(bits == SENT, 0, bits)


@gluon.jit
def _pick_ptr(o, P0, P1, P2, P3):
    p = P0
    if o == 1:
        p = P1
    if o == 2:
        p = P2
    if o == 3:
        p = P3
    return p


# rows_per_rank is S / 4 (56 at c = 32): never let the compiler assume it is a multiple of 16
@gluon.jit(do_not_specialize=["rows_per_rank"])
def _ergo_moe_combine(
    Y,
    TileE,
    TokSlot,
    TopkW,
    EScale,
    SharedPart,
    Inbox0,
    Inbox1,
    Inbox2,
    Inbox3,
    SInbox0,
    SInbox1,
    SInbox2,
    SInbox3,
    rows_per_rank,
    eps,
    H: gl.constexpr,
    BLOCK_M: gl.constexpr,
    TOPK: gl.constexpr,
    HAS_SHARED: gl.constexpr,
    num_warps: gl.constexpr,
):
    t = gl.program_id(0)
    L: gl.constexpr = gl.BlockedLayout([H // (32 * num_warps)], [32], [num_warps], [0])
    offs = gl.arange(0, H, layout=L)
    acc = gl.zeros([H], gl.float32, L)
    for k in gl.static_range(TOPK):
        slot = gl.load(TokSlot + t * TOPK + k)
        if slot >= 0:
            e = gl.load(TileE + slot // BLOCK_M).to(gl.int64)
            x = gl.load(Y + slot.to(gl.int64) * H + offs).to(gl.float32)
            w = gl.load(EScale + e * H + offs)
            rstd = gl.rsqrt(gl.sum(x * x, axis=0) / H + eps)
            y = (x * rstd * w).to(gl.bfloat16).to(gl.float32)
            acc += y * gl.load(TopkW + t * TOPK + k)
    o = t // rows_per_rank
    r = (t - o * rows_per_rank).to(gl.int64)
    dst = _pick_ptr(o, Inbox0, Inbox1, Inbox2, Inbox3)
    gl.store(dst + r * H + offs, _sanitize(acc.to(gl.bfloat16)), cache_modifier=".wt")
    if HAS_SHARED:
        s = gl.load(SharedPart + t.to(gl.int64) * H + offs)
        sdst = _pick_ptr(o, SInbox0, SInbox1, SInbox2, SInbox3)
        gl.store(sdst + r * H + offs, _sanitize(s), cache_modifier=".wt")


@gluon.jit
def _poll_sum4(Inbox, r, rows_per_rank, H: gl.constexpr, L2: gl.constexpr):
    """Wait for the 4 partials of owned row r, reset them, return bf16(sum) as fp32."""
    src = gl.arange(0, 4, layout=gl.SliceLayout(1, L2))
    col = gl.arange(0, H, layout=gl.SliceLayout(0, L2))
    ptrs = Inbox + ((src.to(gl.int64) * rows_per_rank + r) * H)[:, None] + col[None, :]
    bits = gl.load(ptrs, cache_modifier=".cv", volatile=True)
    pending = gl.max(gl.max((bits == SENT).to(gl.int32), axis=1), axis=0)
    while pending != 0:
        bits = gl.load(ptrs, cache_modifier=".cv", volatile=True)
        pending = gl.max(gl.max((bits == SENT).to(gl.int32), axis=1), axis=0)
    gl.store(ptrs, gl.full([4, H], SENT, gl.int16, L2))
    v = gl.sum(bits.to(gl.bfloat16, bitcast=True).to(gl.float32), axis=0)
    return v.to(gl.bfloat16).to(gl.float32)


@gluon.jit(do_not_specialize=["rows_per_rank", "my_rank"])
def _ergo_boundary(
    Inbox,
    SInbox,
    Residual,
    SharedScale,
    PostW,
    BranchC,
    ResidC,
    NextW,
    XG0,
    XG1,
    XG2,
    XG3,
    rows_per_rank,
    my_rank,
    eps,
    H: gl.constexpr,
    HAS_SHARED: gl.constexpr,
    num_warps: gl.constexpr,
):
    r = gl.program_id(0)
    t = (my_rank * rows_per_rank + r).to(gl.int64)
    L2: gl.constexpr = gl.BlockedLayout([1, H // (32 * num_warps)], [1, 32], [1, num_warps], [1, 0])
    L: gl.constexpr = gl.SliceLayout(0, L2)
    col = gl.arange(0, H, layout=L)
    branch = _poll_sum4(Inbox, r, rows_per_rank, H, L2)
    if HAS_SHARED:
        shared = _poll_sum4(SInbox, r, rows_per_rank, H, L2)
        rms = gl.sqrt(gl.sum(shared * shared, axis=0) / H + eps)
        shared = (shared / rms * gl.load(SharedScale + col)).to(gl.bfloat16).to(gl.float32)
        branch = (branch + shared).to(gl.bfloat16).to(gl.float32)
    rstd = gl.rsqrt(gl.sum(branch * branch, axis=0) / H + eps)
    branch = branch * rstd * gl.load(PostW + col)
    res_ptrs = Residual + r.to(gl.int64) * H + col
    residual = gl.load(BranchC + col) * branch + gl.load(ResidC + col) * gl.load(res_ptrs)
    gl.store(res_ptrs, residual)
    rstd = gl.rsqrt(gl.sum(residual * residual, axis=0) / H + eps)
    x = _sanitize((residual * rstd * gl.load(NextW + col)).to(gl.bfloat16))
    gl.store(XG0 + t * H + col, x, cache_modifier=".wt")
    gl.store(XG1 + t * H + col, x, cache_modifier=".wt")
    gl.store(XG2 + t * H + col, x, cache_modifier=".wt")
    gl.store(XG3 + t * H + col, x, cache_modifier=".wt")
