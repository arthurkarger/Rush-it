"""Build with blender -b -t 4 -P art/awaken.py in the project root.
Pixel relief is part of the surface. Same palette, pivots and painted texels in
Workbench and Roblox, including devices with writable meshes/images disabled.
Authoring units: 24 cells/stud, X right in front view, Y up, Z towards viewer.
"""
from pathlib import Path
import bpy,math,sys
from mathutils import Matrix,Vector
from math import sin,cos,pi,radians
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
col={}
for group,ramp in dict(
    k='090818 131329 22233e 343554 56577a 9494bf',
    g='4a2418 8d451a bf681c efa428 ffd658 fff4ab',
    p='241943 3f2c75 594699 806ccc a6a0ec c9d4ff',
    b='142345 243f75 3a5ba4 567dce 86bcf2 cbf6ff',
    e='061a25 082f36 0d5049 147768 43bd97 adffe4',
    m='162025 2d3a3e 455458 728281 abb7aa ecf3cd',
    l='16341d 326117 5d9f13 95d924 ccff52 f4ffc0',
    r='4f0d23 8e1721 cc2621 f6471e ff7d23 ffc865',
    w='283154 475980 738cb1 a3bada d4edff fffdf0',
    h='080715 131021 201c34 35304a 4d4868 76738b'
).items():
    for i,c in enumerate(ramp.split()):col[group+str(i)]=c
pal=list(col)
data={}
roots={}
# Local orthonormal change of basis from Roblox to Blender.
B=Matrix(((-1,0,0),(0,0,1),(0,1,0)))
def start(name):
    global model
    model=name
    data[name]={}
def group(name,x=0,y=0,d=0):
    global part,origin
    part=name
    origin=Vector((x,-d,y))
    roots[model,name]=origin
    data[model][name]=[]
def box(color,x,y,z,w,h,d,roll=0,pitch=0,yaw=0,echo=0):
    assert color in pal and min(w,h,d)>.2
    data[model][part].append([pal.index(color)+1,-x,y,-z,w,h,d,-pitch,yaw,-roll,echo])
def bevel(c,x,y,z,w,h,d,e=2,r=0,echo=0):
    box(c,x,y,z,w,h,d-e*2,r,echo=echo)
    box(c,x,y,z,w-2*e,h,d,r,echo=echo)
def panel(c,x,y,z,w,h,depth,r=0,e=1):
    box(c,x,y,z,w,h-e*2,depth,r)
    box(c,x,y,z,w-e*2,h,depth,r)
def dash(c,x,y,z,w,h,r=0):box(c,x,y,z,w,h,.55,r)
def heart(x,y,z,k=1):
    for s in [-1,1]:
        box('l0',x+2*s*k,y,z,5.4*k,7.5*k,k*2,-40*s)
        box('l3',x+2*s*k,y+.25*k,z+k,4.3*k,6.3*k,k*1.5,-40*s)
    box('l2',x,y-2*k,z+k,3.6*k,3.6*k,1.6*k,45)
    box('l5',x-2.5*k,y+2*k,z+2*k,1.9*k,1.4*k,k)
def face(star):
    skin='b' if star else 'm'
    bevel(skin+'1',0,-1,-.6,20,19,18,2)
    bevel(skin+'3',0,-3,2,18,14,14,2)
    bevel(skin+'2',0,-8,1.8,14,6.8,15.6,1.4)
    box(skin+'3',0,-6,9.2,10,7,1.5)
    box(skin+'4',0,-5,10,6,4,.55)
    for s in [-1,1]:
        box(skin+'2',s*7.2,-4.7,8.8,3.2,7,1.6,-s*17)
        dash(skin+'4',s*5.8,-3.3,9.9,4.6,1.24,16*s)
        # two-step ink eyelids and square irises
        box('k0',s*4.6,.1,9.6,7.4,4.4,1.2,12*s)
        dash('w5',s*4.5,-.1,10.3,5.6,2.1,12*s)
        dash('e3' if star else 'r2',s*4.2,-.16,10.68,2.45,2.66)
        dash('k0',s*4.1,-.14,11,1.25,1.86)
        dash('e5' if star else 'g5',s*4.64,.24,11.32,.82,.89)
        dash('k0',s*4.5,1.64,11.19,8.6,1.42,18*s)
        dash(skin+'1',s*3.3,-6.4,10.1,1,2,32*s)
        if star:box('b2',s*10,-2,1,2.5,5,3)
    box(skin+'2',0,-2,10.58,2.35,5.5,1.7)
    dash(skin+'5',-.48,-2.28,11.6,1,3.6)
    dash('k1',0,-6.65,10.4,5,.9)
    dash(skin+'4',0,-7.58,10.5,3,.63)
    if star:
        box('b0',0,-10,9.75,4.6,3.5,1.2)
        bevel('g1',0,4.4,.6,22.7,4.6,21,2)
        box('g4',0,4.1,11.2,19,2.8,1)
        panel('g0',0,4.4,12,5,5.3,1.6)
        panel('g3',0,4.5,13,3.96,4.37,1,.0,.66)
        dash('g5',-.55,5.33,13.7,1.6,1.5)
        for s in [-1,1]:dash('g5',s*6,4.7,11.83,3.8,1)
        group('Hair',0,36)
        bevel('h0',0,9,-1.5,25,11,24,3)
        bevel('h1',0,2,-8,23,18,13,2)
        # Tangled stepped tufts swept away from forehead. Distinct lengths on each side.
        for j,(x,y,z,lean,sweep,length,w) in enumerate([
            (-8,7,5, -13,7,14,6),(-3,8,5,-6,4,18,7),(2,8,6,4,9,16,7),(8,6,6,13,8,13,7),
            (-9,10,0,-8,10,16,7),(-4,12,0,1,11,15,8),(3,11,0,10,12,16,8),(9,8,0,12,9,10,6),
            (-9,5,-6,-11,12,9,8),(-3,9,-8,-5,14,14,9),(5,9,-6,6,16,13,7),(9,4,-7,9,11,10,7),
            (-9,2,-6,-8,13,2,6),(2,2,-11,6,13,6,8),(-2,1,-9,-5,14,1,7),(9,1,-9,7,11,1,6)]):
            prev=None
            for i in range(6):
                u=i/5
                xx=x+lean*(.7*u+.3*u**1.5); yy=y+u*length+sin(2*pi*u+j)*1.2;zz=z-u*sweep
                radius=w*(1-.62*u**2)
                ang= -math.degrees(math.atan2(lean*(u+.2),max(4,length)))
                box('h'+str((j+i//3)%3),xx,yy,zz,radius,max(5.2,length/4+2),radius,ang,-22)
                if prev:
                    mx,my,mz=prev
                    box('h1',(mx+xx)*.5,(my+yy)*.5,(mz+zz)*.5,radius*.82,4.2,4.25,ang,-25)
                prev=xx,yy,zz
                if i in (1,2,3) and (j<5 or j>7):
                    dash('h4' if i==2 else 'h3',xx-1,yy,zz+(radius/2 if j<5 else -radius/2),1.45,3.3,ang)
        # Fold the fringe over the band at the temples.
        for x,y,angle in [(-7,11,18),(-2,12,15),(3,10,-22),(8,9,-41)]:
            box('h2',x,y,8,6,9,7,angle)
            box('h3',x-.7,y+.7,11.65,2.1,5,.7,angle)
        for s in [-1,1]:
            box('h1',s*10,2,6,2.4,10,4,-11*s)
            box('h3',s*10,3,8,1.1,7.4,.7,-11*s)
    else:
        # Steel mask, rising flared wedge, long central nose and heart chin.
        box('g2',0,6,-10,15,12,2)
        box('g3',0,9,-11,13,5,1)
        box('g4',0,11,-11.55,9,1.5,.65)
        bevel('g1',0,6,-1,23,14,20,2)
        for i in range(7):
            w=13+i*2.4
            bevel('g'+str(min(4,2+i//2)),0,3.5+i*2.1,4.5+i*.83,w,2.42,14,1.45)
        box('g4',0,10,14.25,15,14,1,0,21)
        box('g5',-4.9,11,15.1,2,10,.78,0,21)
        for s in [-1,1]:
            box('g2',s*10,3,6,4.4,20,10,-16*s,17)
            box('g4',s*6,3,11.9,13,2.6,2.2,s*24)
            box('g1',s*8.6,-3.7,9.7,2,8,2.1,-25*s)
            box('g3',s*10,-3,1,4,6,7)
            box('g5',s*10,-3,4.6,2,3,.6)
        box('g2',0,1,11.65,3,9,1.7)
        dash('g5',-.55,1,12.7,1.05,8)
        heart(0,-9.4,10.2,.65)
def torso(star):
    group('Torso')
    a='p' if star else 'm'
    bevel(a+'0',0,4,-1,34,35,19.5,3)
    bevel(a+'1',0,11,0,43,17,22,4)
    bevel(a+'1',0,-14,0,29,17,18,3)
    bevel(a+'2',0,22,0,16,12,15)
    for s in [-1,1]:
        x=10*s
        # The scapula stays with the chest, even on forward hooks.
        bevel(a+'1',s*22,12,0,16,15,18,3)
        bevel(a+'2',s*23,13,0,15,12,19,3)
        box(a+'3',s*20,18,-1,15,6,16,-s*13)
        for j in range(4):
            box(a+str(2-(j%2)),s*(9-j),1-4.3*j,-10.4,12-1.2*j,4.3,3.2,s*24)
            dash(a+'3',s*(9-j),1.6-4.3*j,-12.2,7-1.2*j,1.2,s*24)
        box(a+'3',s*10,10,-13,10,11,1.3,-23*s)
        box(a+'4',s*10,13.8,-13.9,8,1.5,.6,-23*s)
        # deep pectoral shadows, ridges and shine
        panel(a+'0',x,10.8,9,20,15,7,8*s,3)
        panel(a+'3',x,12,10,18.8,13,7.5,8*s,2.5)
        dash(a+'4',x-1,14,14,12,3,8*s)
        dash(a+'5',x-4,14.6,14.35,4,1.5,8*s)
        dash(a+'2',x+1,7.9,14,13,1.7,8*s)
        for j in range(3):
            panel(a+str(3-j//2),s*4.4,1.4-j*6.13,10.5,8,5.86,4,4*s,1.15)
            dash(a+'4',s*4.5,2.16-j*6.13,12.73,5,1.26,4*s)
            box(a+'2',s*(14-j),2-j*6,6,6.7,6,7,-26*s)
            if star:dash('g4',s*(13-j),2-j*6,9.9,1.2,6,-10*s)
        panel(a+'2',s*9.3,10,-10,16,17,5,-23*s,3)
        dash(a+'3',s*9,13,-12.66,12,2,-23*s)
        for j in range(3):
            box(a+'1',s*(10-j),-j*5,-8,11-j,4.6,5,19*s)
        if star:
            box('g3',s*13,18,11,10,2.5,2,12*s)
        else:
            # ribbed flexible tubes from the spine, over the shoulders and down to the hips
            for i,(u,y,z,angle) in enumerate([(13,14,-12,-18),(15,21,-9,-49),(16,24,-3,-80),(16.5,25,4,-100),(17,22,10,-131),(17,17,14,-160),(16,11,15,0),(15,5,15,1),(13,0,14,4),(11,-5,13,9),(9,-10,12,13),(8,-15,11,16)]):
                r=8.5-i*.18
                box('g0',u*s,y,z,r+.65,6.7,r,-s*13,angle)
                box('g3',u*s,y+.35,z,r+1,5.4,r+.8,-s*13,angle)
                if i in (2,3,4):
                    box('g3',u*s,y,z+.7,8.7,7.4,8.8,-s*13,angle)
                    box('g4',u*s,y+1.3,z+1,6.5,7.7,7.1,-s*13,angle)
                    if i==4:box('g5',u*s-1,y+.7,z+5.86,4,1.7,1,-s*13)
                if i>=5:dash('g5',u*s-1,y+1.1,z+r*.5+.47,r*.62,1.55,-s*13)
            bevel('m0',s*10,4,-12,10,28,10,2)
            bevel('g2',s*10,5,-13,8,22,10,1)
            box('g4',s*10,4,-18,4,16,1)
            for y in [-6,12]:box('g1',s*10,y,-13,10,3,11)
    if not star:
        for s in [-1,1]:
            box('g2',s*6,11.4,14,11,8.7,1.1,7*s)
            box('g3',s*6,12.6,14.6,10.9,6.7,1,7*s)
            box('g4',s*5,14,15.22,8,1.75,.6,7*s)
            box('g5',s*3.5,14.2,15.58,2.6,1.3,.5,7*s)
    if star:
        # central spine and draped folds
        for i in range(5):
            box('p1',0,9-4.2*i,-12,3.6,3.7,1.3)
        box('r4',-3,23,-12.64,18,1.5,.55,-11)
    else:
        for s in [-1,1]:
            for j in range(3):
                box('g3',s*(15+j*.64),21-j*4.3,8+j*3.2,8,5.4,6,-s*14,42)
                dash('g5',s*(15+j*.64),21.6-j*4.3,11.15+j*3.2,4.3,1.2,-s*14)
    bevel('k1' if star else 'g0',0,-21,0,33,10,20,3)
    bevel('g2',0,-17,0,35,4,22,3)
    bevel('g4',0,-16,0,36,1.64,23,3)
    for s in [-1,1]:
        panel('g1',s*16,-18,5,10,9,10,-s*16,2)
        panel('g4',s*16,-17,7,8,7,8,-s*16,2)
        dash('g5',s*16,-15.6,11.4,4,1.4)
    if star:
        bevel('r1',0,21,2,28,8,26,4)
        box('r3',0,21.4,13,26,6.5,6,9)
        box('r2',-2,19,14.1,19,4.3,5,-11)
        dash('r4',1,22.9,16.34,19,1.18,9)
        box('r3',-3,22,-10,23,5,5,-11)
        group('Scarf')
        for i in range(4):
            box('r'+str(3-i%2),-11-i*3,21+i*.8,-11-i*5,8-i,3.4,8,8,9,30)
        group('Sash')
        box('w4',0,-18,12,25,5,4,-5)
        box('w5',0,-18.2,14,19,2.3,1,6)
        for s in [-1,1]:
            for j in range(4):
                x=(6+2*j)*s
                y=-21-5*j
                box('w'+str(3+j%2),x,y,12.6-j,10-j,7,3,-s*(15+j*3))
                dash('w5',x-s*2,y,14.2-j,2.4,6,-s*(15+j*3))
            for j in range(3):
                box('w'+str(2+j%2),s*(6+3*j),-20-6*j,-10-j*3,14-2*j,9,4,-s*16,23)
    else:
        heart(0,-18,12.5,1.27)
def arm(s,star):
    group('Left Arm' if s>0 else 'Right Arm',s*36,0)
    a='p' if star else 'm'
    glove='e' if star else 'g'
    bevel(a+'1',0,8,0,16,26,16,2,echo=1)
    bevel(a+'3',0,5,2,18,14,16,3,echo=1)
    bevel(a+'2',s*2,5,-3,15.7,13,14,2)
    for f in [-1,1]:
        box(a+'2',s*8,6,f*2,6,10,11,-s*12)
    box(a+'3',s*3,6,-10,9,9,2,s*12)
    box(a+'4',s*4,8,-11.2,6,2,.6,s*12)
    box(a+'1',-s*7,14,0,11,12,15,8*s)
    dash(a+'4',-1,7,10.25,8,3)
    dash(a+'5',-3,7.6,10.6,3,1.4)
    box(a+'4',s*10,6,-2,1,8,4)
    if star:
        bevel('p2',0,15,0,21,14,19.9,3)
        # Shoulderguards with a continuous square meander.
        for j,(x,y,w,h) in enumerate([(0,18,25,13),(-1,20,24,12),(-2,24,21,8)]):
            box(['g0','g3','g4'][j],s*x,y,0,w,h,25-2*j,-s*17)
        for z in [-1,1]:
            box('g3',-.55*s,19.4,12.6*z,23.4,11,1,-s*17)
            for x,y,w,h in [(-.5,3.8,18,1.36),(8,.5,1.4,7),(-.4,-2.6,17.9,1.4),(-8.7,-1.8,1.5,3),(-4,-.6,10.4,1.24)]:
                box('g1',s*(x*.956+y*.292-.55),19.4+y*.956-x*.292,13.26*z,w,h,.55,-s*17)
            box('g5',-1*s,25,13*z,18,1.7,.8,-s*17)
        box('g5',10*s,19,0,1,6,16,-s*17)
        box('g2',s*9,19,0,4,11,19,-s*17)
        for i in [-1,1]:box('g4',s*11,18,i*7.5,1.3,9,1.8,-s*17)
        bevel('e0',0,-2,0,18,5,18,3)
        bevel('e2',0,-1,0,19,2,19,3)
        box('g4',3*s,2,10,1.4,7,1,12*s)
    else:
        bevel('g0',0,16,0,23,15,23,4)
        bevel('g3',0,17,.2,24,12,24,4)
        bevel('g4',0,22,.2,19,6,20,3)
        bevel('g5',-1,24,2,13,3,13,2)
        dash('g4',-1,19,12.6,11,3.5)
        box('g2',s*7,12,0,9,4,19,-s*18)
        for z in [-1,1]:
            box('g2',0,13,11.9*z,16,3,1)
            box('g4',-1,19,12.36*z,10,3,1)
            box('g5',-3.5,20,12.97*z,4,1,.6)
        box('g4',s*12,17,.5,1.2,7.3,11)
        box('g2',s*11,13,.5,2.5,2,15)
        bevel('m0',0,-2,0,16,6,15,2)
    # Fist and forearm use a dedicated subset for the trailing silhouettes.
    bevel(glove+'1',0,-9,0,18,14,18,3,echo=1)
    bevel(glove+('2' if star else '3'),0,-7,0,19,8,19,3,echo=1)
    bevel(glove+('3' if star else '4'),0,-4,0,20,2,20,3)
    for y in (-11,-14):
        box(glove+'0',0,y,0,18,1.8,18,5*s)
        box(glove+'3',0,y+.85,0,18.4,1.12,18.4,5*s)
    for f in [-1,1]:
        box(glove+'4',-3,-6.5,9.63*f,5,3,1)
        box(glove+'3',2,-8,9.61*f,4,2,1)
    box('g4',0,-16,0,18,2,18,echo=1)
    fist='e' if star else 'm'
    bevel(fist+'1',0,-21.5,.7,20,10.6,18,2,echo=1)
    for i in range(4):
        x=i*4.7-7.05
        box(fist+'2',x,-22,7,4.2,8,8)
        for y in [-26,-21.5]:
            box('g2',x,y,10.3,3.54,3.6,3.4,echo=int(y==-26 and i%2==0))
            dash('g5',x-.27,y+.3,12.15,2.45,2.44)
        box(fist+'3',x,-26,-3,4,3,8)
        box('g2',x,-27.34,4.84,3.95,1.56,4.45,echo=1)
        box('g4',x,-28.1,4.84,3.31,.7,3.76)
        box('g5',x-.55,-28.6,5.4,1.8,.45,1.58)
        box(fist+'4',x,-27.6,-1,3.2,.5,1.39)
    box(fist+'2',-s*9,-20,3,6,10,10,-s*17)
    box(glove+'3',s*8.8,-7,-1,1.7,6,8)
def leg(s,star):
    group('Left Leg' if s>0 else 'Right Leg',s*12,-48)
    a='p' if star else 'g'
    boot='e' if star else 'g'
    bevel(a+'1',0,11,0,19,26,19,3)
    bevel(a+'3',0,12,1,21,17,21,3)
    bevel(a+'2',0,5,0,18,9,18,2)
    box(a+'4',s*4,12,11.45,4.4,12,1.1,s*12)
    box(a+'4',s*10.4,13,2,1,11,4)
    dash(a+'5',s*4-1,15,12.2,2,4)
    box(a+'2',0,12,-9.8,14,14,1.5)
    box(a+'3',-3,12,-10.62,6,11,.8,s*9)
    box(boot+'3',-2,-21,-8,7,3.3,1)
    if star:box('g4',s*7,8,10,1.4,14,1,-s*10)
    bevel(a+'1',0,-7,-1,16,16,16,3)
    bevel(a+'3',0,-7,-1,17,10,17,3)
    bevel('g1' if star else 'm0',0,0,0,17,4,18,3)
    if star:
        panel('g1',0,.5,9,13,13,5,0,3)
        panel('g4',0,1,10,11,11,5,0,2)
        dash('g5',-2,3,12.66,4,4)
    else:
        heart(0,0,10,1.5)
        box('g4',0,-7,8,5,7,2)
    bevel(boot+'1',0,-16,0,15,14,15,2)
    for j in range(3):
        y=-11-3*j
        bevel(boot+str(2+j%2),0,y,0,18-j,2.5,18-j,3,-s*6)
    bevel(boot+'0',0,-24,4,18,4,27,3)
    bevel(boot+'2',0,-21,4,18,5,27,3)
    bevel(boot+'3',0,-19,4,15,4,19,2)
    dash(boot+'4',-1,-20.5,17.7,9,1.2)
    if not star:
        dash('l2',0,-15,9,3,5)
        box('l3',0,-18,13,3,2,5)
def arrow():
    start('Arrow')
    group('Relic')
    box('g4',0,30,0,4,4,1.2,45)
    box('g5',0,31,0,2,3,1.42,28)
    box('g0',0,-6,0,1.7,55,1.7)
    box('g2',-.44,-6,.8,.44,54,.61)
    for y in [-31,-23,11,14,17]:box('g4',0,y,0,2.45,1.62,2.46)
    for s in [-1,1]:
        for j in range(4):
            box('w4' if j%2 else 'w2',s*2.31,-24-j*2,0,1.84,6,.65,-s*42)
        for j in range(3):
            box('g2',s*(7-j),14+j,0,1.4,6.3,1.8,25*s)
        box('g4',s*4.2,21,0,2.26,19,2.5,25*s)
    for j in range(8):
        box('g'+str(3+j%2),0,15+2*j,0,17-2*j,2.2,2)
    for s in [-1,1]:
        for i in [-1,1]:
            box('g0',s*2,21,i*1.2,1,8,.7,s*23)
            box('g5',s*3.4,17.4,i*1.6,1.52,4,.6,s*44)
        box('g2',0,19,2*s,4,5,1.8,45)
        box('r2',0,19,3*s,3,3,1.35,45)
        box('r5',-.55,19.5,3.73*s,1.2,1,.6)
for star in [True,False]:
    start('Star Platinum' if star else 'The World')
    group('Head',0,36)
    face(star)
    torso(star)
    for side in (-1,1):arm(side,star);leg(side,star)
arrow()
out=['-- Blender pixel relief. Color, local translation, extent, XYZ rotation and echo mask.','return {','Palette={'+','.join('0x'+c for c in col.values())+'},']
mats={}
def material(i):
    if i not in mats:
        h=col[pal[i-1]]
        mat=bpy.data.materials.new(pal[i-1])
        mat.diffuse_color=tuple((int(h[j:j+2],16)/255)**2.2 for j in (0,2,4))+(1,)
        mats[i]=mat
    return mats[i]
# Bake one Blender mesh per pivot and export the same oriented cells for the place.
for name,parts in data.items():
    out.append('["'+name+'"]={')
    print(name,sum(map(len,parts.values())))
    for key,rows in parts.items():
        out.append('["'+key+'"]={')
        verts=[];faces=[];colors=[]
        for row in rows:
            row=[round(x,3) for x in row]
            out.append('{'+','.join('%g'%v if v else '0' for v in row)+'},')
            color,x,y,z,w,h,d,rx,ry,rz,echo=row
            R=Matrix.Rotation(radians(rx),3,'X')@Matrix.Rotation(radians(ry),3,'Y')@Matrix.Rotation(radians(rz),3,'Z')
            base=len(verts)
            for j in range(8):
                pt=Vector((w*(bool(j&1)-.5),h*(bool(j&2)-.5),d*(bool(j&4)-.5)))
                verts.append(B@(Vector((x,y,z))+R@pt))
            for f in [(0,2,3,1),(4,5,7,6),(0,1,5,4),(3,2,6,7),(1,3,7,5),(0,4,6,2)]:
                faces.append([base+j for j in f]);colors.append(color)
        me=bpy.data.meshes.new(key);me.from_pydata(verts,[],faces);me.update()
        indices=list(dict.fromkeys(colors))
        for c in indices:me.materials.append(material(c))
        for p,c in zip(me.polygons,colors):p.material_index=indices.index(c)
        obj=bpy.data.objects.new(name+' '+key,me);sc.collection.objects.link(obj)
        obj.location=roots[name,key]
        obj['character']=name
        out.append('},')
    out.append('},')
Path('src/client/Reliefs.luau').write_text('\n'.join(out+['}'])+'\n')
if '--render' in sys.argv:
    sc.render.engine='BLENDER_WORKBENCH'
    sc.view_settings.view_transform='Standard'
    sh=sc.display.shading
    sh.light='STUDIO';sh.studio_light='paint.sl';sh.color_type='MATERIAL'
    sh.show_specular_highlight=False
    sh.show_cavity=True;sh.cavity_type='WORLD';sh.cavity_valley_factor=1.6
    sh.show_object_outline=True;sh.object_outline_color=(.005,.003,.014)
    sc.world=bpy.data.worlds.new('Slate');sc.world.color=(.072,.088,.142)
    sh.background_type='WORLD'
    sc.render.resolution_x=480;sc.render.resolution_y=600;sc.render.resolution_percentage=100
    camera=bpy.data.objects.new('Preview',bpy.data.cameras.new('Preview'))
    sc.collection.objects.link(camera);sc.camera=camera
    camera.data.type='ORTHO'
    for i,name in enumerate(data):
        for obj in sc.objects:
            if obj!=camera:obj.hide_render=obj.get('character')!=name
        camera.data.ortho_scale=154 if i<2 else 80
        for j,loc in enumerate([(0,-300,0),(300,0,0),(0,300,0),(164,-300,65)]):
            camera.location=Vector(loc)+Vector((0,0,-5 if i<2 else 0))
            camera.rotation_euler=(-Vector(loc)).to_track_quat('-Z','Y').to_euler()
            sc.render.filepath='../view%d%d.png'%(i,j)
            bpy.ops.render.render(write_still=True)
