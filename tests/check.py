import base64, json, re, struct, subprocess, sys, xml.etree.ElementTree as ET
from pathlib import Path
root=ET.parse(sys.argv[1]).getroot()
names=[i.findtext("Properties/string[@name='Name']") for i in root.iter('Item')]
assert all(n in names for n in ('Lake','Species','Models','Lighting','Weather','HUD','Persistence','Main','Terrain','Angling','Camera'))
assert 'fps' not in names and 'Armory' not in names
cfg=json.load(open("release.json"))
assert cfg['universeId']==10795145990 and cfg['placeId']==77891325947092
assert json.load(open('default.project.json'))['servePlaceIds']==[77891325947092]
stats=json.load(open('art/stats.json'))
assert len(stats)==23
cache=Path('tests/.bin')
cache.mkdir(exist_ok=True)
sums=0
for name,counts in stats.items():
    raw=Path(f"src/shared/Geometry/{name}.luau").read_text()
    assert name in names
    for i,st in enumerate(re.findall(r'"(.*?)"',raw)):
        if not st:continue
        compressed=base64.b64decode(st,validate=True)
        (cache/re.sub(r'[^A-Za-z0-9]','X',st[-40:])).write_bytes(compressed)
        buf=subprocess.run(['zstd','-q','-dc'],input=compressed,capture_output=True,check=True).stdout
        if i:
            assert len(buf)==counts[2]*21
            continue
        nv,nf,scale=struct.unpack_from('<HHH',buf)
        assert [nv,nf]==counts[:2] and 0<nf<20000 and nv<60000
        assert len(buf)==6+nv*9+nf*6 and scale>0
        sums+=nf
        for tri in struct.iter_unpack('<HHH',buf[6+nv*9:]):
            assert len(set(tri))==3 and max(tri)<nv
        pts=list(struct.iter_unpack('<hhhBBB',buf[6:6+nv*9]))
        span=[(max(axis)-min(axis))/scale for axis in list(zip(*pts))[:3]]
        if name=='Hazel':assert 8<span[1]<9
        if name=='Pier':assert 53<span[2]<57 and 9<span[0]<12
        if name in ['Trout','Pike','Carp','Lunar','Perch']:assert 3<span[0]<4
print('Validated place, destination, 23 meshes,',sums,'triangles')
