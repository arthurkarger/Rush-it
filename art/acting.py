"""blender -b -t 2 -P art/acting.py (from the repo root).

Secondary R6 motion for the player, in the space of the moving character.
The leg pivots follow the pelvis. Chest and neck can settle separately.
The projection, player and contact effect all share frame 10 as the accent.
"""
import bpy
from pathlib import Path
from math import radians, degrees

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.fps = 60

def joint(name, parent=None):
    o = bpy.data.objects.new(name, None)
    scene.collection.objects.link(o)
    o.parent = parent
    o.rotation_mode = 'XYZ'
    return o

hip = joint("Weight")
body = joint("Torso", hip)
neck = joint("Neck", body)
arms = [joint(s+" shoulder", body) for s in ("R","L")]
legs = [joint(s+" hip", hip) for s in ("R","L")]
controls = [hip, body, neck, *arms, *legs]
idle = (0,)*14
takes = {}

# Weight x, y in centimeters / torso pitch, yaw, bank / neck lead /
# right pitch, spread / left pitch, spread / split stance / hand reach in cm.
def mirror(p):
    x,y,a,b,c,h,r,u,l,v,m,n,i,j=p
    return -x,y,a,-b,-c,-h,l,v,r,u,n,m,j,i

def blend(p, q, w):
    return tuple(x+(y-x)*w for x,y in zip(p,q))

def take(name, load, hit, settle, *, gather=5, pass_at=13):
    # Weight travels first. The shoulders trail on the way out; the eyes
    # follow the target until the supporting leg has absorbed the impulse.
    before = list(blend(idle,load,.56))
    before[6:10] = [a*.38 for a in before[6:10]]
    through = list(blend(load,hit,.5))
    through[0:5]=blend(load[:5],hit[:5],.68)
    through[5]=hit[5]*.82
    through[6:10]=blend(load[6:10],hit[6:10],.28)
    late = list(blend(settle,idle,.65))
    late[5]=settle[5]*.72
    takes[name]=[(0,idle),(2,before),(gather,load),(8,through),(10,hit),
                 (pass_at,settle),(17,late),(20,idle)]

guard=(3,-5,-5,-9,3,3,43,8,53,6,5,-6,0,0)
coil=(-10,-12,-9,-29,-6,6,-18,21,58,6,-12,10,-5,8)
jab=(8,2,-10,20,4,-3,70,-6,16,10,10,-8,14,0)
cross=(13,-3,-13,31,8,-6,86,-12,13,14,15,-13,23,0)
hook=(9,-7,-16,36,-9,-7,79,-21,32,8,16,-13,21,3)
step=(7,-6,-12,17,6,-5,26,17,48,4,12,-8,2,4)
high=(-5,6,8,-18,4,6,139,24,32,21,-5,18,-8,2)
low=(10,-14,-25,24,7,-4,58,-6,-12,21,22,-19,22,-5)
open_arms=(0,4,10,0,0,0,76,51,76,51,11,-14,8,8)
brace=(1,-8,-12,2,2,4,72,-10,62,-7,8,-8,7,8)
sweep=(-13,-9,-12,-27,12,8,32,49,72,5,-16,18,2,6)
point=(8,4,-6,22,4,-4,99,-11,-17,21,10,-14,18,0)
tuck=(-5,-10,-14,-15,-8,3,68,-17,89,-18,-14,18,4,5)
lift=(4,9,14,29,-7,-6,131,-7,12,26,31,-19,19,-7)
cast=(0,-5,-11,1,1,0,93,-11,93,-11,14,-11,14,14)
vault=(-8,6,6,-28,12,6,-26,38,61,8,47,-25,0,0)
bow=(4,-16,-28,7,3,-4,38,12,55,16,21,-17,7,4)
wide=(0,6,12,0,0,0,142,31,142,31,7,-9,0,0)
take('Jab1',blend(guard,coil,.57),jab,step,gather=4)
take('Jab2',mirror(coil),mirror(cross),mirror(step))
take('Jab3',sweep,hook,(10,-5,-9,28,-6,-4,61,4,12,23,12,-6,8,0))
take('Jab4',mirror(tuck),mirror(lift),mirror(low),gather=6)
take('Upper',(-11,-18,-24,-32,7,8,-21,18,65,-8,-21,19,-7,3),lift,
     (8,8,8,37,-12,-8,149,7,3,18,36,-23,15,0))
take('Slam',mirror(high),mirror(low),mirror(bow),gather=6)
# Each command has its own weight transfer paired with the projection.
take('Ora',coil,brace,step)
take('Crusher',high,low,bow,gather=6)
take('Finger',sweep,point,(8,2,0,25,-3,-4,106,-13,25,13,9,-13,11,0))
take('StarStop',tuck,mirror(high),mirror(open_arms),pass_at=14)
take('Beatdown',coil,cross,brace)
take('Muda',mirror(tuck),vault,mirror(step))
take('Knives',(-8,-6,3,-24,-8,7,27,59,66,47,-12,16,-6,-5),
     (5,1,-12,13,7,-6,98,-17,81,-9,14,-13,20,14),mirror(guard))
take('Skip',mirror(coil),mirror(vault),bow)
take('WorldStop',bow,wide,open_arms,pass_at=15)
take('Roller',tuck,wide,bow)
take('Snare',mirror(guard),(-8,-13,-22,-27,-5,7,3,31,52,-11,-8,16,0,22),mirror(step))
take('Splash',open_arms,cast,brace)
take('Bind',sweep,mirror(point),coil)
take('Grapple',coil,point,vault)
take('Web',bow,open_arms,wide,pass_at=14)
take('Fleche',tuck,jab,lift)
take('Pierce',(-16,-11,4,-33,-7,4,35,11,-11,39,-19,18,1,0),
     (15,-9,-19,35,8,-6,102,-9,-42,34,25,-28,25,-8),step)
take('Armor',brace,open_arms,sweep)
take('Slash',high,hook,mirror(sweep))
take('Blade',step,point,low)
take('Blindside',sweep,mirror(hook),mirror(coil))
take('Impale',coil,(13,-8,-17,42,6,-7,104,-9,-23,32,21,-21,25,-8),low)
take('Erase',tuck,sweep,mirror(open_arms))
take('Chop',high,hook,mirror(jab))
take('Epitaph',guard,(-8,-5,-8,-18,5,7,88,-31,73,-18,-8,10,8,7),tuck)
take('Clutch',mirror(coil),mirror(point),cross)
take('Breaker',(-11,-15,-12,-38,-11,7,-22,21,72,9,-21,20,-6,4),low,step)
take('Restore',guard,cast,tuck)
take('Recall',mirror(sweep),cross,mirror(guard))
take('Prison',high,cast,brace,pass_at=14)
# DISC extraction, acidic pour, sidearm spin, vanishing flank and double release.
take('Extract', mirror(guard), (9,-6,-12,32,-7,-11,93,12,-23,47,25,-12,10,-5), mirror(hook))
take('Melt', (-8,3,11,-16,-8,7,129,13,56,93,19,48,3,6), low, mirror(sweep))
take('DiscArc', (7,-8,7,-46,-9,9,46,11,77,54,-12,-31,-4,1), hook, mirror(point))
take('Mirage', mirror(tuck), (-9,-13,-19,-35,11,5,23,18,36,95,11,-28,-6,18), step)
take('TwinDISC', cross, (0,5,12,0,-3,0,141,3,55,141,3,55,7,6), cast, pass_at=15)
take('Finish',tuck,cross,low)
take('Heel',mirror(guard),vault,step)
# Locomotion shapes. Mirror only on the runtime rig, relative to the camera.
take('Drive',(-3,-12,-21,-14,6,4,23,12,-29,15,-18,24,0,0),
     (4,-9,-28,18,4,-3,-41,14,51,9,35,-28,0,0),step,gather=4)
take('Slip',(-9,-12,-8,15,8,-4,43,12,-17,25,-10,18,0,0),
     (17,-13,-12,-22,-19,6,-34,28,58,15,20,-12,0,0),
     (8,-6,-7,-16,-9,4,12,25,29,8,7,-12,0,0),gather=3)
take('Retreat',brace,(0,-7,17,-17,5,6,69,9,47,19,-27,33,0,0),tuck,gather=4)
take('Plant',(-4,-9,1,9,4,-4,-12,14,23,7,19,-10,0,0),
     (7,-12,10,-15,-6,3,34,21,18,29,28,-19,0,0),guard,gather=4)
take('Wall',(-7,-8,-16,-21,12,7,37,20,92,14,69,-27,0,4),
     (9,7,12,28,-16,-6,97,37,19,44,38,-43,0,0),mirror(vault),gather=4)
take('Lunge',guard,(9,4,-18,21,-10,-6,101,8,-31,32,34,-42,15,-4),step)

out=['-- R6 animation curves generated by art/acting.py.','return {']
for name, keys in takes.items():
    for ctrl in controls:
        ctrl.animation_data_clear()
    for frame,(x,y,p,q,b,h,r,u,l,v,m,n,i,j) in keys:
        hip.location=(x/100,y/100,0)
        body.rotation_euler=tuple(map(radians,(p,q,b)))
        neck.rotation_euler.y=radians(h)
        for side in (0,1):
            arms[side].rotation_euler = (radians((r,l)[side]),0,radians((u,-v)[side]))
            arms[side].location=((1,-1)[side],.5,-(i,j)[side]/100)
            legs[side].rotation_euler.x=radians((m,n)[side])
        for ctrl in controls:
            for field in ('rotation_euler','location'):
                ctrl.keyframe_insert(field,frame=frame)
    for ctrl in controls:
        ctrl.animation_data.action.name=name+' '+ctrl.name
        for fc in ctrl.animation_data.action.fcurves:
            for key in fc.keyframe_points:
                key.handle_left_type=key.handle_right_type='AUTO_CLAMPED'
    out.append(name+' = {')
    for t in range(21):
        scene.frame_set(t)
        row=[hip.location.x*100,hip.location.y*100,*map(degrees,body.rotation_euler),
             degrees(neck.rotation_euler.y),degrees(arms[0].rotation_euler.x),
             degrees(arms[0].rotation_euler.z),degrees(arms[1].rotation_euler.x),
             -degrees(arms[1].rotation_euler.z),*(degrees(o.rotation_euler.x) for o in legs),
             *(-o.location.z*100 for o in arms)]
        out.append('    {'+', '.join('%g'%round(v,1) if abs(v)>.05 else '0' for v in row)+'},')
    out.append('},')
Path('src/client/ActingClips.luau').write_text('\n'.join([*out,'}'])+'\n')
print('Baked',len(takes),'R6 actions and transitions')
