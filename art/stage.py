"""blender -b -t 8 -P art/stage.py. World units in studs. -Z faces the player on a seat."""
import bpy, math, os, json, random
from math import cos,sin,pi,radians as rad
from mathutils import Matrix as M, Vector as V
random.seed(23)
bpy.ops.wm.read_factory_settings(use_empty=True)
lib={}
ink='191537'; deep='271957'; plum='463083'; gold='FFB615'; light='FFE98C'; pink='FF3078'; aqua='24EEEA'; purple='904CFF'; white='EFEEFF'; blue='2861DF'; sky='46BCFF'; red='F03229'
def begin(n):
    global items
    lib[n]=items=[]
def add(shape,p,size,col,mat='S',rot=None):
    items.append([shape,col,mat,*[round(x,4) for x in [*p,*size,*sum([list(row) for row in (rot if rot is not None else M.Identity(3))],[])]]])
def box(p,d,c,m='S',tilt=0,roll=0):
    add('b',p,d,c,m,M.Rotation(rad(tilt),3,'X')@M.Rotation(rad(roll),3,'Z'))
def orb(p,d,c,m='S'):add('s',p,d,c,m)
def tube(a,b,d,c,m='S'):
    a,b=V(a),V(b)
    add('c',(a+b)/2,((b-a).length,d,d),c,m,V((1,0,0)).rotation_difference((b-a).normalized()).to_matrix())
def disk(x,y,z,d,h,c,m='S'):tube((x,y-h/2,z),(x,y+h/2,z),d,c,m)
def star(x,y,z,s,c):
    for k in [0,72,144,216,288]:
        t=rad(k)
        box((x-s*.18*sin(t),y+s*.18*cos(t),z),(s*.26,s*.58,.12),c,'N',0,k)
for i,(base,trim,leg) in enumerate([('DE652B','FFB54A','324275'),('07A6C4',aqua,'1083AE'),(ink,pink,ink),('872562','FF5A8B','672644'),('96277B',gold,gold),('353F64','709AC5',ink),(white,'FF5252','C47537'),('BAD9FF',white,sky),('332446','FF5616',red),('37196D',aqua,purple)],1):
    begin('Seat'+str(i))
    if i in (3,6):
        disk(0,.8,0,.43,1.4,leg,'M')
        for k in range(5):
            a=2*pi*k/5; x,z=1.37*cos(a),1.37*sin(a)
            tube((0,.55,0),(x,.32,z),.21,leg,'M')
            orb((x,.21,z),(.46,.46,.46),trim)
    elif i==7:
        for x in (-1.23,1.23):
            for s in (-1,1):tube((x,.1,s*1.25),(x,2.2,-s*.9),.25,leg)
            tube((x,.45,.36),(x,3.8,1.5),.23,leg)
    elif i in (8,10):
        disk(0,.6,0,2.6,.24,leg,'N');disk(0,.9,0,2.28,.42,base)
        if i==8:
            for x in (-.9,0,.9):orb((x,1,0),(1.7,1.5,2.6),trim)
    else:
        for x in (-1,1):
            for z in (-.89,.89):
                tube((x*1.13,.1,z*1.14),(x,1.55,z),.34 if i!=2 else .46,leg,'M' if i==1 else 'S')
    box((0,1.53,0),(2.75,.44,2.34),base)
    if i!=7:box((0,1.77,-.05),(2.7,.2,2.35),trim,'N' if i in (9,10) else 'S')
    if i==1:
        for x in (-1.06,1.06):
            tube((x,1.37,.91),(x,3.9,1.26),.2,leg,'M')
            orb((x,3.39,.98),(.13,.13,.15),leg)
        box((0,3.35,1.25),(2.91,1.21,.34),trim,'W',8)
        box((0,3.96,1.34),(2.94,.13,.39),base,'W',8)
    elif i==7:
        for k in range(7):
            x=(k-3)*.345;c=base if k%2 else trim
            box((x,2.73,1.11),(.345,2.32,.2),c,'S',18)
            box((x,1.82,-.15),(.345,.16,2.1),c)
    elif i==8:
        for x,y in [(-.9,2.85),(.9,2.85),(0,3.54)]:orb((x,y,1.16),(1.86,2.27,1.43),trim)
        star(0,3.52,.39,1.1,gold)
    elif i==2:
        for x in (-1.2,1.2):box((x,2.69,1),(.35,2.52,.5),leg,'S',8)
        for n in range(3):box((0,2.5+n*.6,1+.09*n),(2.3,.42,.37),base,'S',8)
        tube((-1.36,3.95,1.24),(1.36,3.95,1.24),.37,trim)
    else:
        h={3:3.05,4:2.2,5:3.36,6:2.14,9:2.8,10:2.3}[i]
        box((0,1.63+h*.5,1.08),(2.51,h,.62),base,'S',6)
        for s in (-1,1):
            x=s*1.28
            if i in (3,5,9,10):
                box((x,1.59+h*.5,1.02),(.27,h,.74),trim,'N' if i in (9,10) else 'S',6)
            if i in (4,5,9):
                tube((x,2.33,-1.2),(x,2.33,1.1),.77 if i==4 else .5,trim)
                box((x,1.94,0),(.49,.95,1.92),base)
            if i in (3,6):
                box((x,2.02,0),(.18,.91,.26),leg)
                box((x,2.44,0),(.37,.23,1.28),trim)
            if i==5:
                orb((x,5,1.2),(.57,.57,.57),gold)
                box((.61*s,5.14,1.29),(1.7,.31,.55),gold,'S',0,-29*s)
            if i==9:
                box((.65*s,4.25,1.31),(.51,1.3,.53),leg,'S',0,-27*s)
                box((.49*s,3.43,.64),(.12,1.25,.14),gold,'N',0,-26*s)
        if i==3:
            box((0,4.09,.79),(1.51,.53,.47),trim)
            box((0,2.28,.59),(1.76,.54,.46),plum)
        if i==4:
            for x in [-.66,0,.66]:orb((x,3.05,.74),(.26,.26,.23),trim)
        if i==5:star(0,4.37,.69,1.42,light)
        if i==10:
            orb((0,3.98,1.1),(1.76,1.76,1.76),purple,'N')
            box((0,4.04,.15),(3.1,.15,.2),aqua,'N',0,20)
            star(-1,4.69,.91,.76,light)
begin('Stack')
box((0,6,0),(7.7,12,4.5),ink)
for x in (-3.79,3.79):box((x,6,-2.2),(.27,12,.3),purple,'N')
for y,d in [(3.78,6.28),(9.25,4.11)]:
    for j,(size,col) in enumerate([(1,plum),(.91,aqua if y>5 else pink),(.84,ink),(.66,'37366A'),(.46,ink),(.31,'6556A9')]):
        tube((0,y,-2-j*.21),(0,y,-2.3-j*.21),d*size,col,'N' if j==1 else 'S')
begin('Truss')
for x in (-1,1):
    for z in (-1,1):disk(x,12,z,.28,24,plum,'M')
for j in range(8):
    s=1 if j%2 else -1
    for z in (-1,1):tube((-s,j*3,z),(s,j*3+3,z),.16,sky if j%2 else plum,'M')
begin('Arch')
for x in [-5.5,5.5]:
    disk(x,4,0,.63,8,plum)
    disk(x,4,-.38,.19,7.7,pink,'N')
box((0,8,0),(12,2.5,1),purple)
box((0,8,-.5),(11.55,2.14,.2),ink)
begin('Mirror')
orb((0,0,0),(7,7,7),'7977CB','M')
for j in range(-3,4):
    t=j*.37
    for k in range(16):
        a=pi*k/8
        add('b',(3.47*cos(t)*sin(a),3.47*sin(t),3.47*cos(t)*cos(a)),(1.22*cos(t),1.12,.18),random.choice([sky,aqua,'C0D4FF',white,'B9A7FF',purple]),'N' if k%5==0 else 'M',M.Rotation(a,3,'Y')@M.Rotation(-t,3,'X'))
begin('Wall')
box((0,13,0),(18,40,1.4),deep)
for k in range(8):
    h=3+random.random()*8
    box(((k-3.5)*1.83,h/2+4,-.77),(1.37,h,.47),plum)
    box(((k-3.5)*1.83,h+4,-1.02),(1.37,.41,.35),purple if k%2 else pink,'N')
for y in (16,28):box((0,y,-.8),(18,.3,.31),aqua,'N')
begin('Sign')
for j,col in enumerate([purple,pink,ink]):
    box((0,0,-j*.51),(32-j*1.18,11-j*.87,1),col,'N' if j==1 else 'S')
for x in (-16,16):star(x,0,-2,4,light)
begin('Base')
for y,w,d,c,m in [(-3,6,75,plum,'S'),(-1.45,.4,76,pink,'N'),(-.6,.7,75,deep,'S'),(-.21,.36,74,aqua,'N'),(-.12,.23,73,ink,'S')]:disk(0,y,0,d,w,c,m)
begin('Deck')
for y,c in [(5.4,plum),(5.84,purple)]:box((0,y,52),(68,.34,25),c)
for x in [-32,-16,0,16,32]:box((x,6,40),(.41,1,.41),pink,'N')
box((0,6.5,40),(64,.21,.25),pink,'N')
for x,c in [(-23,pink),(23,aqua),(0,gold)]:
    disk(x,6.1,57,10,.2,c,'N')
    disk(x,6.23,57,9,.2,deep)
begin('Podium')
for x,h,c in [(-6,2,sky),(0,3.5,gold),(6,1.2,pink)]:
    disk(x,h/2,0,6,h,c); disk(x,h,0,6,.2,light,'N')
with open('src/shared/Models.luau','w') as f:
    f.write('-- Generated in Blender by art/stage.py. Local frames in studs.\nreturn {\n')
    for name,parts in lib.items():
        f.write(name+'={\n')
        for data in parts:f.write('{'+json.dumps(data,separators=(',',':'))[1:-1].replace('.0,',',')+'},\n')
        f.write('},\n')
    f.write('}\n')
s=bpy.context.scene
s.render.engine='CYCLES';s.cycles.samples=24;s.cycles.use_denoising=False;s.cycles.max_bounces=4
s.render.resolution_x=1280;s.render.resolution_y=768;s.render.image_settings.file_format='JPEG';s.render.image_settings.quality=91
s.world=bpy.data.worlds.new('Dome');s.world.color=(.13,.10,.24)
s.view_settings.view_transform='AgX';s.view_settings.look='AgX - Medium High Contrast'
def vec(p):return V((p[0],-p[2],p[1]))
T=M(((1,0,0),(0,0,-1),(0,1,0)))
mats={}; meshes={}
def mat(c,m):
    k=c+m
    if k not in mats:
        ma=bpy.data.materials.new(k);ma.use_nodes=True;p=ma.node_tree.nodes.get('Principled BSDF')
        col=[(int(c[i:i+2],16)/255)**2.2 for i in (0,2,4)]+[1]
        p.inputs['Base Color'].default_value=col;p.inputs['Roughness'].default_value=.36
        if m=='M':p.inputs['Metallic'].default_value=.38
        if m=='N':
            p.inputs['Emission Color'].default_value=col;p.inputs['Emission Strength'].default_value=2
        mats[k]=ma
    return mats[k]
def place(name,p=(0,0,0),yaw=0,rows=None):
    R=M.Rotation(yaw,3,'Y')
    for shape,c,m,x,y,z,w,h,d,*rot in (lib[name] if rows is None else rows):
        key=shape+c+m
        if key not in meshes:
            if shape=='b':bpy.ops.mesh.primitive_cube_add(size=1)
            elif shape=='s':bpy.ops.mesh.primitive_uv_sphere_add(radius=.5,segments=24,ring_count=12)
            else:bpy.ops.mesh.primitive_cylinder_add(vertices=32,radius=.5,depth=1)
            o=bpy.context.object;o.data.materials.append(mat(c,m));meshes[key]=o.data
            if shape=='c':o.data.transform(M.Rotation(pi/2,4,'Y'))
            if shape=='s':
                for f in o.data.polygons:f.use_smooth=True
        else:o=bpy.data.objects.new(name,meshes[key]);s.collection.objects.link(o)
        o.name=name;o.location=vec(V(p)+R@V((x,y,z)))
        o.rotation_mode='QUATERNION';o.rotation_quaternion=(T@R@M((rot[:3],rot[3:6],rot[6:]))@T.transposed()).to_quaternion()
        o.scale=(w,d,h)
        if shape=='b':
            b=o.modifiers.new('Soft edge','BEVEL');b.width=.028;b.segments=2
def light_at(p,target,energy,size,color=(1,1,1)):
    bpy.ops.object.light_add(type='AREA', location=vec(p));o=bpy.context.object
    o.rotation_euler=(vec(target)-o.location).to_track_quat('-Z','Y').to_euler()
    o.data.energy=energy;o.data.shape='DISK';o.data.size=size;o.data.color=color
def label(string,p,size,col):
    bpy.ops.object.text_add(location=vec(p),rotation=(pi/2,0,0));o=bpy.context.object
    o.data.body=string;o.data.align_x='CENTER';o.data.align_y='CENTER';o.data.size=size;o.data.extrude=.12
    o.data.font=bpy.data.fonts.load('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf')
    o.data.materials.append(mat(col,'N'))
def render(p,t,name,lens=42,ortho=0):
    bpy.ops.object.camera_add(location=vec(p));s.camera=bpy.context.object;s.camera.rotation_euler=(vec(t)-vec(p)).to_track_quat('-Z','Y').to_euler()
    s.camera.data.lens=lens
    if ortho:s.camera.data.type='ORTHO';s.camera.data.ortho_scale=ortho
    s.render.filepath=os.path.abspath('art/'+name+'.jpg');bpy.ops.render.render(write_still=True)
for i in range(10):
    x=(i%5-2)*5.9;z=(i//5-.5)*10
    place('Seat'+str(i+1),(x,0,z),pi-.51)
    begin('Plinth');disk(x,-.34,z,5,.58,ink);disk(x,-.18,z,5.03,.11,[aqua,pink,gold][i%3],'N')
    place('Plinth')
begin('Back');box((0,-1,0),(200,.64,200),deep);place('Back')
light_at((-10,19,8),(0,0,0),6500,12);light_at((12,9,-8),(0,0,0),4500,8,(.6,.75,1))
render((0,25,36),(0,2,0),'Cadeiras',ortho=31)
for o in list(s.objects):bpy.data.objects.remove(o,do_unlink=True)
place('Base');place('Mirror',(0,23,0));place('Sign',(0,17,-42),pi)
label('MUSICAL',(0,18.7,-40.3),4.4,white);label('CHAIRS!',(0,15,-40.3),5.5,gold)
for k in range(24):
    a=pi*k/12
    place('Wall',(64*sin(a),0,64*cos(a)),a)
    if k%3==0:place('Truss',(47*sin(a),0,47*cos(a)),a)
    if k%3==1 or k==11:place('Stack',(41*sin(a),0,41*cos(a)),a)
begin('Floor')
for x in range(-8,9):
    for z in range(-8,9):
        if x*x+z*z<=72:
            box((x*4,.036,z*4),(3.87,.082,3.87),[plum,'3445B9','4C2FCB','7B3AC4','267FCA','A42C96','4E42D2'][int((x*x+z*z)**.5*2)%7])
for k in range(28):
    a=pi*k/14
    add('b',(32*sin(a),.12,32*cos(a)),(4.5,.07,.4),pink if k%2 else aqua,'N',M.Rotation(a,3,'Y'))
place('Floor')
for k in range(13):
    a=2*pi*k/13
    place('Seat1',(14*sin(a),.1,14*cos(a)),a+pi)
begin('Beams')
for x in (-31,-24,24,31):
    tube((x,33,-32),(.48*x,4,-41),.25,pink if x%2 else sky,'N')
for k in range(170):
    box((random.uniform(-38,38),random.uniform(2,26),random.uniform(-32,17)),(.24,.51,.11),random.choice([pink,gold,aqua]),'N',random.uniform(0,270),random.uniform(0,360))
place('Beams')
light_at((-18,30,20),(0,0,0),23000,28,(.65,.7,1));light_at((24,20,-17),(0,0,0),25000,21,(1,.25,.63))
light_at((-25,16,-31),(0,0,0),12000,12,(.15,.72,1));light_at((0,28,-6),(0,0,0),13000,20)
render((0,15,47),(0,8,-5),'DiscoDome',27)
