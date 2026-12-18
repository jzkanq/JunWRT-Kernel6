from pathlib import Path as P
import tempfile,subprocess,os
import sys,signal,time
repo=P(__file__).resolve().parents[1]
src=(repo/'install.sh').read_text()
assets=P(sys.argv[1]).resolve()
shell=[str(P(sys.argv[2]).resolve()),'ash'] if len(sys.argv)>2 else ['sh']
with tempfile.TemporaryDirectory() as wd:
 os.chdir(wd)
 def put(f,v):
  p=P(f);p.parent.mkdir(parents=True,exist_ok=True);p.write_text(v)
 s=src.replace('/root/junwrt-slot','./backup').replace('/dev/mmcblk0p','./dev/mmcblk0p').replace('/dev/block/','./dev/block/').replace('/sys/','./sys/').replace('/proc/','./proc/').replace('/etc/','./etc/').replace('/usr/bin/junwrt-license','./license').replace('/tmp/','./tmp/').replace(' </dev/tty','').replace('[ -b ','[ -f ').replace('export PATH=', 'export PATH=$PWD/bin:').replace('^MemAvailable:', '^MemAvailable:')
 assert '/dev/mmcblk' not in s.replace('./dev/mmcblk','')
 # Some BusyBox builds prefer internal applets over PATH, including reboot.
 mocks='id uname ls curl blockdev reboot dmesg sync df hexdump'.split()
 s=''.join(f'{cmd}() {{ "$PWD/bin/{cmd}" "$@"; }}\n' for cmd in mocks)+s
 seller=os.environ.get('KSELLER')=='1'
 if seller:s=s.replace('junwrt_main "$@"','junwrt_main -kseller "$@"')
 put('run',s)
 os.environ.update(REPO=str(repo),ASSETS=str(assets))
 put('bin/jsonfilter','''#!/usr/bin/env python3
import json,sys
print(json.load(open(sys.argv[2]))[sys.argv[4][2:]])
''')
 P('bin/jsonfilter').chmod(0o755)
 P('tmp').mkdir()
 for cmd,body in {'id':'echo 0','uname':'if [ "$1" = -m ]; then echo aarch64; else cat kernel; fi','ls':'if [ "$1" = -nd ]; then /bin/ls -nd "$2"; exit; fi; test "$1" = -lnL || exit 1; cat listing','curl':'while [ "$1" != -o ]; do url=$1; shift; done; case "${url##*/}" in *.gz) dir=$ASSETS;; *) dir=$REPO;; esac; name=${url##*/}; if [ -f wrong ]; then case "$name" in kseller-manifest.*) name=${name#kseller-};; manifest.*) name=kseller-$name;; esac; fi; cp "$dir/$name" "$2"; if [ -f tamper ] && [ "${name#kseller-}" = manifest.json ]; then echo x >>"$2"; fi','blockdev':'case "$1" in --getro) cat ro;; --setro) echo 1 >ro;; --setrw) echo 0 >ro;; esac','reboot':'touch rebooted','dmesg':'cat log','sync':':','df':'printf "a\\na b c 800000\\n"','hexdump':'for arg do last=$arg; done; case "$last" in */record|./backup.*) od -An -tx1 "$last";; *) od -An -tx1;; esac | tr -d " \\n"'}.items():
  put('bin/'+cmd,'#!/bin/sh\n'+body+'\n');P('bin/'+cmd).chmod(0o755)
 for n,k,size in [(1,'misc',1024),(50,'user_data',1),(26,'boot_a',65536),(27,'rootfs_sig_a',1024),(28,'rootfs_a',524288),(39,'boot_b',65536),(40,'rootfs_sig_b',1024),(41,'rootfs_b',524288)]:
  put(f'sys/class/block/mmcblk0p{n}/start',str({1: 64, 26: 552000, 27: 617536, 28: 618560, 39: 1345600, 40: 1411136, 41: 1412160}.get(n,n*600000)))
  for key,val in [('dev','179:1'),('uevent','PARTNAME='+k),('size',str(size))]:put(f'sys/class/block/mmcblk0p{n}/'+key,val+'\n')
  put(f'dev/mmcblk0p{n}','stock')
 put('sys/class/block/mmcblk0/size','30547968')
 put('proc/device-tree/compatible','telstra,meteor2\0')
 put('proc/meminfo','MemAvailable: 900000 kB\n')
 put('etc/openwrt_release',"DISTRIB_RELEASE='19.07.7'\n")
 put('dev/block/proinfo','x');put('ro','1')
 misc=P('dev/mmcblk0p1')
 for a,b,root,boot,dest in [('a','b',28,39,41),('b','a',41,26,28)]:
  def run(mode,ok=True,guide=None):
   lang="1" if a=="a" else "2"
   r=subprocess.run(shell+['run']+([] if guide is not None else ['--install-first-time' if mode=='install' else '--'+mode]),input=lang+"\n"+(guide if guide is not None else mode+'-'+b+'\n'),text=True,capture_output=True)
   assert (r.returncode==0)==ok,(mode,r.stdout,r.stderr)
   assert P('ro').read_text().strip()=='1'
   output=r.stdout.split('[1/2]:')[-1]+r.stderr
   forbidden=['Semakan','LULUS','Pilih','Taip','Dibatalkan','BERHENTI','Memasang'] if lang=='1' else ['PASS','Choose','Type ','WARNING','Installing','FLASH=','REBOOT=','STOP','Verified OK']
   assert not any(x in output for x in forbidden),output
   return r.stdout
  put('kernel','4.19.190');put('log','WARNING: example\nCall trace:\n');put('proc/self/mountinfo','0 0 0:1\n')
  put('proc/cmdline',f'bootslot={a} root=./dev/mmcblk0p{root}\n')
  initial=bytes(2048)+bytes.fromhex('00414230000000000f0201000e020100')
  misc.write_bytes(initial)
  put('listing','brw------- 1 0 0 179, 1 date node')
  put('sys/class/block/mmcblk0p50/start',str({28:618560,41:1412160}[dest]));run('install',False)
  put('sys/class/block/mmcblk0p50/start','30000000')
  for bad in ['','brw------- 1 0 0 179, 2 date node','brw------- 1 0 0 180, 1 date node','crw------- 1 0 0 179, 1 date node','brw------- 1 0 0 179, 1 date node\nextra']:
   put('listing',bad);run('check',False)
  put('listing','brw-------    1 0        0         179,   1 Dec 18 00:41 node')
  put('wrong','');run('check',False);P('wrong').unlink()
  assert ('KhairulWRT' if seller else 'JunWRT Carbon') in run('check')
  put('tamper','');run('check',False);P('tamper').unlink()
  assert ('PREFLIGHT=PASS' if a=='a' else 'SEMAKAN LULUS') in run('check')
  run('trial',False)
  assert misc.read_bytes()==initial and not P('rebooted').exists()
  put('log','Kernel panic');run('install',False);put('log','[0.04] ramoops: using module parameters')
  put('proc/self/mountinfo','1 1 179:1\n');run('install',False);put('proc/self/mountinfo','1 1 0:1\n')
  put('kernel','6.12.118');run('install',False);put('kernel','4.19.190')
  saved=P(f'dev/mmcblk0p{root}').read_bytes()
  for choice in ['0','', 'no']:
   assert ('FLASH=NO' if a=='a' else 'Dibatalkan') in run('guide',guide=choice+'\n')
  run('guide',False,'1\ninstall-'+a+'\n')
  assert misc.read_bytes()==initial and not P('rebooted').exists()
  put('log','[1.0] Oops: real fault');run('check',False)
  put('log','[0.04] ramoops: using module parameters')
  # Pause within a mock transfer or after truncating a fake target. Drop the
  # SSH process group, kill the viewer and retry while the worker owns the lock.
  marker=' fetch "$url/root.gz"' if a=='a' else '  cat "$2" >"$1"'
  assert s.count(marker)==1
  pause='touch paused; while [ ! -e release ]; do sleep 1; done;'
  hook=pause+'\n'+marker if a=='a' else '  { '+pause+' cat "$2"; } >"$1"'
  put('drop',s.replace(marker,hook))
  progress=P('tmp/junwrt-install/progress')
  lock=P('tmp/junwrt-r34.lock')
  def until(fn):
   for _ in range(600):
    if fn():return
    time.sleep(.1)
   raise AssertionError(progress.read_text() if progress.exists() else 'worker never started')
  put('answers','1\ninstall-'+b+'\n')
  with open('answers') as inp,open('terminal','w') as log:
   proc=subprocess.Popen(shell+['drop','--install-first-time'],stdin=inp,stdout=log,stderr=log,start_new_session=True)
   try:
    until(lambda:P('paused').exists() or proc.poll() is not None)
    assert P('paused').exists(),P('terminal').read_text()
    assert 'BACKGROUND STARTED' in progress.read_text()
    os.killpg(proc.pid,signal.SIGHUP)
    if proc.poll() is None:proc.kill()
    proc.wait()
    assert lock.exists() and misc.read_bytes()==initial
    conflict=subprocess.run(shell+['run','--install-first-time'],input='1\ninstall-'+b+'\n',text=True,capture_output=True)
    assert conflict.returncode and 'Installer busy' in conflict.stdout
   finally:
    put('release','')
   until(lambda:not lock.exists())
   assert P('rebooted').exists() and P('ro').read_text().strip()=='1',progress.read_text()
   assert 'READBACK=PASS' in progress.read_text() and 'BOOTCTRL=PASS' in progress.read_text()
   assert misc.read_bytes()==initial[:-8]+bytes.fromhex('0e0201000f050000' if a=='a' else '0f0500000e020100')
   assert P(f'dev/mmcblk0p{root}').read_bytes()==saved
   print('PASS disconnect and duplicate exclusion',a,b)
  for f in ['rebooted','release','paused']:P(f).unlink()
  misc.write_bytes(initial)
  put(f'dev/mmcblk0p{dest}','stock');put(f'dev/mmcblk0p{boot}','stock')
  put('bad',s.replace(marker,'  false\n'+marker))
  failed=subprocess.run(shell+['bad','--install-first-time'],input='1\ninstall-'+b+'\n',text=True,capture_output=True)
  assert failed.returncode and 'STOP' in progress.read_text()
  assert not lock.exists() and not P('rebooted').exists() and misc.read_bytes()==initial
  assert P('ro').read_text().strip()=='1'
  report=run('guide',guide='1\ninstall-'+b+'\n')
  assert ('READBACK=PASS' if a=='a' else 'Data yang ditulis telah disahkan') in report
  assert all(str(i)+'/8' in report for i in range(1,9))
  print(report)
  assert P('rebooted').exists();P('rebooted').unlink()
  expected=initial[:-8]+bytes.fromhex('0e0201000f050000' if a=='a' else '0f0500000e020100')
  assert misc.read_bytes()==expected
  misc.write_bytes(initial)
  assert misc.read_bytes()==initial and not P('rebooted').exists()
  # Recover from a fully staged pair without downloading or rewriting images.
  before=[P(f'dev/mmcblk0p{n}').stat().st_mtime_ns for n in (dest,boot)]
  run('switch',False)
  parked=bytearray(expected);off=2056 if b=='a' else 2060;parked[off]=13
  mismatch=parked.copy();mismatch[off+1]=3;misc.write_bytes(mismatch)
  run('switch',False);assert misc.read_bytes()==mismatch
  exhausted=parked.copy();exhausted[off+1]=0;misc.write_bytes(exhausted)
  run('switch',False);assert misc.read_bytes()==exhausted
  misc.write_bytes(parked)
  with P(f'dev/mmcblk0p{dest}').open('r+b') as im:
   old=im.read(1);im.seek(0);im.write(bytes([old[0]^1]));im.flush()
   run('switch',False);assert misc.read_bytes()==parked
   im.seek(0);im.write(old);im.seek(-1,2);last=im.read(1);im.seek(-1,2);im.write(bytes([last[0]^1]))
  run('switch');assert misc.read_bytes()==expected
  assert any(x.read_bytes()==parked[2048:] for x in P('.').glob('backup.*'))
  P('rebooted').unlink()
  with P(f'dev/mmcblk0p{dest}').open('r+b') as im:
   im.seek(-1,2);im.write(last)
  misc.write_bytes(initial)
  before=[P(f'dev/mmcblk0p{n}').stat().st_mtime_ns for n in (dest,boot)]
  run('trial')
  assert before==[P(f'dev/mmcblk0p{n}').stat().st_mtime_ns for n in (dest,boot)]
  assert P('rebooted').exists();P('rebooted').unlink()
  assert misc.read_bytes()==initial[:-8]+bytes.fromhex('0e0201000f050000' if a=='a' else '0f0500000e020100')
  assert P(f'dev/mmcblk0p{root}').read_bytes()==saved
  put('proc/cmdline',f'bootslot={b} root=./dev/mmcblk0p{dest}\n')
  put('kernel','6.12.118');put('etc/telstra-image','612-39');put('tmp/bootguard.ok','')
  run('resume',False)
  put('tmp/junwrt-tries.ok','')
  correct=misc.read_bytes()
  corrupt=bytearray(correct);corrupt[2057 if b=='a' else 2061]=1
  misc.write_bytes(corrupt);run('resume',False);misc.write_bytes(correct)
  run('resume');P('tmp/junwrt-tries.ok').unlink();P('etc/telstra-image').unlink()
  put(f'dev/mmcblk0p{dest}','stock');put(f'dev/mmcblk0p{boot}','stock')
  print(a,b,'PASS')
