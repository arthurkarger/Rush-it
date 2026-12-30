"""blender -b -t 4 -P fps/art/rifle.py [-- preview]
Original procedural viewmodel. Export the Blender object transforms to Luau.
X=right, Y=forward, Z=up. Distances are artistic viewmodel units.
"""
import bpy, math, sys, random, pathlib
from mathutils import Matrix, Vector, Euler
from math import radians as rad, sin, cos, pi
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
root=pathlib.Path(__file__).resolve().parents[1]
random.seed(819)
colors={
 'alloy':'48515b','case':'363e48','lip':'606975','shadow':'141920','oxide':'262e36',
 'poly':'272a2d','grip':'343539','knurl':'454547','rubber':'1b1c20','silver':'929a9b',
 'mag':'686d6e','rib':'454a50','mark':'c4b89c','signal':'d47643','brass':'c09051',
 'cloth':'373c49','seam':'545865','hide':'433d38','pad':'28292d','stitch':'87755e'}
materials={}
for k,h in colors.items():
    m=bpy.data.materials.new(k)
    m.use_nodes=True
    nodes=m.node_tree.nodes
    shader=nodes.get('Principled BSDF')
    metal=k in ('alloy','case','lip','silver','mag','rib','oxide','brass')
    m.diffuse_color=tuple((int(h[i:i+2],16)/255)**2.2 for i in (0,2,4))+(1,)
    shader.inputs['Base Color'].default_value=m.diffuse_color
    shader.inputs['Metallic'].default_value=.59 if metal else .04
    shader.inputs['Roughness'].default_value=.39 if metal else .65
    noise=nodes.new('ShaderNodeTexNoise')
    noise.inputs['Scale'].default_value=108 if metal else 46
    noise.inputs['Detail'].default_value=3.2
    bump=nodes.new('ShaderNodeBump')
    bump.inputs['Strength'].default_value=.23 if metal else .42
    bump.inputs['Distance'].default_value=.003
    m.node_tree.links.new(noise.outputs['Fac'],bump.inputs['Height'])
    m.node_tree.links.new(bump.outputs['Normal'],shader.inputs['Normal'])
    materials[k]=m
parts=[]
group='Body'
def shape(name,k,xyz,dims,mat,rot=(0,0,0),edge=.009):
    if k=='C': bpy.ops.mesh.primitive_cylinder_add(vertices=24,radius=.5,depth=1)
    elif k=='S': bpy.ops.mesh.primitive_uv_sphere_add(segments=16,ring_count=10,radius=.5)
    else: bpy.ops.mesh.primitive_cube_add(size=1)
    obj=bpy.context.object
    obj.name=name
    obj.location=xyz
    obj.rotation_euler=tuple(map(rad,rot))
    obj.data.transform(Matrix.Diagonal(Vector((*dims,1))))
    obj.data.materials.append(materials[mat])
    if k!='S' and edge:
        b=obj.modifiers.new('Edge wear','BEVEL')
        b.width=min(edge,min(dims)*.21)
        b.segments=2
        obj.modifiers.new('Face normals','WEIGHTED_NORMAL')
    parts.append((group,obj,k,mat))
    return obj
def box(n,x,y,z,w,l,h,m,r=0,**kw):
    return shape(n,'B',(x,y,z),(w,l,h),m,(r,0,0) if isinstance(r,(float,int)) else r,**kw)
def rod(n,x,y,z,d,l,m,r=-90):
    return shape(n,'C',(x,y,z),(d,d,l),m,(r,0,0) if isinstance(r,(float,int)) else r)
def pin(x,y,z,d,m='lip',h=.024):
    return rod('Pin',x,y,z,d,h,m,(0,90,0))
def pad(n,x,y,z,w,l,h,m,r=(0,0,0)):
    return shape(n,'S',(x,y,z),(w,l,h),m,r)
# Receivers, machined edges and magazine well
rod('Upper',0,-.006,.02,.236,1.03,'case')
box('Shoulder',0,-.012,-.04,.228,.973,.14,'case')
box('Lower',0,-.017,-.153,.216,.936,.136,'alloy')
box('Seam',0,-.012,-.106,.24,.973,.014,'shadow')
box('Forging',0,.288,-.225,.255,.398,.197,'case')
box('Well lip',0,.288,-.327,.273,.423,.043,'alloy',-5)
for s in [-1,1]:
    box('Fence',s*.117,-.07,-.119,.024,.71,.022,'lip')
    box('Bolt stop',s*.13,.06,-.097,.037,.054,.17,'oxide',-12)
    box('Catch',s*.144,.073,-.056,.032,.086,.071,'alloy')
    for i in range(4): box('Catch rib',s*.162,.073,-.08+i*.016,.008,.07,.006,'lip')
    for y,z,d in [(-.393,-.145,.06),(-.204,-.18,.031),(-.08,-.154,.033),(.41,-.14,.044)]:
        pin(s*.121,y,z,d,'oxide'); pin(s*.134,y,z,d*.61,'lip',.008)
    pin(s*.122,-.3,-.14,.075,'shadow')
    box('Selector',s*.149,-.351,-.165,.043,.156,.049,'poly',22)
    box('Tick',s*.172,-.31,-.148,.009,.035,.009,'mark',22)
    box('Index',s*.115,-.299,-.084,.011,.01,.022,'signal')
    for i,w in enumerate([.141,.097,.161]):
        box('Engraving',s*.129,.27,-.186-i*.023,.005,w,.006,'lip')
    for i in range(3): box('Witness',s*.13,.357+i*.017,-.278,.008,.009,.043,'mark',-19)
# Ejection port, moving bolt and charging handle
box('Port',.115,.196,.011,.027,.445,.099,'shadow')
group='Bolt'
rod('Bolt',.094,.19,.018,.088,.36,'silver')
for i in range(4): box('Flute',.14,.24+i*.023,.025,.007,.009,.057,'rib',-15)
group='Body'
box('Cover',.141,.184,-.088,.025,.455,.097,'oxide')
rod('Hinge',.151,.181,-.046,.022,.493,'lip')
rod('Assist',.144,-.329,.032,.078,.198,'case',(-90,0,28))
group='Latch'
box('Charging slide',0,-.448,.117,.151,.276,.058,'oxide')
box('Charging handle',0,-.567,.101,.356,.072,.076,'poly')
for s in [-1,1]:
    box('Wing',s*.162,-.534,.105,.058,.104,.073,'knurl',(0,0,s*20))
group='Body'
# Top rail and rear aperture
box('Top rail',0,-.003,.146,.128,1.025,.052,'shadow')
for i in range(16):
    box('Rail',0,-.463+i*.062,.18,.161,.039,.044,'alloy')
box('Rear base',0,-.345,.211,.19,.255,.073,'oxide')
box('Sight',0,-.345,.266,.146,.127,.08,'case')
for s in [-1,1]:
    pin(s*.093,-.351,.276,.149,'grip',.063)
    pin(s*.128,-.351,.276,.087,'alloy',.015)
    pin(s*.138,-.351,.276,.044,'shadow',.01)
    for j in range(12):
        a=j*pi/6
        box('Dial',s*.099,-.351+.073*cos(a),.276+.073*sin(a),.052,.018,.014,'lip',j*30)
for j in range(12):
    a=pi*j/6
    box('Peep',.052*sin(a),-.349,.357+.052*cos(a),.031,.052,.031,'oxide',(0,j*30,0))
# Buffer, stock, pistol grip and trigger guard
rod('Buffer',0,-.875,.015,.16,.724,'oxide')
for i in range(4): rod('Ring',0,-.52-i*.026,.015,.201,.02,'lip' if i==0 else 'poly')
rod('Stock',0,-1.222,.013,.236,.72,'poly')
box('Cheek',0,-1.227,-.064,.22,.681,.164,'poly')
box('Brace',0,-1.325,-.224,.164,.581,.118,'grip',26)
box('Butt',0,-1.566,-.134,.241,.114,.537,'poly',-6)
box('Butt pad',0,-1.631,-.134,.25,.053,.544,'rubber',-6)
box('Stock release',0,-1.131,-.214,.193,.253,.044,'shadow',24)
box('Grip',0,-.359,-.468,.186,.241,.577,'grip',-18)
box('Cap',0,-.449,-.733,.201,.254,.055,'rubber',-18)
for i in range(9):
    box('Grip cuts',0,-.312-i*.016,-.336-i*.045,.194,.222,.014,'poly',-18)
box('Guard',0,-.06,-.379,.087,.356,.029,'oxide')
box('Guard front',0,.088,-.314,.088,.032,.141,'oxide',10)
box('Trigger',0,-.114,-.273,.044,.038,.124,'shadow',-24)
box('Trigger tip',0,-.111,-.335,.044,.042,.059,'shadow',27)
group='Mag'
for i,(y,z,r,l) in enumerate([(.296,-.424,4,.235),(.319,-.623,10,.216),(.37,-.828,17,.241)]):
    box('Magazine',0,y,z,.197,.328,l,'mag',r)
    for s in [-1,1]:
        for j in [-1,0,1]:
            box('Pressed channel',s*.10,y+j*.091*cos(rad(r)),z+j*.091*sin(rad(r)),.012,.045,l,'rib',r)
            box('Edge',s*.107,y+(j*.091-.019)*cos(rad(r)),z+(j*.091-.019)*sin(rad(r)),.006,.006,l,'silver',r)
box('Floorplate',0,.406,-.948,.217,.357,.048,'shadow',17)
box('Heel',0,.413,-.973,.215,.349,.023,'lip',17)
group='Body'
# Handguard, ribbed rail covers, front sight, barrel and vents
rod('Barrel',0,1.302,.021,.103,1.66,'oxide')
for y,d,l,m in [(.508,.283,.079,'grip'),(.554,.294,.025,'lip'),(.584,.286,.028,'oxide'),
                (1.41,.262,.065,'case'),(1.486,.152,.1,'alloy'),(1.84,.125,.047,'lip'),
                (1.882,.154,.052,'shadow'),(2,.142,.204,'case'),(2.104,.158,.026,'lip'),(2.12,.099,.013,'shadow')]:
    rod('Collar',0,y,.021,d,l,m)
rod('Fore-end',0,.995,.021,.266,.814,'poly')
for s in [-1,1]:
    box('Heat shield',s*.121,.997,.021,.052,.769,.158,'grip')
    box('Rail bed',0,.999,.021+s*.134,.143,.787,.046,'oxide')
    for i in range(13):
        y=.624+i*.062
        box('Cover rib',s*.143,y,.021,.032,.037,.181,'knurl')
        box('Tooth',0,y,.021+s*.16,.177,.039,.041,'case')
        box('Vent',s*.089,y,.021+s*.1,.04,.043,.026,'shadow',(0,s*43,0))
    box('Post',s*.045,1.483,.188,.034,.062,.348,'oxide')
    box('Brace',s*.045,1.588,.186,.035,.049,.376,'case',33)
    pin(s*.067,1.49,.023,.061)
    box('Ear',s*.047,1.485,.382,.031,.067,.092,'case',(0,s*14,0))
box('Bridge',0,1.499,.33,.118,.087,.038,'oxide')
rod('Front pin',0,1.49,.375,.019,.069,'lip',0)
box('Lume',0,1.479,.397,.015,.007,.018,'mark')
for j in range(7):
    a=2*pi*j/7
    box('Brake',.069*sin(a),2.023,.021+.069*cos(a),.031,.118,.011,'shadow',(0,math.degrees(a),0))
# Fingered gloves with articulated support hand
for left in [True,False]:
    group='Support' if left else 'Body'
    x,y,z=(-.062,1.015,-.158) if left else (.089,-.347,-.437)
    pad('Palm',x,y,z,.336,.424,.22,'hide',(-4,18,0))
    if left:
        pad('Glove back',-.18,.964,-.131,.145,.37,.253,'pad',(8,-19,3))
        pad('Thumb',-.191,.95,.002,.12,.311,.127,'hide',(13,0,-5))
        for i in range(7):
            box('Thread',-.247,.874+i*.021,-.092,.009,.012,.008,'stitch',10)
        pad('Thumb guard',-.208,.971,.04,.101,.211,.087,'pad',(13,0,-5))
        for j in range(4):
            yy=1.167-j*.093
            pad('Finger',.093,yy,-.146,.208,.102,.11,'hide',(0,-19,0))
            pad('Finger curl',.164,yy,-.067,.09,.099,.162,'pad')
            pad('Knuckle',-.202,yy-.059,-.149,.116,.086,.099,'grip')
        rod('Cuff',-.257,.779,-.273,.36,.227,'cloth',(-65,0,-37))
        rod('Strap',-.225,.82,-.249,.376,.064,'pad',(-65,0,-37))
        rod('Sleeve',-.604,.372,-.552,.405,1.133,'cloth',(-63,0,-40))
        for i in range(3):
            rod('Fold',-.344-i*.049,.684-i*.057,-.333-i*.039,.431,.074,'seam' if i==0 else 'cloth',(-62+i*4,0,-39))
    else:
        for j in range(3):
            pad('Finger',-.008,-.191-j*.033,-.416-j*.091,.265,.147,.106,'hide')
            pad('Join',.109,-.274-j*.033,-.421-j*.091,.112,.197,.109,'pad')
        pad('Trigger finger',.06,-.156,-.305,.159,.173,.091,'hide')
        pad('Thumb',-.097,-.415,-.308,.112,.253,.142,'pad',(14,0,0))
        rod('Right sleeve',.41,-1.24,-.929,.41,1.75,'cloth',(-61,0,21))
        for i in range(4):
            rod('Right pleat',.182+i*.044,-.638-i*.097,-.592-i*.058,.446,.119,'cloth' if i!=1 else 'seam',(-57-i*3,0,22))
        box('Glove strap',.134,-.403,-.423,.10,.22,.147,'pad',-19)
        for i in range(5): box('Seam',.185,-.446+i*.024,-.39,.009,.013,.008,'stitch')
        rod('Right cuff',.125,-.535,-.525,.398,.103,'pad',(-68,0,18))
bpy.context.view_layer.update()
axes=Matrix.Rotation(-pi/2,3,'X')
def fmt(x): return str(round(x,5)) if abs(x)>.00001 else '0'
with (root/'src/client/Geometry.luau').open('w') as f:
    f.write('-- Generated by art/rifle.py in Blender. Group, shape, finish, RGB, size and CFrame.\nreturn {\n')
    for g,o,k,m in parts:
        p=axes @ o.location
        r=axes @ o.matrix_world.to_3x3()
        size=Vector([max(v.co[j] for v in o.data.vertices)-min(v.co[j] for v in o.data.vertices) for j in range(3)])
        if k=='C':
            r=r @ Matrix.Rotation(-pi/2,3,'Y')
            size=Vector((size.z,size.y,size.x))
        finish='Metal' if m in ('alloy','lip','mag','silver','rib','case','oxide','brass') else ('Fabric' if m in ('cloth','seam','stitch') else ('Leather' if m=='hide' else 'SmoothPlastic'))
        values=[*size,*p,*r[0],*r[1],*r[2]]
        f.write('{"%s","%s","%s",0x%s,%s},\n'%(g,k,finish,colors[m],','.join(map(fmt,values))))
    f.write('}\n')
print('Exported',len(parts),'pieces')
if 'preview' in sys.argv:
    bpy.ops.wm.save_as_mainfile(compress=True, filepath=str(pathlib.Path.cwd()/'M4A4.blend'))
    scene.render.engine='CYCLES'
    scene.cycles.samples=30
    scene.cycles.use_denoising=False
    scene.world=bpy.data.worlds.new('Studio')
    scene.world.color=(.36,.43,.52)
    for loc,energy,size in [((-2,1,4),390,3),((1,3,1),140,2),((-1,-3,2),140,2)]:
        bpy.ops.object.light_add(type='AREA',location=loc)
        light=bpy.context.object
        light.rotation_euler=(-Vector(loc)).to_track_quat('-Z','Y').to_euler()
        light.data.energy=energy
        light.data.shape='DISK'
        light.data.size=size
    bpy.ops.object.camera_add()
    cam=bpy.context.object
    scene.camera=cam
    scene.render.resolution_x=960
    scene.render.resolution_y=540
    cam.data.sensor_fit='VERTICAL'
    cam.data.angle_y=rad(67)
    for name,t,angles in [('ready',(.7,1.62,-.65),(.10,0,.156)),('inspect',(.095,2.25,-.255),(.17,-.19,1.16))]:
        rot=Euler(angles,'XYZ').to_matrix().transposed()
        cam.location=rot @ -Vector(t)
        cam.rotation_euler=(rot @ Matrix.Rotation(pi/2,3,'X')).to_euler()
        scene.render.filepath=str(pathlib.Path.cwd()/(name+'.png'))
        bpy.ops.render.render(write_still=True)
