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
# Short normalized attacks. Runtime aligns their apex to the server's damage cue.
def strike(body,R,L,reach=(0,0),y=0,r=(-21,3,10),l=(6,0,-9)):
    return pose(y,body,(-body[0]*.8,-body[1]*.78,-body[2]*.8),R,L,r,l,reach)
def action(name,rest,anticipate,contact,settle=None):
    clips[name]=[(0,rest),(6,anticipate),(10,contact),(12,settle or contact),(20,rest)]
diving=strike((-27,32,13),(96,3,-16),(8,-2,-25),(.53,0),-.26,(-37,2,6),(22,7,-13))
lift=strike((8,-26,-9),(171,-16,18),(56,0,-11),(-.17,.12),.34)
action('Crusher',silver,lift,diving,drive)
action('Finger',silver,hook,strike((-8,11,3),(98,-3,-12),(48,6,12),(.38,.08)))
action('Beatdown',silver,coil,cross,guard)
action('StarStop',silver,prayer,strike((9,-21,7),(149,-4,56),(56,3,-71),(.1,0),.35))
action('WorldStop',brass,mirror(guard),strike((14,15,-2),(163,7,24),(160,-21,-26),(.14,.14),.48))
action('Knives',brass,mirror(hook),strike((-9,-25,-4),(41,-8,22),(106,2,8),(0,.45)))
action('Roller',brass,seated,strike((8,0,0),(168,7,17),(168,-7,-17),(.17,.17),.28))
action('Splash',prayer,meditate,strike((-13,0,2),(104,4,-21),(104,-3,21),(.36,.36)))
action('Bind',prayer,unfold,strike((-5,-25,7),(69,-22,-21),(97,5,13),(.2,.45)))
action('Grapple',prayer,wind,strike((-24,15,2),(97,6,-9),(-27,5,-27),(.33,0),.15,(-50,0,6),(-39,0,-17)))
action('Web',prayer,seated,strike((4,-9,2),(120,3,65),(123,4,-66),(.1,.1),.58,(-12,4,22),(18,-2,-22)))
action('Pierce',fence,salute,lunge)
action('Blade',fence,parry,strike((-12,6,1),(103,-8,-10),(8,17,-38),(.44,0)))
action('Armor',fence,prayer,strike((13,13,-5),(69,1,67),(38,-10,-58),(.12,.05),.2))
action('Impale',crimsonRest,crimsonWind,strike((-19,31,6),(108,3,-13),(1,-6,-29),(.55,0),.07))
action('Chop',crimsonRest,lift,strike((-21,-21,-13),(73,9,-27),(66,12,-11),(.48,.11),-.09))
action('Epitaph',crimsonRest,crimsonCross,strike((-7,12,2),(123,5,-39),(37,-5,-12),(.07,0)))
action('Erase',crimsonRest,crimsonCross,strike((9,-28,8),(144,6,41),(-8,2,-63),(.21,0),.32))
boot=strike((18,-14,12),(73,0,12),(22,3,-41),(.03,0),.34,(94,-5,4),(-38,0,-14))
clips['Kick']=[(0,boot),(3,mid),(6,mirror(boot)),(9,mirror(mid)),(12,boot)]
cut=strike((-15,27,9),(114,-5,-21),(-16,-7,-39),(.48,0))
riposte=strike((-6,-19,-8),(82,-8,46),(23,4,-27),(.29,0))
clips['Slash']=[(0,cut),(3,lunge),(6,riposte),(9,parry),(12,cut)]
for name,blow,retract in [
    ('Ora',flurry,mid),('Muda',strike((-10,23,12),(109,-7,-16),(-8,0,-17),(.5,-.21)),guard),
    ('Vine',strike((-8,10,4),(96,-2,-8),(51,2,19),(.5,.09)),prayer),
    ('Crimson',strike((-23,19,7),(118,9,-19),(28,4,-27),(.39,.04)),crimsonWind)]:
    clips[name]=[(0,blow),(2,retract),(5,mirror(blow)),(7,mirror(retract)),(10,blow)]
clips['Sword']=clips['Flurry']
clips['Block']=[(0,prayer),(5,crimsonCross),(10,prayer)]
# Shoulder-led follow-through. The vine wrist is constrained to the chosen
# target at runtime while the torso and hips counter-rotate.
castOut=strike((-13,-29,8),(59,-14,33),(103,7,11),(-.21,.54),.14,(-32,6,15),(23,-16,-19))
yank=strike((9,33,-11),(42,-22,12),(79,12,21),(-.1,.13),.12,(22,1,9),(-32,-5,-14))
sail=strike((-38,18,11),(131,-13,4),(-37,11,-39),(.3,0),.29,(-53,4,12),(-21,-10,-8))
clips['Bind']=[(0,prayer),(4,mirror(wind)),(8,castOut),(10,castOut),(13,yank),(16,meditate),(20,prayer)]
clips['Grapple']=[(0,prayer),(4,wind),(10,drive),(12,yank),(15,sail),(18,guard),(20,prayer)]
diamond=strike((-6,-19,-5),(33,7,14),(61,-8,-7),(-.06,.19),.02,(16,-3,8),(-26,7,-11))
flex=strike((-3,19,8),(142,-19,38),(72,6,23),(.14,.24),.24,(-27,-6,13),(23,4,-9))
clips['DiamondRest']=[(0,diamond),(32,strike((-4,-24,-7),(42,7,18),(67,-8,-5),(-.02,.27),.09,(20,2,7),(-20,3,-8))),(64,diamond)]
clips['DiamondReveal']=[(0,seated),(12,coil),(21,flex),(39,flex),(56,diamond)]
dora=strike((-19,32,14),(111,-7,-12),(4,4,-31),(.56,-.11),.08,(-36,3,12),(14,-4,-9))
clips['Dora']=[(0,dora),(2,guard),(5,mirror(dora)),(7,mirror(guard)),(10,dora)]
action('Breaker',diamond,coil,strike((-6,33,13),(117,4,-9),(-11,-8,-29),(.67,0),.23,(-37,5,14),(6,-3,-12)),high)
action('Restore',diamond,prayer,strike((-11,0,0),(96,2,-17),(96,-2,17),(.36,.36),.13),meditate)
action('Recall',diamond,mirror(hook),strike((-14,25,7),(101,2,-12),(13,7,-44),(.31,0),-.05),guard)
clips['Prison']=[(0,diamond),(6,lift),(10,diving),(13,prayer),(17,flex),(19,drive),(20,diamond)]
# A left overhead slam. Load from the opposite hip and catch the weight low.
overhead=pose(.29,(12,31,14),(-24,-22,-8),(33,-7,23),(154,8,-17),(-40,8,18),(39,-6,-10),(.18,-.12))
drop=pose(-.32,(-34,-26,-10),(19,23,5),(8,2,38),(94,-4,9),(-37,6,15),(13,-2,-14),(0,.53))
follow=pose(-.39,(-43,-34,-8),(29,19,11),(-24,1,32),(84,4,2),(-39,7,18),(21,-5,-17),(0,.29))
clips['Slam']=[(0,guard),(8,overhead),(11,overhead),(15,drop),(17,drop),(21,follow),(29,mirror(guard)),(39,idle)]
# Hip and shoulder accents are independent of the damage clock. The first
# change of direction loads the back leg, the second carries the free hand
# and the recovering leg through the contact, then breaks the silhouette.
def weight(p, height, tilt, twist, lean, knee, stride, trail):
    y, angles, push = p
    lead = 1 if twist>=0 else -1
    add=[(tilt,twist,lean),(-tilt*.62,-twist*.75,-lean*.72),
         (trail if lead<0 else 0,0,4-lean*.3),(trail if lead>0 else 0,0,-4-lean*.3),
         (knee, -twist*.5, stride),( -knee*.76,-twist*.34,-stride)]
    return (y+height,[tuple(x+y for x,y in zip(a,b)) for a,b in zip(angles,add)],push)
# Independently key the shoulder drag and hip turn for each one-shot action.
# Keep the impact key (10) except for intentional overshoots.
arcs = {
    # hip lead, depth, turn on recoil, trail arm, leg drive
    'Crusher': (-13,.29, 16,-28,-21),
    'Finger': (-17,.12, 5,12,11),
    'Beatdown': (-9,.24,12,27,-12),
    'StarStop': (19,.18,-13,19,18),
    'WorldStop': (-12,.33,8,12,-17),
    'Knives': (16,.13,-21,-36,19),
    'Roller': (7,.21,-7,11,32),
    'Splash': (-8,.19,-4,19,-14),
    'Web': (-15,.30,12,22,24),
    'Pierce': (-14,.21,6,-14,24),
    'Blade': (-19,.11,14,-24,14),
    'Armor': (22,.22,-13,-41,19),
    'Impale': (-14,.22,8,-35,-21),
    'Chop': (19,.22,-18,-19,21),
    'Epitaph': (-6,.05,11,-8,7),
    'Erase': (19,.29,-22,-28,23),
    'Breaker': (-16,.27,19,-21,-25),
    'Restore': (-5,.13,6,17,11),
    'Recall': (-17,.21,24,-16,19)
}
for name,(turn,depth,roll,drag,knee) in arcs.items():
    a,b,c,d,e=[v for _,v in clips[name]]
    gather=weight(a,-depth*.62,4,turn,-turn*.37,-knee*.55,3,19)
    coil2=weight(b,-depth*.43,-3,turn*.34,-3,-knee*.8,2,drag*.3)
    carry=weight(d,depth*.27,-4,roll,-roll*.51,knee*.83,4,drag)
    settle=weight(e,-depth*.42,-7,roll*.58,roll*.44,knee*.51,3,14)
    clips[name]=[(0,a),(3,gather),(6,coil2),(10,c),(12,carry),(16,settle),(20,e)]
clips['Bind'][1]=(4,weight(mirror(wind),-.18,-3,12,-9,19,6,9))
clips['Bind'][4]=(13,weight(yank,.08,7,13,-11,18,2,-21))
clips['Grapple'][1]=(4,weight(wind,-.22,9,-14,6,-21,4,11))
clips['Grapple'][4]=(15,weight(sail,.12,4,13,-7,18,4,-8))
clips['Prison'][1]=(6,weight(lift,.26,6,-12,-8,-24,4,13))
clips['Prison'][4]=(17,weight(coil,-.06,3,-8,4,-11,5,24))
# Side-on chamber with a tucked knee, then a high cut on the other side.
chamber=strike((11,23,-7),(62,0,19),(86,0,-19),(.06,.24),.14,(33,7,21),(9,-11,-11))
highboot=weight(mirror(boot),.07,4,-7,-6,-9,6,17)
clips['Kick']=[(0,boot),(2,weight(boot,-.14,-5,9,-7,-19,3,9)),(4,mirror(chamber)),(6,highboot),(8,mirror(guard)),(10,chamber),(12,boot)]
clips['Slash']=[(0,cut),(2,weight(cut,-.14,-13,16,-19,21,6,-23)),(4,parry),(6,riposte),(8,weight(riposte,.13,9,-17,12,-21,4,25)),(10,salute),(12,cut)]
# Change levels on the off-beat and extend from opposing hips.
for name,y,knee,roll,arc in [
    ('Ora',.12,12,-8,6),('Muda',-.17,17,9,-11),('Vine',.20,-13,-11,8),
    ('Crimson',-.23,-11,-13,-6),('Dora',.16,-17,14,11)]:
    right,back,left,other,_=[v for _,v in clips[name]]
    left=weight(left,y,arc*.32,-4,roll*.4,knee,1,9)
    clips[name]=[(0,right),(2,weight(back,-.06,5,-8,-roll,-knee,2,13)),
        (5,left),(7,weight(other,.08,-7,8,roll,knee,3,-18)),(10,right)]
clips['Sword']=[(0,lunge),(3,weight(lunge,.12,3,9,5,14,2,13)),(6,weight(parry,-.09,5,-17,3,-13,1,15)),(10,lunge)]
# Compact straight, left cross, horizontal hook, rising left finisher.
clips['Jab1'][1]=(5,weight(guard,-.12,1,-29,-9,-14,2,11))
clips['Jab1'].insert(-1,(14,weight(snap,-.06,-5,8,-2,9,1,18)))
clips['Jab2'][1]=(5,weight(mirror(wind),-.14,-4,6,5,16,3,15))
clips['Jab2'][3]=(12,weight(mirror(cross),-.07,-6,-10,4,-15,2,-18))
clips['Jab3'][1]=(6,weight(hook,-.14,2,-14,6,-19,3,21))
clips['Jab3'][4]=(14,weight(swing,-.14,-7,17,-12,19,4,-17))
clips['Jab4'][1]=(11,weight(mirror(coil),-.05,-3,9,3,18,4,9))
clips['Jab4'][3]=(22,weight(mirror(high),.14,9,-11,-5,-19,3,-9))
clips['Finish'][3]=(16,weight(drive,-.11,-6,18,-8,-13,4,-19))
under=strike((-29,-37,17),(-19,1,26),(101,7,9),(-.18,.24),-.56,(-33,7,12),(44,-6,-14))
rise=strike((3,26,-8),(115,-4,-14),(14,-4,-29),(.58,-.15),.15,(-15,6,12),(18,-9,-11))
crest=strike((11,37,-14),(152,0,-17),(-23,4,-31),(.37,-.12),.58,(36,4,11),(-32,-3,-9))
clips['Upper']=[(0,guard),(5,under),(8,weight(snap,-.32,-16,-21,11,-14,5,14)),(11,rise),(15,crest),(19,weight(guard,.18,5,9,-7,26,3,14)),(22,guard)]
clips['Slam'][3]=(15,weight(drop,.04,-2,4,7,-16,3,19))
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
