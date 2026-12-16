// CPU-only simulated predictions. Link no device runtime.
#include <stdint.h>
#include <stdlib.h>
#include <stdio.h>
#include <assert.h>
#include <unistd.h>
typedef uint32_t U;
typedef uint64_t L;
L cb_df_overlap_fn, g_argmax_ids[8],g_argmax_vals[8],g_dflash2_dir,g_n_gpus=4,g_prof_on,g_prof_step,g_prof_tag,g_vocab_per_gpu=50512;
void *kfd_mgpu_alloc_shared(L n){return calloc(n,1);}
void kfd_mgpu_alloc_vram(void){abort();}
void kfd_mgpu_enqueue(void){abort();}
int kfd_mgpu_sync_all(void){return 0;}
int muse_cb_init(void){return 0;}
void muse_serve_reset_lamport(void){}
void df_draft_b8(void){abort();}
void muse_forward_b8(void){abort();}
void muse_forward_token(void){abort();}
void muse_prefill_chunked_816b(void){abort();}
void muse_prefill_set_df_committed_pos(void){abort();}
void muse_serve_get_logits_local(void){abort();}
void prof_host_begin(void){}
void prof_host_end(void){}
void muse_print_dec(L n){printf("%lu",n);}
void muse_print_str(const char *s){fputs(s,stdout);}
int muse_cb_forward_816b(L *x){
    U *pred=(U*)x[5],m=(U)x[6]; L *meta=(L*)x[1];
    if(pred) for(U i=0;i<m;i++)pred[i]=9000+(U)meta[i]+1;
    return 0;
}
int muse_cb_dflash2_step(L *x){
    U *dest=(U*)x[5],*cur=(U*)x[2], n=x[6]>>32;
    for(U i=0;i<n;i++)for(U k=0;k<8;k++)dest[8*i+k]=cur[i]+(k<3?k:k+7);
    return 0;
}
extern int muse_serve_loop(int);
int main(int argc,char **argv){
    setbuf(stdout,NULL);g_dflash2_dir=argc>1;
    alarm(20);return muse_serve_loop(0);
}
