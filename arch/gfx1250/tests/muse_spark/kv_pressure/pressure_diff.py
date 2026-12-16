"""Print a test-only diff against the current serving source."""
from pathlib import Path
import difflib,sys
p=Path('arch/gfx1250/engines/muse_spark/serving/muse_serve_816b.asm')
root=Path(__file__).resolve().parents[5]
orig=(root/p).read_text()
pool='    mov     esi, SV_CB_KV_POOL_PAGES\n'
assert orig.count(pool)==2
s=orig.replace(pool,'    mov     esi, 128                ; pressure fixture limits logical pages per pool\n')
tag='    call    sched_build_batch\n    PROF_HOST prof_host_end, kps_sched\n'
assert s.count(tag)==1
names=['free_full','free_swa','evict','preempt','batch_pre','rows','dec','pf']
fields=['sv_cb_full_pool + KvPool.free_top','sv_cb_swa_pool + KvPool.free_top','sv_cb_radix + RadixTree.stat_evictions','sv_cb_sched + Scheduler.n_preemptions','sv_cb_batch + SchedBatch.preempted_count','sv_cb_batch + SchedBatch.M_total','sv_cb_batch + SchedBatch.n_decode_reqs','sv_cb_batch + SchedBatch.n_prefill_reqs']
for slot in (0,1):
    for key in ['req_id','state','gen_toks','prefill_done','pending_toks','flags','emitted']:
        names.append(f'{key}{slot}')
        fields.append((f'sv_cb_req_st + {slot}*CbReqState_size + CbReqState.' if key=='emitted' else f'sv_cb_sched_reqs + {slot}*SchedReq_size + SchedReq.')+key)
text='''    ; Sample after scheduling, before any work for this batch is issued.
    cmp     dword [sv_cb_active_cnt], 0
    je      .pressure_done
    lea     rdi, [trace_header]
    call    muse_print_str
'''
data='''section .rodata
trace_header: db 'KVTRACE',0
trace_nl: db 10,0
'''
for k,f in zip(names,fields):
    data+=f"trace_{k}: db ' {k}=',0\n"
    reg='rdi' if k=='evict' or k.startswith('req_id') else 'edi'
    text+=f'''    lea     rdi, [trace_{k}]
    call    muse_print_str
    mov     {reg}, [{f}]
    call    muse_print_dec
'''
text+='''    lea     rdi, [trace_nl]
    call    muse_print_str
.pressure_done:
'''
s=s.replace(tag,tag+text)
s=s.replace('section .bss\n',data+'\nsection .bss\n',1)
sys.stdout.writelines(difflib.unified_diff(orig.splitlines(True),s.splitlines(True),'a/'+str(p),'b/'+str(p)))
