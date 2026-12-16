"""Local one-run client for a separately started, idle draft-off PR fixture."""
import argparse, http.client, json
from pathlib import Path

def tokens(i,n):
    return [1000+j*71%3000 if i==0 else 5000+j*53%3000 for j in range(n)]

def parse(resp,n,k):
    assert resp.status==200,resp.status
    events=resp.read().splitlines()
    frames=[x for x in events if x.strip()]
    assert frames[-1]==b'data: [DONE]' and len(frames)==k+2,frames[-2:]
    assert all(x.startswith(b'data: ') for x in frames)
    messages=[json.loads(x[6:]) for x in frames[:-1]]
    ids=[x['choices'][0]['token_id'] for x in messages[:-1]]
    assert all(type(i)==int and 0<=i<262144 for i in ids)
    assert all(x['choices'][0]['finish_reason'] is None for x in messages[:-1])
    final=messages[-1]
    assert final['choices'][0]['finish_reason']=='length',final
    u=final['usage']
    assert (u['prompt_tokens'],u['completion_tokens'],u['total_tokens'])==(n,k,n+k),u
    return {'token_ids':ids,'usage':u}

def requests(port,rows):
    conns=[]
    try:
        for i,n,k in rows:
            c=http.client.HTTPConnection('127.0.0.1',port,timeout=120)
            conns.append(c)
            c.connect()
        for c,(i,n,k) in zip(conns,rows):
            b=json.dumps(dict(prompt_token_ids=tokens(i,n),max_tokens=k,stream=True,ignore_eos=True),separators=(',',':')).encode()
            c.putrequest('POST','/v1/completions')
            c.putheader('Content-Type','application/json')
            c.putheader('Content-Length',str(len(b)))
            c.endheaders(b[:-1])
        for c in conns:c.send(b'}')
        return [parse(c.getresponse(),n,k) for c,(_,n,k) in zip(conns,rows)]
    finally:
        for c in conns:c.close()

def flush(port):
    c=http.client.HTTPConnection('127.0.0.1',port,timeout=5)
    try:
        c.request('POST','/flush_cache',body=b'')
        r=c.getresponse()
        assert r.status==200 and json.loads(r.read())=={'status':'ok'}
    finally:c.close()

def trace(log,begin):
    data=log.read_bytes()[begin:].decode(errors='replace')
    assert 'watchdog triggered' not in data
    return [{k:int(v) for k,v in (f.split('=') for f in line.split()[1:])}
            for line in data.splitlines() if line.startswith('KVTRACE ')]

def eviction(lines):
    assert len(lines)==2,lines
    a,b=lines
    assert (a['rows'],a['free_full'],a['evict'])==(1536,32,0)
    assert (b['rows'],b['evict'],b['free_full'])==(1024,32,0)
    assert all(x['preempt']==x['batch_pre']==0 for x in lines)
    print('Eviction reached 32, second prompt kept all 1024 rows, preemptions 0')

def preemption(lines,draft):
    assert lines and lines[0]['rows']==2032 and lines[0]['pf']==2,lines[:1]
    assert lines[0]['evict']==lines[0]['preempt']==0
    ev=[x for x in lines if x['batch_pre']]
    assert ev and len(ev)==lines[-1]['preempt'] and (draft or len(ev)==1),ev
    assert all(x['batch_pre']==1 and x['preempt']==i+1 for i,x in enumerate(ev))
    x=ev[0]
    if draft:
        sent=x['emitted1']
        gen=x['gen_toks1']
        assert all(y["emitted1"]==sent and y["gen_toks1"]==gen and y["state1"] in (1,2) for y in ev)
        assert x['state0']==3 and x['state1'] in (1,2),x
        assert 0<gen<24 and gen+1==sent,x
        resumed=next(y for y in lines[lines.index(x)+1:] if y['state1']==3)
        assert resumed['prefill_done1']==1016+gen,resumed
        assert resumed['emitted1']==sent and resumed['gen_toks1']==gen,resumed
        assert any(y['pending_toks1']>1 and y['state1']==3 for y in lines[:lines.index(x)])
        assert any(y['pending_toks1']>1 and y['state1']==3 for y in lines[lines.index(x)+1:])
        print('Draft preemption at emitted',sent,'gen_toks',gen,'resume position',1016+gen)
        return
    assert x['state1']==2 and x['state0']==3 and x['gen_toks1']==8 and x['emitted1']==9,x
    assert x['prefill_done1']==0 and x['pending_toks1']==1008,x
    assert any(y['state1']==3 and y['prefill_done1']==1024 and y['gen_toks1']==8 and y['emitted1']==9 for y in lines[lines.index(x)+1:])
    print('Preemption at emitted=9, gen_toks=8. Resume reached 1024 with emitted unchanged')

def main():
    p=argparse.ArgumentParser()
    p.add_argument('phase',choices=['control','pressure'])
    p.add_argument('port',type=int)
    p.add_argument('output',type=Path)
    p.add_argument('--log',type=Path)
    p.add_argument('--draft',action='store_true')
    p.add_argument('--control',type=Path)
    a=p.parse_args()
    if not __debug__ or a.output.exists():raise SystemExit('Need assertions enabled and a new output path')
    run=a.phase=='pressure'
    report={'phase':a.phase,'draft':a.draft}
    if run:
        base=json.loads(a.control.read_text())
        assert base['phase']=='control' and base.get('draft',False)==a.draft
        flush(a.port)
        start=a.log.stat().st_size
        report['fill']=requests(a.port,[(0,1536,1)])
        report['evict']=requests(a.port,[(1,1024,1)])
        report['evict_trace']=trace(a.log,start)
        eviction(report['evict_trace'])
    flush(a.port)
    if run:start=a.log.stat().st_size
    report['pair']=requests(a.port,[(0,1016,24),(1,1016,24)])
    if run:report['preempt_trace']=trace(a.log,start)
    a.output.write_text(json.dumps(report,indent=2)+'\n')
    if run:
        preemption(report['preempt_trace'],a.draft)
        for i,(u,v) in enumerate(zip(base['pair'],report['pair'],strict=True)):
            for j,(a1,b1) in enumerate(zip(u['token_ids'],v['token_ids'],strict=True)):
                if a1!=b1:raise SystemExit(f'REVIEW request {i} first different index {j}, {a1} vs {b1}. Inspect batch shape, split count and resume trace')
    print('Stream lengths and usage checked. Saved',a.output)
if __name__=='__main__':main()
