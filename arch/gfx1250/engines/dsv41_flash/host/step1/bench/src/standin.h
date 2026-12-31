/* Copyright (C) 2026 Advanced Micro Devices, Inc. */
/* SPDX-License-Identifier: MIT */
/* Exercises the real readback and timing logic with test stamps, including a 32-bit wrap. */
void c1_weights(C1State *s,const char *dir,int nl,int draft){
    (void)dir;s->loaded=nl;s->draft=draft;
    c1_new(s,"stub",4096,0);
}
static void simulate(C1State *s,int arm) {
    uint32_t *start=(uint32_t *)(c1_find(s,"recv")->dev+C1_STOP_OFF+4096);
    uint64_t *end=(uint64_t *)c1_find(s,"tcom")->dev+32;
    int ticks=180000+arm*100+(int)(s->ctx*17/1000);
    for(int i=0;i<256;i++) {
        start[i]=0xfffffe80u+i+1;
        end[i]=0xfffffe81ull+ticks-i;
    }
    if(getenv("TEST_MISSING")) start[0]=0;
    if(getenv("TEST_STOP")) *(uint32_t *)(start-1024)=1;
    *(int32_t *)c1_find(s,"tpep")->dev=s->step;
    float *lg=(float *)(void *)c1_find(s,"logits")->dev;
    for(int i=0;i<64;i++) lg[i]=(float)(i+s->ctx);
    if(getenv("TEST_BITS") && arm==2 && s->step==9) lg[7]+=1;
    if(getenv("TEST_LAST") && arm==2 && s->step==9) lg[7]+=1;
    if(getenv("TEST_NAN")) lg[6]=NAN;
    uint64_t gate;memcpy(&gate,(uint8_t *)s->outh+2048,8);
    uint64_t step=s->step-1;
    if(gate!=(((0x80000000ull+step*1024+1023)<<32)|step)) c1_die("mock arm");
    for(int j=0;j<8;j++){
        char name[24]; int ly=j<4?layers[j]:24+(j-4)*4;
        snprintf(name,sizeof name,"irow%d",ly);
        uint32_t *sl=(uint32_t *)(void *)c1_find(s,name)->dev;
        for(int k=0;k<TR*512;k++) sl[4*k+3]=0x80000000u|((s->step-1)*1024u+ly*16u+3u);
        for(int k=0;k<TR*512;k++) {
            uint32_t x=(arm%3==2)?511-k%512:k%512;
            sl[4*k]=j*4096+k/512*512+x; sl[4*k+2]=x^0x1357;
        }
        if(getenv("TEST_KEYS") && arm==2 && j==7 && s->step==9) sl[4*(TR*512-1)+2]^=1;
        if(getenv("TEST_TAG") && j==1) sl[3]=0;
    }
    uint8_t *p=c1_find(s,"mchist")->dev;
    for(int j=0;j<4;j++) for(int r=0;r<6;r++){
        int32_t *ct=(int32_t *)(p+layers[j]*33056+32768+r*32);
        ct[2]=s->step==3 ? 32:0;
        ct[7]=getenv("TEST_COUNTER") ? 0:(j<3?42:32);
        *(float *)(p+1520256+j*16448+r*4)=1+j+r;
    }
}
