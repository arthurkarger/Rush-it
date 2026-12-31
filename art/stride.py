"""Run blender -b -t 2 -P art/stride.py from the repo root.
Bake the R6 contact, recoil, passing and flight keys in the travel plane.
The runtime turns that plane, levels the supporting foot and compensates the neck.
"""
from pathlib import Path
import bpy
from math import radians, degrees

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.fps = 60

def control(name, parent=None):
    o = bpy.data.objects.new(name, None)
    scene.collection.objects.link(o)
    o.parent = parent
    o.rotation_mode = 'ZYX'
    return o

hips = control('Weight')
body = control('Torso', hips)
arms = [control(side+' Shoulder', body) for side in ('Right', 'Left')]
legs = [control(side+' Hip', hips) for side in ('Right', 'Left')]
guides = [hips, body, *arms, *legs]
# Frame / weight shift / flight / chest pitch, yaw, bank / paired arms /
# arm clearance / paired legs / lift of the unloaded foot. Right foot leads.
walk = [
    (0, .00, .00, -4,-10, 0, -19, 23, 3,  33,-28, .00,.09),
    (3, .04, .00, -6,-11,-1, -21, 24, 3,  21,-34, .00,.15),
    (7, .085,.00, -5, -7,-2, -15, 17, 4,   3,-23, .00,.23),
    (10,.09, .00, -3, -1,-2,  -4,  7, 4, -10, -1, .00,.26),
    (14,.06, .00, -3,  6,-1,  12,-10, 3, -22, 25, .00,.13),
    (17,.02, .00, -4,  9, 0,  21,-17, 3, -27, 34, .05,.03),
]
sprint = [
    (0, .01,.07,-16,-19, 3, -44, 59,10,  51,-55, .00,.09),
    (3, .06,.00,-20,-20, 1, -50, 64, 9,  22,-66, .00,.16),
    (5, .09,.00,-22,-15,-2, -47, 57, 8,   0,-61, .00,.21),
    (8, .10,.00,-20, -3,-5, -13, 22, 9, -32,-24, .00,.39),
    (10,.07,.08,-17,  6,-6,  18, -7,11, -44, 16, .00,.36),
    (13,.02,.15,-14, 16,-4,  49,-37,12, -53, 49, .05,.09),
]
def loop(half, span):
    keys = list(half)
    for t,x,y,b,h,r,a,c,w,p,q,i,j in half:
        keys.append((t+span,-x,y,b,-h,-r,c,a,w,q,p,j,i))
    # Repeat keys on both sides of the seam to match velocities as well as poses.
    return [(t+k*span*2, *v) for k in (-1,0,1) for t,*v in keys]

out = ['-- Baked by art/stride.py. Angles in degrees, distances in studs.', 'return {']
for name, half, span in [('Walk',walk,18),('Sprint',sprint,15)]:
    for ob in guides:
        ob.animation_data_clear()
    for t,x,y,b,h,r,a,c,w,p,q,i,j in loop(half,span):
        hips.location = (x,y,0)
        body.rotation_euler = tuple(map(radians,(b,h,r)))
        for idx,sign in enumerate((1,-1)):
            arms[idx].location = (sign,1.5,0)
            arms[idx].rotation_euler = (radians((a,c)[idx]),0,radians(w*sign))
            legs[idx].location = (sign*.5,(i,j)[idx],0)
            legs[idx].rotation_euler = (radians((p,q)[idx]),0,0)
        for ob in guides:
            ob.keyframe_insert('location',frame=t)
            ob.keyframe_insert('rotation_euler',frame=t)
    for ob in guides:
        ob.animation_data.action.name = name+' '+ob.name
        for f in ob.animation_data.action.fcurves:
            for key in f.keyframe_points:
                key.handle_left_type=key.handle_right_type='AUTO_CLAMPED'
    out.append(name+' = {')
    for t in range(span*2+1):
        scene.frame_set(t)
        row=[hips.location.x,hips.location.y,*map(degrees,body.rotation_euler),
             *(degrees(o.rotation_euler.x) for o in arms),degrees(arms[0].rotation_euler.z),
             *(degrees(o.rotation_euler.x) for o in legs),*(o.location.y for o in legs)]
        out.append('    {'+', '.join('%g'%round(v,4) if abs(v)>.00005 else '0' for v in row)+'},')
    out.append('},')
Path('src/client/StrideClips.luau').write_text('\n'.join([*out,'}'])+'\n')
