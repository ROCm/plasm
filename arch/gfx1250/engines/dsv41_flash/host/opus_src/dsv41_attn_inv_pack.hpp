#pragma once
namespace invout {
using U=unsigned;
using H2 = unsigned short __attribute__((ext_vector_type(2)));
using U2 = unsigned __attribute__((ext_vector_type(2)));
using U4 = unsigned __attribute__((ext_vector_type(4)));
#if !defined(CPU_REFERENCE)
#define INVDEV __device__ __attribute__((always_inline)) inline
using B8 = __bf16 __attribute__((ext_vector_type(8)));
INVDEV U round_pair(float a,float b){
    U p;
    asm("v_cvt_pk_bf16_f32 %0, %1, %2" : "=v"(p) : "v"(a),"v"(b));
    return p;
}
INVDEV H2 vmax(H2 a,H2 b){ return __builtin_elementwise_max(a,b); }
INVDEV U2 quant8(const U *p,U code){
    B8 oct;
    __builtin_memcpy(&oct,p,16);
    float scale=__builtin_bit_cast(float,code<<23);
    return __builtin_bit_cast(U2,__builtin_amdgcn_cvt_scalef32_pk8_fp8_bf16(oct,scale));
}
#else
#include "rounding.hpp"
#endif

INVDEV U turn(U pair,float c,float s){
#pragma clang fp contract(off)
    float a=__builtin_bit_cast(float,pair<<16);
    float b=__builtin_bit_cast(float,pair&0xffff0000u);
    return round_pair(a*c+b*s,-a*s+b*c);
}
INVDEV U from_peak(U mag){U e=(mag+31u)>>7;return (e<113u?113u:e)-8u;}
template<class V>
INVDEV void pack(const V& v,int wave,int lane,const float *table,const U *pos,int token,unsigned char *scale,char *buf){
    const int head=lane&15,half=lane>>4,start=wave*128+half*64;
    U sc=0;
#pragma unroll
    for(int j=0;j<2;j++){
        U x[16];
#pragma unroll
        for(int i=0;i<16;i++)x[i]=round_pair(v[j*32+2*i],v[j*32+2*i+1]);
        if(start==448){
            const float *cs=table+(size_t)pos[token]*64+j*32;
#pragma unroll
            for(int i=0;i<16;i++)x[i]=turn(x[i],cs[2*i],cs[2*i+1]);
        }
        H2 hi={0,0};
#pragma unroll
        for(int i=0;i<16;i++)hi=vmax(hi,__builtin_bit_cast(H2,x[i]&0x7fff7fffu));
        U code=from_peak(hi[0]>hi[1]?hi[0]:hi[1]);
        sc|=code<<(8*j);
#pragma unroll
        for(int i=0;i<16;i+=8){
            U2 p=quant8(x+i,code),q=quant8(x+i+4,code);
            U4 w={p[0],p[1],q[0],q[1]};
            __builtin_memcpy(buf+head*144+half*64+j*32+2*i,&w,16);
        }
    }
    __builtin_memcpy(scale+size_t(token)*256+head*16+start/32,&sc,2);
}
#undef INVDEV
}
