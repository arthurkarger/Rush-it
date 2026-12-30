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
colors.update(olive='525848',web='383f33',edge='cdd4d3',steel='87939c',flat='65737e',dot='daedb5')
colors.update(sage='667352',field='47513c',wood='874229',walnut='a85b35',grain='723c28',glass='153445',teal='38c5c2',carbon='353f47')
weapon=next((w for w in ('USP','Knife','AK47','AWP','Karambit') if w in sys.argv),'M4A4')
module={'USP':'PistolGeometry','Knife':'KnifeGeometry','M4A4':'Geometry','AK47':'AKGeometry','AWP':'AWPGeometry','Karambit':'KarambitGeometry'}[weapon]
materials={}
for k,h in colors.items():
    m=bpy.data.materials.new(k)
    m.use_nodes=True
    nodes=m.node_tree.nodes
    shader=nodes.get('Principled BSDF')
    metal=k in ('alloy','case','lip','silver','mag','rib','oxide','brass','edge','steel','flat')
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
    elif k=='W':
        me=bpy.data.meshes.new(name)
        me.from_pydata([(x,y,z) for x in [-.5,.5] for y,z in [(-.5,-.5),(.5,-.5),(-.5,.5)]],[],[(0,2,1),(3,4,5),(0,1,4,3),(1,2,5,4),(2,0,3,5)])
        obj=bpy.data.objects.new(name,me)
        scene.collection.objects.link(obj)
        bpy.context.view_layer.objects.active=obj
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
if weapon=='M4A4':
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

elif weapon=='USP':
    # Polymer frame with steel slide, open guard, moving magazine and suppressor
    box('Frame',0,0,-.096,.194,1.04,.131,'poly')
    box('Dust cover',0,.339,-.15,.18,.38,.075,'grip')
    rod('Spring',0,.39,-.124,.068,.3,'shadow')
    rod('Spring cap',0,.543,-.124,.049,.015,'lip')
    box('Backstrap',0,-.38,-.4,.213,.343,.693,'grip',-13)
    box('Grip panels',0,-.399,-.457,.224,.294,.479,'poly',-13)
    for i in range(12):
        box('Checkering',0,-.355-i*.009,-.251-i*.038,.23,.261,.018,'knurl',-13)
    box('Guard',0,-.016,-.361,.078,.404,.033,'poly')
    box('Guard corner',0,.182,-.325,.081,.096,.032,'poly',44)
    box('Guard front',0,.214,-.236,.082,.04,.14,'grip',-6)
    box('Trigger',0,-.082,-.211,.048,.043,.133,'shadow',-18)
    box('Trigger tip',0,-.078,-.284,.045,.038,.056,'oxide',31)
    for side in (-1,1):
        box('Under rail',side*.096,.35,-.132,.027,.343,.027,'lip')
        box('Decocker',side*.109,-.331,-.105,.045,.193,.044,'oxide',-6)
        pin(side*.123,-.419,-.097,.079,'alloy')
        pin(side*.123,-.208,-.131,.041,'lip')
        box('Indicator',side*.114,-.408,-.155,.01,.023,.021,'signal')
        box('Slide lock',side*.108,-.002,-.102,.027,.248,.031,'case')
        for i in range(4): box('Knurl',side*.132,-.107+.015*i,-.102,.017,.009,.037,'lip')
    group='Mag'
    box('Magazine',0,-.41,-.46,.157,.268,.632,'mag',-13)
    box('Floorplate',0,-.483,-.773,.234,.363,.057,'rubber',-10)
    box('Lip',0,-.489,-.803,.224,.36,.023,'case',-10)
    group='Bolt'
    box('Slide',0,-.01,.045,.205,1.083,.174,'case',edge=.018)
    box('Top plane',0,-.01,.134,.158,1.073,.036,'alloy')
    box('Channel',0,-.01,.152,.062,1.07,.006,'oxide')
    box('Rear sight',0,-.433,.17,.179,.096,.044,'shadow')
    box('Front blade',0,.46,.179,.031,.075,.069,'oxide')
    box('Lume',0,.42,.192,.018,.006,.018,'dot')
    box('Breech',.036,-.036,.126,.146,.234,.063,'oxide')
    box('Extractor',.105,-.103,.072,.012,.172,.022,'lip')
    for side in [-1,1]:
        box('Bevel',side*.089,-.01,.126,.031,1.079,.037,'lip',(0,side*42,0))
        box('Rear notch',side*.059,-.431,.2,.049,.09,.054,'oxide')
        box('Rear dot',side*.059,-.479,.205,.018,.006,.017,'dot')
        for i in range(8):
            box('Rear serration',side*.104,-.495+.03*i,.042,.011,.015,.139,'shadow',-13)
            box('Cut',side*.106,-.485+.03*i,.042,.01,.006,.139,'lip',-13)
        for i in range(4):
            box('Witness',side*.104,.308+i*.023,.062,.007,.011,.062,'lip',-13)
        for i,l in enumerate([.161,.084]):
            box('Mark',side*.104,.113,.071-.021*i,.007,l,.007,'silver')
    group='Body'
    rod('Barrel',0,.526,.054,.114,.166,'oxide')
    rod('Bore',0,.611,.054,.074,.009,'shadow')
    group='Can'
    rod('Tube',0,1.111,.054,.197,1.022,'oxide')
    for i,y in enumerate([.627,.683,.701,1.02,1.049,1.49,1.514,1.611]):
        rod('Band',0,y,.054,.209,.019 if i else .061,'alloy' if i in (0,5,7) else 'shadow')
    for i in range(18):
        a=2*pi*i/18
        box('Lock rib',.105*sin(a),.627,.054+.105*cos(a),.014,.05,.01,'lip',(0,i*20,0))
    for y in (.794,1.329):
        for j in range(6):
            a=pi*j/3
            rod('Dimple',.097*sin(a),y,.054+.097*cos(a),.027,.008,'shadow',(0,j*60,0))
    rod('End cap',0,1.63,.054,.168,.022,'case')
    rod('Bore',0,1.644,.054,.094,.008,'shadow')
elif weapon=='AK47':
    # Stamped receiver and ribbed cover
    box('Receiver',0,0,-.055,.216,1.09,.264,'case')
    box('Sill',0,0,-.181,.223,1.085,.029,'oxide')
    rod('Cover',0,-.042,.066,.227,.952,'oxide')
    box('Cover latch',0,-.523,.073,.108,.077,.085,'lip')
    for y in [-.381,-.267,-.103,.043,.223]:
        rod('Band',0,y,.067,.236,.027,'case')
    for side in [-1,1]:
        for y,z in [(-.416,-.103),(-.315,-.072),(-.219,-.11),(.247,-.05),(.361,-.04),(.441,-.118)]:
            pin(side*.112,y,z,.039,'lip',.014)
        box('Stamp',side*.11,.103,-.11,.014,.184,.051,'oxide')
        box('Seam',side*.112,-.047,.024,.014,.91,.017,'lip')
    box('Selector',.126,-.146,-.061,.022,.431,.042,'alloy',-7)
    box('Port',.112,.211,.066,.024,.385,.08,'shadow')
    group='Bolt'
    box('Carrier',.124,.245,.061,.019,.275,.069,'silver')
    group='Latch'
    pin(.181,.146,.051,.051,'alloy',.133)
    box('Handle',.252,.121,.055,.045,.119,.062,'oxide',-8)
    group='Body'
    box('Stock root',0,-.613,-.046,.217,.149,.21,'oxide')
    box('Comb',0,-1.113,-.063,.207,.967,.245,'walnut',6)
    box('Stock toe',0,-1.281,-.229,.202,.687,.17,'wood',17)
    box('Butt plate',0,-1.612,-.216,.225,.059,.461,'oxide',-5)
    box('Grip',0,-.366,-.427,.166,.208,.543,'walnut',-18)
    box('Guard',0,-.036,-.355,.061,.396,.025,'case')
    box('Post',0,.145,-.262,.062,.024,.19,'case',10)
    box('Trigger',0,-.098,-.263,.04,.034,.116,'oxide',-20)
    for i in range(7):
        box('Grip line',0,-.342-i*.014,-.355-i*.045,.17,.206,.012,'wood',-18)
    group='Mag'
    y,z=.303,-.187
    for i in range(8):
        a=rad(4+i*5)
        y+=.053*sin(a)
        z-=.053*cos(a)
        box('Curved mag',0,y,z,.168,.347,.132,'oxide',math.degrees(a))
        for j in [-1.45,-.5,.5,1.45]:
            box('Stamped rib',0,y+j*.079*cos(a),z+j*.079*sin(a),.193,.027,.116,'case',math.degrees(a))
        y+=.053*sin(a)
        z-=.053*cos(a)
    box('Plate',0,y,z,.208,.37,.041,'alloy',39)
    group='Body'
    rod('Barrel',0,1.29,.014,.087,1.6,'oxide')
    rod('Gas tube',0,.977,.154,.087,.998,'case')
    rod('Rear handguard',0,.884,.138,.166,.647,'wood')
    box('Lower handguard',0,.903,-.034,.23,.682,.166,'walnut')
    for side in [-1,1]:
        for y in [.706,.85,.994,1.138]:
            box('Vent',side*.1,y,.054,.042,.08,.051,'shadow')
        for y,z,l in [(.844,-.017,.437),(.905,-.047,.581),(.952,-.073,.327),(-1.151,-.049,.671),(-1.221,-.108,.557),(-1.105,-.088,.369),(-1.256,-.177,.531)]:
            box('Grain',side*(.116 if y>0 else .104),y,z,.006,l,.005,'grain',1 if y>0 else 6)
    for y,d,l in [(.549,.236,.07),(1.247,.221,.06),(1.51,.134,.106),(1.881,.132,.117),(2.068,.126,.192)]:
        rod('Barrel collar',0,y,.018,d,l,'case')
    rod('Gas return',0,1.47,.089,.096,.203,'oxide',-132)
    rod('Cleaning rod',0,1.57,-.071,.026,.601,'lip')
    rod('Bore',0,2.166,.018,.08,.008,'shadow')
    for i in range(3): box('Muzzle vent',0,2.022+i*.043,.028,.131,.023,.033,'shadow')
    box('Sight block',0,.441,.131,.159,.247,.166,'case')
    box('Leaf',0,.334,.226,.124,.413,.026,'alloy',-3)
    for s in [-1,1]:
        box('Rear notch',s*.051,.139,.259,.046,.041,.049,'oxide')
        for i in range(6): box('Mark',s*.041,.189+.041*i,.248-.002*i,.026,.009,.004,'mark')
    box('Front post',0,1.886,.154,.074,.081,.22,'oxide')
    box('Blade',0,1.886,.281,.015,.035,.067,'lip')
    for i in range(-5,6):
        a=i*pi/7
        box('Hood',.078*sin(a),1.884,.311-.078*cos(a),.04,.054,.016,'case',(0,-i*180/7,0))
elif weapon=='AWP':
    box('Chassis',0,.419,-.124,.236,2.023,.222,'sage')
    box('Forend',0,1.001,-.014,.245,.953,.078,'field')
    box('Heel',0,-1.225,-.201,.234,.927,.376,'sage')
    box('Spine',0,-.817,-.082,.224,.648,.155,'field')
    box('Comb',0,-1.224,.045,.24,.678,.152,'field')
    box('Thumb bridge',0,-.653,-.341,.219,.569,.112,'sage',5)
    box('Grip',0,-.405,-.31,.207,.166,.362,'sage',-12)
    box('Guard',0,-.167,-.359,.086,.289,.031,'oxide')
    box('Post',0,-.03,-.288,.081,.042,.151,'oxide')
    box('Trigger',0,-.208,-.275,.041,.039,.102,'case',-16)
    for i in range(4): box('Spacer',0,-1.692-i*.036,-.201,.248,.029,.415,'poly' if i%2==0 else 'rib')
    for s in [-1,1]:
        for y in [-1.546,-1.032,-.456,.072,.408,.73,1.062,1.321]:
            pin(s*.12,y,-.124,.054,'oxide',.017)
            pin(s*.131,y,-.124,.023,'lip',.008)
        box('Seam',s*.119,.833,-.071,.007,1.096,.013,'web')
        for i in range(6): box('Grip recess',s*.12,.756+i*.079,-.176,.011,.025,.051,'field',-22)
    group='Mag'
    box('Box magazine',0,.229,-.372,.189,.398,.357,'oxide')
    for i in range(3): box('Mag channel',0,.114+i*.119,-.382,.202,.026,.271,'case')
    box('Floorplate',0,.229,-.554,.221,.414,.032,'rubber')
    group='Body'
    rod('Barrel',0,1.614,.047,.108,2.431,'oxide')
    for y,d,l in [(1.514,.159,.139),(2.514,.152,.058),(2.69,.168,.284)]:
        rod('Band',0,y,.047,d,l,'case')
    for i in range(3): box('Brake vent',0,2.598+i*.077,.045,.173,.043,.072,'shadow',-9)
    rod('Bore',0,2.834,.047,.103,.013,'shadow')
    rod('Action',0,-.049,.046,.188,1.126,'case')
    box('Eject',.096,.077,.061,.022,.389,.094,'shadow')
    group='Bolt'
    rod('Bolt',.065,-.052,.062,.105,.686,'silver')
    rod('Handle',.184,-.383,-.027,.052,.29,'case',(0,128,0))
    rod('Knob',.297,-.384,-.117,.118,.137,'poly',(0,128,0))
    group='Body'
    box('Rail',0,.028,.171,.122,1.081,.067,'oxide')
    for i in range(17): box('Tooth',0,-.462+i*.061,.207,.147,.036,.026,'case')
    for y in [-.336,.38]:
        box('Scope foot',0,y,.254,.157,.173,.098,'alloy')
        rod('Scope clamp',0,y,.387,.238,.142,'grip')
        for s in [-1,1]:
            box('Ring lug',s*.117,y,.389,.063,.159,.049,'lip')
            for j in [-1,1]: pin(s*.15,y+j*.044,.388,.031,'oxide',.01)
    rod('Scope',0,.027,.387,.178,1.654,'oxide')
    for y,d,l,m in [(-.695,.264,.368,'poly'),(-.879,.284,.066,'case'),(-.918,.242,.021,'shadow'),(-.933,.212,.012,'glass'),(-.61,.287,.067,'case'),(-.5,.225,.078,'alloy'),(.633,.242,.09,'case'),(.732,.294,.134,'oxide'),(.893,.353,.253,'poly'),(1.022,.375,.042,'case'),(1.049,.326,.025,'glass')]:
        rod('Optic',0,y,.387,d,l,m)
    for i in range(24):
        a=i*pi/12
        box('Knurl',.145*sin(a),-.61,.387+.145*cos(a),.015,.071,.014,'lip',(0,i*15,0))
    box('Turret block',0,.055,.387,.207,.248,.186,'case')
    for a in [0,90,-90]:
        for r,d,l,m in [(.121,.137,.069,'oxide'),(.172,.18,.061,'grip'),(.207,.157,.016,'alloy')]:
            rod('Dial',sin(rad(a))*r,.053,.387+cos(rad(a))*r,d,l,m,(0,a,0))
    for i in range(14):
        a=i*pi/7
        box('Scale',.09*sin(a),.053+.09*cos(a),.56,.008,.007,.024,'mark')
    for s in [-1,1]:
        rod('Folded leg',s*.134,1.705,-.151,.055,.768,'case')
        rod('Rubber boot',s*.134,2.075,-.151,.092,.14,'poly')
        pin(s*.132,1.34,-.151,.127,'oxide',.105)
elif weapon=='Karambit':
    # The center of this ring is also the animation pivot.
    for i in range(24):
        a=i*pi/12
        for radius,width,mat,thick in [(.151,.047,'alloy',.098),(.128,.01,'edge',.089),(.175,.009,'lip',.084)]:
            box('Ring',0,-.449+radius*cos(a),radius*sin(a),thick,.269*radius,width,mat,i*15+90)
    box('Tang',0,-.024,-.009,.103,.614,.169,'case',-3)
    for j in range(6):
        t=j/5
        y=-.252+t*.481
        z=-.049*sin(t*pi)
        box('Scales',0,y,z,.148,.108,.189,'poly',-14*cos(t*pi))
        for s in [-1,1]:
            box('Fluting',s*.077,y,z,.012,.062,.13,'carbon',-25)
            box('Inlay',s*.084,y,z+.043,.006,.019,.04,'teal',-25)
    for y in [-.217,.163]:
        pin(0,y,-.021,.056,'lip',.189)
        pin(0,y,-.021,.029,'shadow',.199)
    box('Guard',0,.279,.026,.149,.101,.281,'oxide',17)
    # Radial sections of a hawkbill blade, tapering to the inside of the hook.
    for i in range(31):
        t=(i+.5)/31
        a=1.76*t
        radius=.5
        half=.138*(1-t**1.56)
        for fraction,band,mat,w in [(0,1,'flat',.043),(-.24,.63,'case',.049),(.68,.32,'edge',.048),(-.83,.15,'teal',.046)]:
            r=radius+half*fraction
            box('Hawkbill',0,.297+r*sin(a),-.46+r*cos(a),w*(1-.56*t),r*.061,max(.002,half*band*2),mat,-math.degrees(a),edge=.0004)
    for i in range(5):
        box('Jimping',0,.319+.033*i,.182-.008*i,.055,.021,.037,'oxide',-14)
else:
    # Original dual-finish spear point and olive checkered grip
    rod('Tang',0,-.36,0,.146,.806,'web')
    for i in range(11):
        y=-.695+i*.061
        d=.17+.025*sin(pi*i/10)
        rod('Grip ring',0,y,0,d,.055,'olive')
        rod('Separator',0,y-.027,0,d+.004,.008,'web')
    for side in (-1,1):
        box('Grip plate',side*.089,-.378,0,.021,.446,.107,'web')
        for i in range(10): box('Traction',side*.101,-.555+i*.039,0,.009,.019,.091,'olive',-24)
        for y in [-.642,-.116]:
            pin(side*.084,y,0,.061,'flat')
            pin(side*.097,y,0,.024,'shadow',.012)
    rod('Pommel',0,-.761,0,.219,.081,'oxide')
    rod('Cap',0,-.805,0,.186,.019,'flat')
    rod('Bolster',0,-.045,0,.215,.066,'case')
    box('Guard',0,0,0,.152,.061,.373,'alloy')
    for sgn in (-1,1):
        box('Quillon',0,.021,sgn*.186,.131,.048,.082,'flat',-sgn*26)
    box('Heel',0,.093,0,.069,.14,.208,'steel')
    box('Blade flat',0,.466,.051,.056,.631,.108,'flat')
    box('Primary grind',0,.466,-.039,.052,.631,.078,'steel')
    box('Honed edge',0,.466,-.09,.027,.631,.029,'edge')
    for sgn in (-1,1):
        box('Ridge',sgn*.03,.471,.004,.007,.629,.009,'silver')
        box('Fuller',sgn*.03,.45,.055,.007,.489,.026,'case')
        box('Stamp',sgn*.036,.099,.022,.006,.039,.046,'oxide',30)
    for i in range(12):
        box('Jimping',0,.182+i*.022,.112,.047,.012,.024,'alloy',-21)
    for z,mat,rot,w in [(.052,'flat',0,.056),(-.052,'edge',180,.038)]:
        shape('Point','W',(0,1.009,z),(w,.456,.104),mat,(0,rot,0),.001)
    shape('Grind','W',(0,1.009,-.039),(.05,.456,.078),'steel',(0,180,0),.001)
bpy.context.view_layer.update()
axes=Matrix.Rotation(-pi/2,3,'X')
def fmt(x): return str(round(x,5)) if abs(x)>.00001 else '0'
with (root/'src/client'/(module+'.luau')).open('w') as f:
    f.write('-- Generated by art/rifle.py in Blender. Group, shape, finish, RGB, size and CFrame.\nreturn {\n')
    for g,o,k,m in parts:
        p=axes @ o.location
        r=axes @ o.matrix_world.to_3x3()
        size=Vector([max(v.co[j] for v in o.data.vertices)-min(v.co[j] for v in o.data.vertices) for j in range(3)])
        if k=='W':
            r=r @ Matrix.Rotation(pi/2,3,'X')
            size=Vector((size.x,size.z,size.y))
        if k=='C':
            r=r @ Matrix.Rotation(-pi/2,3,'Y')
            size=Vector((size.z,size.y,size.x))
        finish='Metal' if m in ('alloy','lip','mag','silver','rib','case','oxide','brass','edge','steel','flat') else ('Fabric' if m in ('cloth','seam','stitch') else ('Leather' if m=='hide' else 'SmoothPlastic'))
        if m in ('wood','grain','walnut'): finish='Wood'
        values=[*size,*p,*r[0],*r[1],*r[2]]
        f.write('{"%s","%s","%s",0x%s,%s},\n'%(g,k,finish,colors[m],','.join(map(fmt,values))))
    f.write('}\n')
print('Exported',len(parts),'pieces')
if 'preview' in sys.argv:
    bpy.ops.wm.save_as_mainfile(compress=True, filepath=str(root/'art'/(weapon+'.blend')))
    scene.render.engine='CYCLES'
    scene.cycles.samples=12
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
    poses=[('ready',(.7,1.62,-.65),(.10,0,.156)),('inspect',(.095,2.25,-.255),(.17,-.19,1.16))]
    if weapon=='USP': poses=[('ready',(.56,1.57,-.54),(.085,0,.145)),('inspect',(.39,1.77,-.12),(.115,-.18,1.27))]
    if weapon=='Knife': poses=[('ready',(.79,1.49,-.54),(.35,-.28,.96)),('inspect',(.15,1.49,-.25),(.32,-.22,1.39))]
    if weapon=='AK47': poses=[('ready',(.71,1.67,-.61),(.11,0,.155)),('inspect',(.12,2.32,-.22),(.14,-.16,1.22))]
    if weapon=='AWP': poses=[('ready',(.85,1.98,-.78),(.09,0,.132)),('inspect',(.37,2.65,-.12),(.13,-.17,1.28))]
    if weapon=='Karambit': poses=[('ready',(.65,1.36,-.414),(.48,-.22,1.16)),('inspect',(.075,1.18,-.08),(.23,-.05,1.35))]
    for name,t,angles in poses:
        rot=Euler(angles,'XYZ').to_matrix().transposed()
        cam.location=rot @ -Vector(t)
        cam.rotation_euler=(rot @ Matrix.Rotation(pi/2,3,'X')).to_euler()
        scene.render.filepath=str(pathlib.Path.cwd()/(weapon+name+'.png'))
        bpy.ops.render.render(write_still=True)
