import subprocess,time,pathlib,sys
path=pathlib.Path('work').resolve()
def play(i):
 out=open(path/f'net{i}.txt','w')
 cmd=[str(next((path/'engine').glob('*_console.exe'))),'--path',str(path/'game')] if len(sys.argv)<2 else [str(path.parent/'outputs'/'Pipe Down.exe')]
 return subprocess.Popen(cmd+['--headless','--log-file',str(path/f'log{i}.txt'),'--','--server-test' if i==0 else '--client-test','--town-test'],stdout=out,stderr=out,creationflags=subprocess.CREATE_NO_WINDOW)
pp=[play(0)]
time.sleep(2)
for i in range(1,8):pp.append(play(i))
for p in pp:p.wait(timeout=100)
for i in range(8):
 s=(path/f'log{i}.txt').read_text(encoding='utf-8',errors='replace')
 print(i,s[:500])

