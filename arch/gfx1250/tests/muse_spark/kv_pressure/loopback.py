import re,subprocess,sys,time,tempfile
from pathlib import Path
def main():
    draft=sys.argv[1:]
    if draft not in ([],["--draft"]):raise SystemExit("usage: loopback.py [--draft]")
    client=Path(__file__).resolve().with_name('client.py')
    with tempfile.TemporaryDirectory(dir='.') as td:
        for t,phase in [('full','control'),('pressure','pressure')]:
            log=Path(td)/('cpu_'+phase+('8' if draft else '1')+'.log')
            with log.open('w') as fd:
                p=subprocess.Popen(['./cpu_'+t]+draft,stdout=fd)
                try:
                    for _ in range(300):
                        assert p.poll() is None
                        found=re.search(r'listening on 127\.0\.0\.1:(\d+)',log.read_text())
                        if found:break
                        time.sleep(.01)
                    assert found
                    out=Path(td)/phase
                    subprocess.run([sys.executable,'-B',client,phase,found[1],str(out),'--log',log,'--control',Path(td)/'control']+(['--draft'] if draft else []),check=True,timeout=12)
                finally:
                    if p.poll() is None:p.terminate()
                    assert p.wait(timeout=5)==0
if __name__=='__main__':main()
