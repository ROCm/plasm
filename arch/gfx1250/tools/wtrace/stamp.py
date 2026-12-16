"""Offline gfx1250 TP4 continuous batching trace image builder. No device usage."""
import argparse, hashlib, re, struct, subprocess, tempfile, os
from pathlib import Path
from collections import Counter
LLVM=Path('/opt/rocm/llvm/bin')
def decode(data):
    enc='0x'+data.hex(' ').replace(' ',' 0x')
    result=subprocess.run([LLVM/'llvm-mc','-triple=amdgcn','-mcpu=gfx1250','-show-encoding','-disassemble'],input=enc,text=True,capture_output=True,check=True)
    if result.stderr:raise ValueError(result.stderr[:220])
    pc=0
    ins={}
    for row in result.stdout.splitlines():
        if '; encoding: [' not in row:continue
        op,body=row.split('; encoding: [')
        ins[pc]=op.strip()
        pc+=len(body.partition(']')[0].split(','))
    if pc!=len(data):raise ValueError('incomplete disassembly')
    return ins
def registers(ins):
    used=set()
    for op in ins.values():
        for lo,hi,single in re.findall(r'\bs(?:\[(\d+):(\d+)\]|(\d+)\b)',op):
            if single:used.add(int(single))
            else:used.update(range(int(lo),int(hi)+1))
    return used
def images(engine):
    asm=(engine/'serving/muse_batch_816b.asm').read_text()
    entries=dict(re.findall(r"^(kn_\w+):\s*db\s+'([\w.-]+\.bin)'",asm,re.M))
    table=asm.split("cb_kname_tbl:",1)[1].split('%if ($-cb_kname_tbl)',1)[0]
    labels=re.findall(r'\bkn_\w+',re.sub(r';[^\n]*','',table))
    if len(labels)<93 or len(set(labels))!=len(labels):
        raise ValueError('unexpected CB table for TP4')
    names={entries[k] for k in labels+['kn_cb_33_remap']}
    names.add('k_df_quant_act_bf16_to_fp8.bin')
    if set(entries.values())-names:
        raise ValueError('unhandled CB kernel set')
    for name in sorted(names):
        candidates=[engine/d/name for d in ['serving/build','build','dflash2/build'] if (engine/d/name).exists()]
        if not candidates:raise FileNotFoundError(name)
        if len(candidates)>1 and len({p.read_bytes() for p in candidates})!=1: raise ValueError(candidates)
        yield candidates[0]

def sha(data):
    return hashlib.sha256(data).hexdigest()

def transform(d,entry,epilogue):
    addr=struct.unpack_from('<Q',d,16)[0]
    r1,r2,props=struct.unpack_from('<IIH',d,48)
    if (addr,r2,props)!=(256,0x84,0x408):raise ValueError('unsupported descriptor layout')
    code=bytearray(d[256:])
    ins=decode(code)
    if registers(ins)&set(range(96,105)):raise ValueError('trace SGPR conflict')
    for op in ins.values():
        if op.startswith(('s_setpc','s_swappc','s_getpc','s_call','s_movrel','s_sendmsg','s_trap','s_endpgm_','s_set_vgpr_msb','s_cbranch_join','s_rfe','s_set_gpr_idx','s_setreg','s_setpc','s_movrels','s_swappc')):
            raise ValueError('unsupported instruction '+op)
    ends=[pc for pc,op in ins.items() if op=='s_endpgm']
    if not ends:raise ValueError('no s_endpgm')
    for pc in ends:
        imm=(len(code)-pc-4)//4
        if not 0<=imm<=32767:raise ValueError('exit out of branch range')
        struct.pack_into('<I',code,pc,0xbfa00000|imm)
    body=entry+code+epilogue
    new=decode(body)
    if len([op for op in new.values() if op=='s_endpgm'])!=1:raise ValueError('unredirected exit')
    for pc,op in ins.items():
        now=new[pc+len(entry)]
        if pc in ends:
            if not now.startswith('s_branch ') or int(now.split()[-1],0)*4+pc+4!=len(code):raise ValueError('bad exit branch')
        elif op!=now:raise ValueError('body instruction changed')
    for pc,op in new.items():
        if op.startswith(('s_branch ','s_cbranch_')):
            offset=int(op.split()[-1],0)
            if offset>=32768:offset-=65536
            if pc+4+offset*4 not in new:raise ValueError('invalid branch destination')
    # gfx1250 LLVM s_code_end. Leave 256 mapped bytes after the last real instruction.
    return d[:256]+body+struct.pack('<I',0xbf9f0000)*64,len(ends)

def atomic_write(path,data):
    with tempfile.NamedTemporaryFile(dir=path.parent,delete=False) as f:
        f.write(data)
        os.fchmod(f.fileno(),0o644)
    os.replace(f.name,path)

def build(engine, verify=False, normal=None):
    engine=engine.resolve(strict=True)
    if engine.name!='muse_spark' or not (engine/'serving/muse_batch_816b.asm').exists():raise ValueError('expected path to the Muse engine')
    here=Path(__file__).resolve().parent
    entry=(here/'entry.bin').read_bytes()
    epilogue=(here/'exit.bin').read_bytes()
    if sha(entry)!='29a17def74857dba9784514f8b69eb6558491c98e6423c5d257e0c8d032b1a30' or sha(epilogue)!='5fbb56418590a7d3c4f70f8df97e9a62ef0811f2e5150a8be4dee81d82828913':
        raise ValueError('changed trace instruction sequences')
    dest=engine/'serving/build/trace'
    if dest.is_symlink():raise ValueError('trace directory must not be a symlink')
    result=[]
    norm={p.name:sha(p.read_bytes()) for p in images(normal.resolve(strict=True))} if normal else None
    for path in images(engine):
        d=path.read_bytes()
        if norm is not None and norm.get(path.name)!=sha(d):raise ValueError(f'stock mismatch {path}')
        try:new,n=transform(d,entry,epilogue)
        except Exception as err:raise ValueError(f'{path}: {err}') from err
        result.append((path,new,n,sha(d)))
    if len(result)<95:raise ValueError('missing CB images')
    if verify and not dest.is_dir():raise FileNotFoundError(dest)
    if not verify:dest.mkdir(parents=True,exist_ok=True)
    manifest=['source\texits\toriginal_sha256\tstamped_sha256']
    for path,new,n,old in result:
        target=dest/path.name
        if verify:
            if target.is_symlink() or target.read_bytes()!=new:raise ValueError(f'trace mismatch {target}')
        else:atomic_write(target,new)
        manifest.append(f'{path.relative_to(engine)}\t{n}\t{old}\t{sha(new)}')
    want=('\n'.join(manifest)+'\n').encode()
    mf=dest/'manifest.tsv'
    if verify:
        if mf.is_symlink() or mf.read_bytes()!=want:raise ValueError('manifest mismatch')
        if {p.name for p in dest.glob('*.bin')}!={a.name for a,_,_,_ in result}:raise ValueError('unexpected trace directory contents')
    else:atomic_write(mf,want)
    margin,name=min((((-len(b))%4096)+256,a.name) for a,b,_,_ in result)
    print('Verified' if verify else 'Built',f'{len(result)} traced images, {sum(t[2] for t in result)} exits in {dest}')
    print(f'Minimum bytes mapped after final s_endpgm (4KiB pages, aligned base): {margin} in {name}, including 256B s_code_end')
    print('manifest sha256',sha(want))
if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('engine',type=Path)
    parser.add_argument('--verify',action='store_true',help='check existing traced files without writing')
    parser.add_argument('--normal',type=Path,help='compare inputs to equivalent stock engine tree')
    build(**vars(parser.parse_args()))
