"""blender -b -t 2 -P art/models.py (from the repository root).
Authoring coordinates: X right, Y up, Z toward the snout.
Export a tiny indexed, coloured triangle stream for both Roblox renderers.
"""
import bpy, math
from mathutils import Vector
from pathlib import Path
from math import sin,cos,pi
bpy.ops.wm.read_factory_settings(use_empty=True)
output=Path('src/client/Sculpt.luau')
out=['-- Generated in Blender by art/models.py','return {']
def start(name,colors):
    global points,faces,indices,paint,palette,title
    points=[];faces=[];indices={};paint=[];title=name;palette=colors.split()
def vert(p):
    k=tuple(round(x,3) for x in p)
    if k not in indices:
        indices[k]=len(points)
        points.append((k[0],-k[2],k[1]))
    return indices[k]
def poly(col,*p):
    f=tuple(vert(x) for x in p)
    faces.append(f);paint.append(col)
def done():
    me=bpy.data.meshes.new(title)
    me.from_pydata(points,[],faces);me.update()
    ob=bpy.data.objects.new(title,me)
    bpy.context.collection.objects.link(ob)
    for c in palette:
        mat=bpy.data.materials.new(c);mat.diffuse_color=tuple((int(c[i:i+2],16)/255)**2.2 for i in (0,2,4))+(1,)
        me.materials.append(mat)
    for face,i in zip(me.polygons,paint):face.material_index=i
    me.calc_loop_triangles()
    print(title,len(me.vertices),len(me.loop_triangles))
    out.append(title+'={colors={'+','.join('0x'+x for x in palette)+'},v={')
    for v in me.vertices:
        x,z,y=v.co
        out.append('{%g,%g,%g},'%(round(x,3),round(y,3),round(z,3)))
    out.append('},f={')
    for t in me.loop_triangles:
        assert t.area>1e-6
        out.append('{%d,%d,%d,%d},'%(*[i+1 for i in t.vertices],t.material_index+1))
    out.append('}},')
def loft(sections,cols):
    rows=[]
    for z,w,lo,hi in sections:
        rows.append([(0,hi,z),(w,(hi+lo)*.5,z),(w*.78,lo,z),(-w*.78,lo,z),(-w,(hi+lo)*.5,z)])
    for a,b in zip(rows,rows[1:]):
        for i,c in enumerate(cols):poly(c,a[i-1],a[i],b[i],b[i-1])
    poly(cols[2],*rows[0]);poly(cols[0],*reversed(rows[-1]))
def prong(a,b,r,c,d):
    axis=Vector(b)-Vector(a);u=axis.orthogonal().normalized()*r;v=axis.normalized().cross(u)
    pts=[Vector(a)+u*cos(i*2*pi/3)+v*sin(i*2*pi/3) for i in range(3)]
    for i in range(3):poly(d if i==1 else c,pts[i-1],pts[i],b)
    poly(d,*pts)
start('Tide','073568 0975bd 16c4eb 73faff edffff 041d4a ffd65a 008dce')
loft([(-1.52,.73,-.65,.72),(-.32,1.37,-.56,1.54),(.91,.99,-.32,1.04),(1.83,.73,-.24,.54),(2.54,.78,-.16,.72)],[2,1,0,1,2])
loft([(-.7,.94,-1.03,-.34),(.6,.96,-1.08,-.54),(2.36,.62,-1.23,-.90)],[5,3,2,3,5])
for s in [-1,1]:
    def P(x,y,z):return (x*s,y,z)
    def blade(a,b,root,tip,c,d):
        poly(c,P(*a),P(*root),P(*tip));poly(d,P(*root),P(*b),P(*tip))
    # Hinged cheek, mouth cavity, paired serrated ivory canines
    poly(5,P(.79,-.4,.05),P(.53,-.19,2.48),P(.53,-.92,2.34),P(.82,-.68,.05))
    for z,y,length in [(2.18,-.17,.61),(1.59,-.21,.32),(.99,-.28,.27)]:
        prong(P(.59,y,z),P(.64,y-length,z-.09),.165,4,3)
    prong(P(.53,-.97,1.87),P(.55,-.62,1.96),.13,4,3)
    poly(5,P(.59,-.89,2.38),P(.64,-1,2.29),P(.55,-.19,2.44),P(.63,-.17,2.5))
    # Dark socket, luminous iris, black slit, swept brow.
    poly(5,P(1.48,1.18,-.08),P(.91,.3,1.27),P(1.23,.21,.77),P(1.46,.43,.12))
    poly(1,P(1.48,1.18,-.08),P(1.46,.43,.12),P(1.18,.35,-.32))
    poly(1,P(1.48,1.18,-.08),P(1.18,.35,-.32),P(.66,1.16,-.32))
    poly(1,P(1.23,.21,.77),P(1.46,.43,.12),P(.92,.1,.52))
    poly(6,P(1.52,.89,.05),P(1,.39,1.21),P(1.34,.33,.63))
    poly(4,P(1.48,.74,.23),P(1.05,.41,1.16),P(1.34,.35,.66))
    poly(5,P(1.31,.6,.67),P(1.26,.35,.78),P(1.22,.49,.89))
    blade((.65,.68,1.32),(.96,.36,1.21),(1.28,1.09,.21),(1.89,1.54,-1.12),4,3)
    blade((.66,.42,1.32),(.91,.22,1.16),(1.42,.15,.28),(2.32,.68,-1.85),3,1)
    blade((.91,.07,.94),(.83,-.65,.27),(1.45,-.27,-.13),(2.01,-.53,-2.13),2,0)
    blade((.85,-.38,.42),(.65,-.98,-.25),(1.22,-.63,-.45),(1.41,-1.42,-1.87),3,7)
    blade((.37,1.17,.21),(1.1,.35,-.44),(1.23,1.17,-.87),(1.75,1.33,-2.61),2,1)
    blade((.19,1.36,-.35),(.86,.89,-.37),(.83,1.39,-1.21),(1.16,1.88,-3),3,7)
    # Forked antlers
    prong(P(.64,1.06,-.35),P(1.13,2.15,-1.32),.32,3,1)
    prong(P(.99,1.78,-.99),P(1.49,2.75,-2.64),.17,4,3)
    prong(P(1.04,1.98,-1.14),P(.91,2.72,-1.19),.135,4,2)
    poly(0,P(.47,.45,2.56),P(.71,.28,2.56),P(.41,.18,2.56))
    blade((.06,.81,1.12),(.48,.56,1.23),(.09,1.22,.59),(.04,1.9,-.88),4,2)
    prong(P(.31,-1,2.21),P(.42,-1.86,1.43),.18,3,1)
prong((0,1.19,-.63),(0,2.34,-2.35),.51,3,2)
done()
# A scalloped, backwards streaming fire mantle. Exposed gaps show the hot core.
start('Mantle','ff3611 ff7b0a ffb31c ffe456 fff897')
def polar(t,r,z):return (cos(t)*r,sin(t)*r,z)
for i in range(11):
    a=2*pi*i/11
    L=1.14+.6*sin(i*7.4)+.32*cos(i*2)
    p=polar(a-.21,.29,.95);q=polar(a-.31,.92,.34);r=polar(a+.3,.94,.36)
    tip=polar(a+.84,1.22,-L);m=polar(a+.16,1.16,-.31)
    poly(4,p,q,r);poly(3-i%2,q,r,m);poly(1+i%2,m,r,tip)
    poly(0,q,m,polar(a+.17,1.28,-.84-.45*cos(i*4)))
done()
output.write_text('\n'.join(out+['}'])+'\n')
