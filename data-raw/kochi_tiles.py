# SPDX-License-Identifier: GPL-2.0-only WITH Universal-FOSS-exception-1.0
"""Makes the small test tiles in tests/testthat/data/tiles. Run it in the project's folder."""
import gzip, json, math, os, urllib.request

AGENT = {"User-Agent": "bhoopatam-tests (https://github.com/s7u512/bhoopatam)"}


def get(url):
    data = urllib.request.urlopen(urllib.request.Request(url, headers=AGENT), timeout=30).read()
    return gzip.decompress(data) if data[:2] == b"\x1f\x8b" else data


address = json.loads(get("https://tiles.openfreemap.org/planet"))["tiles"][0]
def varint(b,i):
    r=s=0
    while True:
        c=b[i]; i+=1; r|=(c&127)<<s; s+=7
        if c<128: return r,i
def layers(b):
    i=0
    while i<len(b):
        a=i; tag,i=varint(b,i); n,i=varint(b,i); body=b[i:i+n]; i+=n
        assert tag==0x1a
        j=0; name=None
        while j<len(body):
            t,j=varint(body,j)
            if t&7==2:
                n2,j=varint(body,j)
                if t>>3==1: name=body[j:j+n2].decode(); break
                j+=n2
            elif t&7==0: _,j=varint(body,j)
        yield name,b[a:i]
os.makedirs('tests/testthat/data/tiles',exist_ok=True)
lat,lon=9.9679032,76.2444378; n=2**14
def X(l): return int((l+180)/360*n)
def Y(l): return int((1-math.asinh(math.tan(math.radians(l)))/math.pi)/2*n)
d=2500*1.02/111000
for x in range(X(lon-d),X(lon+d)+1):
    for y in range(Y(lat+d),Y(lat-d)+1):
        b=get(address.format(z=14,x=x,y=y))
        out=b''.join(p for nme,p in layers(b) if nme in('transportation','water','landcover','park'))
        z=gzip.compress(out,9,mtime=0); open(f'tests/testthat/data/tiles/{x}_{y}.mvt.gz','wb').write(z)
