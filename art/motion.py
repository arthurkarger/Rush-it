"""Run blender -b -t 2 -P art/motion.py from repository root.
Author animation on the stock R6 pivots, then bake the action curves for Roblox.
The pivot guides are animation controls only. No character geometry is exported.
"""
import bpy,math
from pathlib import Path
from math import radians as rad,degrees as deg
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
sc.render.fps=60
def joint(name,parent,loc):
    ob=bpy.data.objects.new(name,None);sc.collection.objects.link(ob)
    ob.parent=parent;ob.location=loc
    ob.empty_display_type='ARROWS';ob.empty_display_size=.42
    ob.rotation_mode='ZYX'
    return ob
base=joint('Rig',None,(0,0,0));base.rotation_euler.x=rad(90)
torso=joint('Torso',base,(0,0,0))
bones=[torso,joint('Neck',torso,(0,1,0)),joint('R',torso,(1,.5,0)),joint('L',torso,(-1,.5,0)),joint('HipR',torso,(.5,-1,0)),joint('HipL',torso,(-.5,-1,0))]
def pose(y,body,head,R,L,r=(-21,1,6),l=(8,0,-6),reach=(0,0)):
    return (y,[body,head,R,L,r,l],reach)
def mirror(p):
    y,angles,push=p
    def flip(a):return (a[0],-a[1],-a[2])
    return (y,[flip(angles[i]) for i in (0,1,3,2,5,4)],push[::-1])
idle=pose(0,(-5,10,3),(1,-10,-3),(17,5,12),(30,3,-9))
guard=pose(.02,(-11,9,4),(11,-9,-4),(62,4,9),(73,-6,5),(-27,2,7),(11,-6,-7))
seated=pose(-.48,(23,42,-15),(-29,-26,6),(97,3,-43),(84,8,43),(36,2,4),(44,2,-6))
unfold=pose(.19,(4,-8,0),(3,9,2),(-16,0,54),(-16,0,-54),(-21,0,8),(-12,0,-8))
wind=pose(-.08,(-8,-32,-14),(10,29,8),(-37,4,27),(92,8,16),(-48,0,11),(16,0,-4),(-.09,.1))
drive=pose(.06,(-16,29,8),(17,-26,-6),(106,0,-9),(5,2,-18),(-31,0,12),(-3,2,-8),(.4,0))
snap=pose(.02,(-10,17,3),(8,-15,-3),(102,0,-10),(50,3,-9),(-26,1,4),(7,1,-10),(.28,0))
cross=pose(.06,(-13,27,8),(12,-26,-5),(111,0,-18),(25,-8,-10),(-34,2,6),(12,-2,-8),(.35,0))
hook=pose(-.08,(-18,-28,16),(11,25,-7),(68,1,56),(74,0,5),(-10,1,7),(17,0,-6))
swing=pose(.08,(-11,35,-10),(8,-36,7),(101,0,-19),(17,6,-19),(-24,2,12),(-7,-2,-12),(.31,0))
high=pose(.29,(-9,28,-4),(11,-28,4),(124,-5,-10),(0,0,-21),(-36,3,12),(-19,2,-8),(.44,0))
coil=pose(-.37,(-25,-44,-13),(19,37,8),(-44,0,26),(95,2,23),(-9,0,9),(36,0,-12))
flurry=pose(.02,(-19,16,7),(18,-16,-6),(112,0,-11),(17,0,-28),(-24,6,6),(-11,-6,-6),(.41,-.11))
mid=pose(0,(-15,0,0),(14,0,0),(64,-4,14),(68,4,-14),(-16,0,8),(-19,0,-8))
silver=pose(.03,(-5,12,2),(6,-14,-3),(18,0,13),(36,1,-8),(-27,2,6),(15,-6,-7))
brass=pose(.06,(-3,-14,-2),(1,14,2),(5,0,12),(8,0,-13),(9,5,8),(-20,-1,-9))
starPose=pose(.18,(-8,-22,-7),(9,18,4),(18,6,22),(94,0,-7),(-18,0,15),(12,1,-14),(-.08,.32))
worldPose=pose(.24,(-12,23,6),(6,-26,-8),(112,0,14),(35,-4,-30),(37,2,7),(-32,-2,-9),(.23,0))
prayer=pose(0,(-6,-4,0),(2,3,0),(94,2,-32),(74,-1,33),(-23,6,15),(22,6,-12),(.2,.22))
meditate=pose(.06,(-4,1,-3),(5,-1,2),(98,3,-34),(77,-2,32),(-28,8,13),(27,1,-10),(.24,.27))
emerald=pose(.17,(-8,14,6),(5,-14,-6),(99,4,-34),(79,-5,32),(-12,9,22),(45,-7,-19),(.24,.34))
fence=pose(.03,(-6,19,3),(4,-21,-4),(53,-24,25),(-13,10,-27),(-17,1,6),(15,3,-11))
parry=pose(.06,(-3,15,5),(2,-13,-3),(61,-27,22),(-9,7,-24),(-12,1,6),(18,-2,-10))
salute=pose(.19,(-8,15,3),(4,-12,-4),(144,-6,17),(-29,9,-40),(17,-5,6),(-35,-3,-10),(.2,0))
lunge=pose(.02,(-11,26,3),(12,-25,-3),(103,-10,0),(-52,8,-39),(16,1,9),(-38,4,-11))
# A two-level crossing guard and a low, looming rest on stock R6 shoulders.
crimsonRest=pose(.02,(-9,-12,-3),(3,14,3),(14,5,16),(21,0,-11),(10,3,9),(-19,-3,-8))
crimsonBreath=pose(.07,(-6,-16,-1),(1,15,1),(19,2,13),(26,3,-16),(13,2,7),(-23,-4,-10))
crimsonWind=pose(.09,(-13,19,7),(5,-19,-4),(23,-8,57),(62,-6,14),(16,4,9),(-27,-5,-14))
crimsonCross=pose(.21,(-6,12,3),(3,-14,-4),(94,1,-69),(31,2,46),(23,2,9),(-19,-4,-15),(.63,.52))
clips={
'CrimsonRest':[(0,crimsonRest),(34,crimsonBreath),(68,crimsonRest)],
'CrimsonReveal':[(0,seated),(13,crimsonWind),(22,crimsonCross),(41,crimsonCross),(56,crimsonRest)],

'GreenRest':[(0,prayer),(32,meditate),(64,prayer)],
'GreenReveal':[(0,seated),(14,unfold),(25,emerald),(44,emerald),(56,prayer)],
'SilverRest':[(0,fence),(32,parry),(64,fence)],
'SilverReveal':[(0,seated),(15,fence),(26,salute),(42,salute),(56,fence)],
'Thrust':[(0,fence),(10,parry),(20,lunge),(30,fence)],
'Flurry':[(0,lunge),(5,parry),(10,lunge)],

'StarRest':[(0,silver),(32,pose(.08,(-2,8,-2),(2,-10,1),(26,-4,15),(32,1,-14),(-20,1,9),(11,-5,-8))),(64,silver)],
'WorldRest':[(0,brass),(34,pose(0,(-7,-10,1),(5,10,-1),(12,0,15),(14,-3,-15),(5,5,5),(-24,0,-6))),(68,brass)],
'StarReveal':[(0,seated),(16,unfold),(26,starPose),(43,starPose),(56,silver)],
'WorldReveal':[(0,seated),(14,guard),(24,worldPose),(42,worldPose),(56,brass)],
'Idle':[(0,idle),(28,pose(.05,(-3,5,1),(0,-6,-1),(21,3,14),(25,1,-12),(-16,1,7),(3,0,-7))),(60,idle)],
'Show':[(0,seated),(10,pose(-.16,(0,26,-6),(-16,-22,8),(73,4,-33),(62,2,34))),(20,unfold),(32,idle)],
'Hide':[(0,idle),(7,unfold),(24,seated)],
'Jab1':[(0,idle),(5,pose(0,(-6,-13,-6),(5,10,4),(14,0,21),(79,0,5))),(10,snap),(11,snap),(19,guard)],
'Jab2':[(0,guard),(5,mirror(wind)),(10,mirror(cross)),(12,mirror(cross)),(20,guard)],
'Jab3':[(0,guard),(6,hook),(9,pose(-.04,(-12,1,7),(11,-3,-2),(97,0,33),(51,0,-9))),(11,swing),(13,swing),(22,guard)],
'Jab4':[(0,guard),(11,mirror(coil)),(17,mirror(high)),(20,mirror(high)),(29,mirror(guard)),(41,idle)],
'Wind':[(0,idle),(6,wind),(13,flurry)],
'Rush':[(0,flurry),(2,mid),(5,mirror(flurry)),(7,mid),(10,flurry)],
'Finish':[(0,mid),(8,wind),(13,drive),(16,drive),(23,guard),(37,idle)]
}
out=['-- Baked from Blender R6 controls by art/motion.py. Angles in degrees.','return {']
for name,keys in clips.items():
    for b in bones:b.animation_data_clear()
    for frame,(y,angles,push) in keys:
        torso.location.y=y
        bones[2].location.z=-push[0];bones[3].location.z=-push[1]
        for b,rot in zip(bones,angles):
            b.rotation_euler=tuple(map(rad,rot))
            b.keyframe_insert('rotation_euler',frame=frame)
            b.keyframe_insert('location',frame=frame)
    for b in bones:
        b.animation_data.action.name=name+'_'+b.name
        for f in b.animation_data.action.fcurves:
            for key in f.keyframe_points:key.handle_left_type=key.handle_right_type='AUTO_CLAMPED'
    out.append(name+'={')
    for i in range(keys[-1][0]+1):
        sc.frame_set(i)
        row=[round(torso.location.y,3)]+[round(deg(x),1) for b in bones for x in b.rotation_euler]+[round(-b.location.z,3) for b in bones[2:4]]
        out.append('{'+','.join('%g'%x if x else '0' for x in row)+'},')
    out.append('},')
    print(name,keys[-1][0]+1)
Path('src/client/Clips.luau').write_text('\n'.join(out+['}'])+'\n')
