"""Reader for the Roblox binary chunks in the 0.1.1 place."""
from struct import pack,unpack_from
from pathlib import Path
import ctypes as ct
import zstandard as zs
def u(data,i=0):return unpack_from('<I',data,i)[0]
def s(data,i=0):return data[i+4:i+4+u(data,i)]
def string(v):
    if isinstance(v,str):v=v.encode()
    return pack('<I',len(v))+v
def strings(b):
    p=0
    while p<len(b):
        yield s(b,p)
        p+=4+u(b,p)
    assert p==len(b)
def ints(b):
    count=len(b)//4
    for j in range(count):
        n=int.from_bytes(b[j::count],'big')
        yield (n>>1)^-(n&1)
def refs(b):
    p=0
    for x in ints(b):
        p+=x
        yield p
def read(path):
    data=Path(path).read_bytes()
    header=data[:32]
    i=32
    chunks=[]
    while i<len(data):
        name,c,d,r=unpack_from('<4sIII',data,i)
        i+=16
        b=data[i:i+(c or d)]
        i+=len(b)
        if c:
            if b[:4]==b'\x28\xb5\x2f\xfd':
                b=zs.ZstdDecompressor().decompress(b,d)
            else:
                raw=ct.create_string_buffer(d)
                assert ct.CDLL('liblz4.so.1').LZ4_decompress_safe(b,raw,c,d)==d
                b=raw.raw
        assert len(b)==d
        chunks.append((name,b))
    return header,chunks
def inspect(chunks):
    groups={}
    props={}
    parents={}
    for kind,b in chunks:
        if kind==b'INST':
            pos=8+u(b,4)
            n=u(b,pos+1)
            groups[u(b)]=(s(b,4).decode(),list(refs(b[pos+5:pos+5+n*4])))
        elif kind==b'PROP':
            pos=8+u(b,4)
            props.setdefault(u(b),{})[s(b,4).decode()]=(b[pos],b[pos+1:])
        elif kind==b'PRNT':
            k=5+4*u(b,1)
            parents=dict(zip(refs(b[5:k]),refs(b[k:])))
    return groups,props,parents
if __name__=='__main__':
    import sys
    groups,props,parents=inspect(read(sys.argv[1])[1])
    for key,(k,ids) in groups.items():
        p=props.get(key,{})
        ns=list(strings(p['Name'][1])) if 'Name' in p else [b'']*len(ids)
        if k in ['ModuleScript','Folder','ServerStorage','Workspace','Model','Part','StringValue','Camera','Lighting','ServerScriptService','Script']:
            print(key,k,len(ids),[(i,n.decode(),parents[i]) for i,n in zip(ids,ns)][:36])
            print(' '.join(f'{a}:{t:x}/{len(v)}' for a,(t,v) in p.items()))
        if k=='Workspace':
            print({a:v for a,v in p.items() if 'Gravity' in a or 'Stream' in a})
        if k=='StringValue': print(str(list(strings(p['Value'][1])))[:350])
    print('last',max(parents),len(parents))

def weave(v):
    if not v:return b''
    return b''.join(b''.join(v)[i::len(v[0])] for i in range(len(v[0])))
def split(b,n):
    if not n:return []
    assert len(b)%n==0
    return [b[i::n] for i in range(n)]
def zigzag(a):
    return pack('>I',(a<<1)^(a>>31))
def diff(ids):
    return weave([zigzag(i-j) for i,j in zip(ids,[0]+ids)])
def f32(v):
    b=unpack_from('>I',pack('>f',v))[0]
    return pack('>I',((b<<1)&0xffffffff)|(b>>31))
def vector(v,old=b''):
    n=len(old)//3
    return b''.join(weave(split(old[axis*n:(axis+1)*n],n//4) + [f32(p[axis]) for p in v]) for axis in range(3))
def frames(values,old=b'',count=0):
    seq=old[:len(old)-12*count]
    for xyz,rot in values:
        seq+=b'\2' if not rot else b'\0'+pack('<9f',*rot)
    return seq+vector([xyz for xyz,rot in values],old[len(old)-12*count:])
def attr_version(b):
    return b.replace(string('RushVersion')+b'\x02'+string('0.1.1'),string('RushVersion')+b'\x02'+string('0.2.1'))
def extend(name,typ,old,count,new):
    if typ==1:
        default='Default' if name=='CollisionGroup' else ''
        return old+b''.join(string(r.get(name,default)) for r in new)
    if typ in (2,25):
        return old+bytes([r.get(name,2 if typ==25 else 0) for r in new])
    if typ==16:
        return frames([r.get(name,((0,0,0),None)) for r in new],old,count)
    if typ in (12,14):
        return vector([r.get(name,(0,0,0)) for r in new],old)
    if typ==34: # Content. All folder icons are default Content.none.
        assert not any(old) and len(old)==4*count+12
        return bytes(len(old)+4*len(new))
    rows=split(old,count)
    for r in new:
        v=r.get(name,0)
        if typ==3: z=zigzag(v)
        elif typ==4: z=f32(v)
        elif typ==18: z=pack('>I',v)
        elif typ==26: z=bytes.fromhex(v)
        elif typ==27: z=pack('>Q',1)
        elif typ==28: z=bytes(4)
        elif typ==31: z=pack('>IIQ',r['id'],0x0b4190c2,0xc101fb10ad571a9a) if name=='UniqueId' else bytes(16)
        elif typ==33: z=bytes(8)
        else: raise ValueError((name,typ))
        assert len(z)==len(rows[0])
        rows.append(z)
    return weave(rows)

def strings_manifest(data):
    off=4
    for _ in range(u(data)):
        key=s(data,off)
        off+=4+len(key)
        assert data[off]==2
        value=s(data,off+1)
        off+=5+len(value)
        yield key.decode(),value.decode()
    assert off==len(data)

class Place:
    def __init__(self,base='RushIt_0.1.1.rbxl'):
        self.h,self.chunks=read(base)
        self.groups,self.props,self.parents=inspect(self.chunks)
        self.n=len(self.parents)
        assert self.n==212 and self.groups[44][0]=='Part'
        self.additions={28:[],41:[],44:[],68:[]}
        self.sources={f.name.split('.')[0]:f.read_bytes() for f in Path('src').rglob('*.luau')}
        self.add(41,115,Name='IslandClock',ScriptGuid='{8BA41246-C8BF-4827-931E-FABEE31BFE10}',
                 Source=self.sources['IslandClock'])
        self.folders={'Workspace':0,'ServerStorage':192}
        self.add(68,192,Name='Mapa',Value='Wildwood Island')
        for n in (2,5,7):self.parents[n]=self.folder('ServerStorage/Treino')
    def add(self,group,parent,**vals):
        k=len(self.parents)
        self.parents[k]=parent
        self.additions[group].append(dict(id=k,**vals))
        return k
    def folder(self,key):
        if key not in self.folders:
            base,name=key.rsplit('/',1)
            self.folders[key]=self.add(28,self.folder(base),Name=name)
        return self.folders[key]
    def prop(self,key,attr,typ,data):
        count=len(self.groups[key][1])
        updated={'CheckpointService','NetworkService','ClientBootstrap','Config'}
        if self.groups[key][0] in ('ModuleScript','LocalScript','Script') and attr in ('Source','AttributesSerialize'):
            values=list(strings(data))
            for i,name in enumerate(strings(self.props[key]['Name'][1])):
                name=name.decode()
                if attr=='Source':
                    values[i]=self.sources[name]
                elif name in updated:
                    values[i]=attr_version(values[i])
            data=b''.join(map(string,values))
        if key==89 and attr in ('StreamingMinRadius','StreamingTargetRadius'):
            data=zigzag(128 if attr=='StreamingMinRadius' else 448)
        if key==28 and attr=='AttributesSerialize':
            rows=list(strings(data))
            # The version manifest here contains only string attributes.
            values=iter(strings_manifest(rows[-1]))
            entries=dict(values)
            for a in updated | {'RushVersion','InstalledVersion'}:
                entries[a]='0.2.1'+entries[a][5:]
            entries['Components']+=',IslandClock'
            entries['ClientBootstrap']+=',IslandClock'
            entries['IslandClock']='0.2.1 / TouchWidgets'
            entries['ReleaseName']='Islands Overhaul'
            rows[-1]=pack('<I',len(entries))+b''.join(string(a)+b'\x02'+string(v) for a,v in sorted(entries.items()))
            data=b''.join(map(string,rows))
        if key==15 and attr in ('CFrame','Focus'):
            from math import cos,sin
            a=-.335
            data=frames([((-65,94,320),(1,0,0,0,cos(a),-sin(a),0,sin(a),cos(a)))]) if attr=='CFrame' else frames([((-65,24,120),None)])
        if key in self.additions:
            data=extend(attr,typ,data,count,self.additions[key])
        return data
    def save(self,file):
        compress=zs.ZstdCompressor(level=12)
        output=bytearray(self.h[:20]+pack('<I',len(self.parents))+self.h[24:])
        # Roblox writes children before their parents.
        children={}
        for k,v in self.parents.items(): children.setdefault(v,[]).append(k)
        order=[]
        def visit(parent):
            for k in children.get(parent,[]):visit(k)
            if parent!=-1:order.append(parent)
        visit(-1)
        assert len(order)==len(self.parents)
        for kind,b in self.chunks:
            if kind==b'INST' and u(b) in self.additions:
                key=u(b)
                ids=self.groups[key][1]+[r['id'] for r in self.additions[key]]
                b=b[:9+u(b,4)]+pack('<I',len(ids))+diff(ids)
            elif kind==b'PROP':
                offset=9+u(b,4)
                b=b[:offset]+self.prop(u(b),s(b,4).decode(),b[offset-1],b[offset:])
            elif kind==b'PRNT':
                b=b'\0'+pack('<I',len(order))+diff(order)+diff([self.parents[k] for k in order])
            if kind==b'END\0':
                output+=pack('<4sIII',kind,0,len(b),0)+b
            else:
                packed=compress.compress(b)
                output+=pack('<4sIII',kind,len(packed),len(b),0)+packed
        Path(file).write_bytes(output)
        print(file,len(order),'instances',len(output),'bytes')
