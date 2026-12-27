"""Run from repository root. Requires Python 3.10+ and cryptography."""
import argparse, gzip, hashlib, json, os, re
from pathlib import Path
from cryptography.hazmat.primitives import hashes,serialization as ser
from cryptography.hazmat.primitives.asymmetric import padding,rsa
p=argparse.ArgumentParser()
p.add_argument('key',type=Path)
p.add_argument('--generate',action='store_true')
p.add_argument('--assets',type=Path)
p.add_argument('--tag')
p.add_argument('--build',type=int)
p.add_argument('--kseller',action='store_true')
a=p.parse_args()
prefix='kseller-' if a.kseller else ''
if a.key.resolve().is_relative_to(Path.cwd().resolve()):
    p.error('Store the private key outside this checkout')
pub=Path('ota-public.pem')
if a.generate:
    if pub.exists(): p.error('Existing trust anchor. Rotate separately.')
    key=rsa.generate_private_key(public_exponent=65537,key_size=3072)
    with os.fdopen(os.open(a.key,os.O_CREAT|os.O_WRONLY|os.O_EXCL,0o600),'wb') as f:
        f.write(key.private_bytes(ser.Encoding.PEM,ser.PrivateFormat.PKCS8,ser.NoEncryption()))
    pub.write_bytes(key.public_key().public_bytes(ser.Encoding.PEM,ser.PublicFormat.SubjectPublicKeyInfo))
    print('Public key SHA-256',hashlib.sha256(pub.read_bytes()).hexdigest())
    raise SystemExit
key=ser.load_pem_private_key(a.key.read_bytes(),password=None)
if not a.assets or not a.tag or not re.fullmatch('[a-zA-Z0-9_-]+',a.tag) or not a.build or a.build<36:
    p.error('Provide --assets, --tag and --build')
if a.tag!=f'r35-{prefix}b{a.build}': p.error('Tag must match edition and build')
def sha(b): return hashlib.sha256(b).hexdigest()
if sha(pub.read_bytes()) not in Path('install.sh').read_text(): p.error('Installer trust anchor mismatch')
m=dict(board='telstra,meteor2',build=a.build,tag=a.tag,blockdev=sha(Path('bin/blockdev-arm64').read_bytes()))
for name,size in [('root',268435456),('boot-a',33554432),('boot-b',33554432)]:
    data=(a.assets/(name+'.gz')).read_bytes()
    raw=gzip.decompress(data)
    if len(raw)!=size: p.error('Size mismatch '+name)
    k=name.replace('-','_')
    m[k]=sha(raw)
    m[k+'_gz']=sha(data)
    if k=='root':
        n=int.from_bytes(raw[40:48],'little')
        if raw[:4]!=b'hsqs' or not 0<n<size:p.error('Invalid SquashFS')
        m.update(system_bytes=n,system=sha(raw[:n]))
payload=(json.dumps(m,indent=2,sort_keys=True)+'\n').encode()
sig=key.sign(payload,padding.PKCS1v15(),hashes.SHA256())
ser.load_pem_public_key(pub.read_bytes()).verify(sig,payload,padding.PKCS1v15(),hashes.SHA256())
Path(prefix+'manifest.json').write_bytes(payload)
Path(prefix+'manifest.sig').write_bytes(sig)
