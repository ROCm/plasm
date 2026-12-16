// Standalone hardware test. Only an explicit --hardware-case selects a device.
#define _POSIX_C_SOURCE 200809L
#include <signal.h>
#include <unistd.h>
#include "reference.h"
#include "images.h"

extern int64_t kfd_mgpu_init(int);
extern void *kfd_mgpu_alloc_vram(int, Q, U);
extern void kfd_mgpu_enqueue(int, void *, void *, U, U, U);
extern int64_t kfd_mgpu_sync_all(void);
extern void kfd_mgpu_fini(void);

static volatile sig_atomic_t stop;
static void request_stop(int sig) { stop = sig; }
static void *code[2];
static Byte *storage;
static U next;
enum { PUBLIC = 0xB0000001u, EXEC = 0xF0000001u };
enum { KA=256, IDS=4096, WEIGHTS=8192, NACT=12288, SK=16384, BIAS=20480,
       MAP=24576, SSQ=28672, INBOX=32768, BOX_STRIDE=28672, SIZE=262144, TRIALS=16 };
_Static_assert(INBOX + 8*BOX_STRIDE <= SIZE, "inbox bounds");
_Static_assert(sizeof(void *) == 8 && sizeof(float) == 4, "argument layout");
static const U size_ka[] = {48,64,64,64,80,80,208,224};
static const U lds[] = {0,0,1024,512,512,512,512,512};
static Byte expected[SIZE];
static void put32(Byte *p, U off, U x) { memcpy(p+off, &x, 4); }
static void putptr(Byte *p, U off, Byte *x) { memcpy(p+off, &x, 8); }
static void putf(Byte *p, U off, float x) { memcpy(p+off, &x, 4); }

static void arguments(Byte *mem, int k, int map, const Vector *v) {
    memset(expected, 0xa5, SIZE);
    Byte *p = expected + KA;
    memset(p, 0, 256);
    memcpy(expected+SK, v->sk, sizeof v->sk);
    memcpy(expected+BIAS, v->bias, sizeof v->bias);
    for (U j=0; j<256; ++j) expected[MAP+j] = (Byte)j;
    if (k < FUSED) {
        putptr(p, 0, mem+IDS);
        putptr(p, 8, mem+WEIGHTS);
        putptr(p, 16, mem+SK);
    }
    if (k <= DIRECT_MAP) {
        put32(p, 28, 32);
        putf(p, 32, scale);
        put32(p, 36, 1);
        putptr(p, 40, mem+BIAS);
        if (map) putptr(p, 48, mem+MAP);
    } else if (k < FUSED) {
        putptr(p, 24, mem+BIAS);
        putptr(p, 32, mem+NACT);
        put32(p, 44, 32);
        putf(p, 48, scale);
        put32(p, 52, 1);
        put32(p, 56, 1);
        put32(p, 60, 768);
        if (map) putptr(p, 64, mem+MAP);
        // PIPE has a null producer pointer, disabling the wait.
    } else {
        // B=1, split_k=1. Four local pre-expert groups plus one router.
        // No peer devices. All eight local inboxes start ready, including
        // the rank-zero words the producer overwrites with the same +1.
        // Current [0,8192) and clear [16384,24576) never overlap.
        putptr(p, 0x18, mem+SK);
        put32(p, 0x28, 1);
        put32(p, 0x2c, 1);
        put32(p, 0x30, 768);
        put32(p, 0x34, 256);
        put32(p, 0x40, 16384);
        putf(p, 0x44, 1e-5f);
        for (U i=0; i<8; ++i) {
            U addr = INBOX + i*BOX_STRIDE;
            putptr(p, 0x50+8*i, mem+addr);
            for (U j=0; j<8192; j+=4) put32(expected, addr+j, 0x3f803f80);
        }
        putptr(p, 0x90, mem+SSQ);
        put32(p, 0x9c, 512);
        putptr(p, 0xa0, mem+IDS);
        putptr(p, 0xa8, mem+WEIGHTS);
        putptr(p, 0xb0, mem+BIAS);
        if (map) putptr(p, 0xb8, mem+MAP);
        put32(p, 0xc0, 32);
        putf(p, 0xc4, scale);
        // No norm, quantization, BF16 output or producer flag.
    }
    memcpy(mem, expected, SIZE);
    if (k >= FUSED)
        for (U j=0; j<8192; j+=4) put32(expected, INBOX+16384+j, 0x80008000);
}

static int dispatch(int k, int fixed, int map, int test, const Vector *v, Result *r) {
    if (stop || next >= TRIALS) return 1;
    Byte *mem = storage + next++ * SIZE;
    arguments(mem, k, map, v);
    U width = k <= DIRECT_MAP ? 32 : 256;
    U grid = k >= FUSED ? 5*256 : width;
    printf("submit %u case=%d fixed=%d remap=%d test=%s grid=%u block=%u lds=%u ka=%u\n",
           next,k+1,fixed,map,labels[test],grid,width,lds[k],size_ka[k]);
    __sync_synchronize();
    if (stop) return 1;
    kfd_mgpu_enqueue(0, code[fixed], mem+KA, grid, width, lds[k]);
    int64_t rc = kfd_mgpu_sync_all();
    if (rc) {
        signal(SIGINT,SIG_IGN); signal(SIGTERM,SIG_IGN); signal(SIGHUP,SIG_IGN);
        fprintf(stderr,"WAIT FAILED rc=%lld pid=%ld. HOLD. No submissions or teardown.\n",
                (long long)rc, (long)getpid());
        fflush(NULL);
        for (;;) pause();
    }
    __sync_synchronize();
    if (stop) return 1;
    memset(r,0,sizeof *r);
    size_t ni = slots(k)*4, nw = ni*stride(k);
    memcpy(r->id, mem+IDS, ni);
    memcpy(r->w, mem+WEIGHTS, nw);
    memcpy(expected+IDS, r->id, ni);
    memcpy(expected+WEIGHTS, r->w, nw);
    if (has_count(k)) {
        memcpy(&r->n, mem+NACT, 4);
        put32(expected, NACT, r->n);
    }
    if (memcmp(expected, mem, SIZE)) {
        for (U j=0; j<SIZE; ++j) if (expected[j] != mem[j]) {
            fprintf(stderr,"Unexpected byte at %u, expected %02x got %02x\n",
                    j,expected[j],mem[j]);
            break;
        }
        return 1;
    }
    printf("complete %u n=%u",next,r->n);
    for (int i=0; i<8; ++i) printf(" %d:%.7g",r->id[i],r->w[i*stride(k)]);
    puts("");
    return 0;
}

static int exercise(int k, int map) {
    Vector v;
    Result old, candidate;
    prepare(&v, DISTINCT);
    if (dispatch(k,0,map,DISTINCT,&v,&old) || check(k,&v,&old)) return 1;
    if (dispatch(k,1,map,DISTINCT,&v,&candidate) || check(k,&v,&candidate)) return 1;
    if (memcmp(&old,&candidate,sizeof old)) {
        fputs("Distinct scores changed\n",stderr);
        return 1;
    }
    prepare(&v, UNBIASED_TIE);
    if (dispatch(k,0,map,UNBIASED_TIE,&v,&old)) return 1;
    int failure = check(k,&v,&old);
    if (!failure || failure == 3) {
        fputs("Missing or invalid negative control\n",stderr);
        return 1;
    }
    // The old mask drops experts 1 and 2, then selects extras 3 and 5.
    U bits=0;
    for (int i=0; i<slots(k); ++i) {
        if (old.id[i] < -1 || old.id[i] >= 32 || !isfinite(old.w[i*stride(k)])) return 1;
        if (old.id[i] >= 0) bits |= 1u << old.id[i];
    }
    if ((bits & 6) || (bits & 40) != 40) {
        fputs("Unexpected negative control signature\n",stderr);
        return 1;
    }
    printf("Expected mismatch confirmed, mask=0x%08x\n",bits);
    for (int t=UNBIASED_TIE; t<CASES; ++t) {
        prepare(&v,t);
        if (dispatch(k,1,map,t,&v,&candidate)) return 1;
        int mismatch = check(k,&v,&candidate);
        if (mismatch) {
            fprintf(stderr,"Reference mismatch code=%d\n",mismatch);
            return 1;
        }
    }
    return 0;
}

static void *upload(const Byte *src, size_t length) {
    size_t n=(length+8191)&~(size_t)4095;
    if (length<256 || length>1024*1024 || stop) return NULL;
    void *buf=kfd_mgpu_alloc_vram(0,n,EXEC);
    if (!buf) return NULL;
    memset(buf,0,n);
    memcpy(buf,src,length);
    __sync_synchronize();
    return memcmp(buf,src,length) ? NULL : buf;
}
int main(int argc, char **argv) {
    if (argc!=3 || strcmp(argv[1],"--hardware-case") || strlen(argv[2])!=1 ||
        argv[2][0]<'1' || argv[2][0]>'8' || getenv("PLASM_KPROF")) return 64;
    int k = argv[2][0]-'1';
    setbuf(stdout,NULL);
    struct sigaction sa={0};
    sa.sa_handler=request_stop;
    sigemptyset(&sa.sa_mask);
    if (sigaction(SIGTERM,&sa,NULL) || sigaction(SIGINT,&sa,NULL) ||
        sigaction(SIGHUP,&sa,NULL) || signal(SIGPIPE,SIG_IGN)==SIG_ERR) return 1;
    printf("pid=%ld kernel=%s\n",(long)getpid(),names[k]);
    if (stop || kfd_mgpu_init(1)<0) return 1;
    int rc=1;
    for (int i=0; i<2; ++i) code[i]=upload(images[k][i],lengths[k][i]);
    if (!stop && code[0] && code[1]) storage=kfd_mgpu_alloc_vram(0,TRIALS*SIZE,PUBLIC);
    if (storage) {
        rc=exercise(k,0);
        if (!rc && (k==DIRECT_MAP || k==D8_MAP || k>=FUSED)) rc=exercise(k,1);
    }
    kfd_mgpu_fini();
    if (stop) return 1;
    puts(rc?"ERROR: stop":"PASS");
    return rc;
}
