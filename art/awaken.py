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
    n='001912 00381e 016333 00984f 24d76d a1ff9d',
    k='090818 131329 22233e 343554 56577a 9494bf',
    g='4a2418 8d451a bf681c efa428 ffd658 fff4ab',
    p='241943 3f2c75 594699 806ccc a6a0ec c9d4ff',
    b='142345 243f75 3a5ba4 567dce 86bcf2 cbf6ff',
    e='061a25 082f36 0d5049 147768 43bd97 adffe4',
    m='162025 2d3a3e 455458 728281 abb7aa ecf3cd',
    l='16341d 326117 5d9f13 95d924 ccff52 f4ffc0',
    r='4f0d23 8e1721 cc2621 f6471e ff7d23 ffc865',
    w='283154 475980 738cb1 a3bada d4edff fffdf0',
    h='080715 131021 201c34 35304a 4d4868 76738b',
    c='31051d 660929 ae0b38 db1245 fa315b ff7e93',
    i='171324 322d41 625c70 9e99ad d9d6e3 fff9f7',
    f='40152a 8d395a be5a80 e781a6 f5a3be ffd6da',
    a='0b2b1d 395426 77ac36 88e34a bfff78 e3ffbb',
    q='501431 8c2e54 d66181 f58e9e ffabb7 ffe4da',
    d='10192e 243858 477ba0 86c3dd c3eff5 f9ffff'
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
            for i in range(5):
                u=i/4
                xx=x+lean*(.7*u+.3*u**1.5); yy=y+u*length+sin(2*pi*u+j)*1.2;zz=z-u*sweep
                radius=w*(1-.62*u**2)
                ang= -math.degrees(math.atan2(lean*(u+.2),max(4,length)))
                box('h'+str((j+i//3)%3),xx,yy,zz,radius,max(5.9,length/4+2),radius,ang,-22)
                if prev and i==4:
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
# Author the costumes directly over the exposed 2x2 torso and 1x2 limbs.
sides=(-1,1)
bases={}
def disc(c,x,y,z,size,depth,side=0,top=False,echo=0):
    # stepped octagonal boss
    for h,w in ((.58,1.19),(.96,.96),(1.19,.58)):
        if top:box(c,x,y,z,size*w,depth,size*h,echo=echo)
        elif side:box(c,x,y,z,depth,size*h,size*w,echo=echo)
        else:box(c,x,y,z,size*w,size*h,depth,echo=echo)
def metalFace(chariot):
    a='w' if chariot else 'n'
    # angular dark line around luminous eyes
    for s in sides:
        box('k0',s*6,.3,13.75,10,5.1,2.9,14*s,yaw=-s*18)
        if chariot:
            dash('w1',s*6,.1,15.28,7.2,3.1,16*s)
            dash('g4',s*5.4,.22,15.65,4,2.1,13*s)
            dash('w5',s*5.25,.38,16,1.7,2)
            box('w2',s*10,-4,10,4,9,5,-25*s,yaw=-s*28)
            box('w4',s*7,-5,14.8,11,2,2,s*31)
            box('w1',s*5,8.2,13.2,4,17.5,3,-s*28,15)
            box('w4',s*4.3,8.2,14.65,1.7,16,1,-s*28,15)
            box('w3',s*6,3.6,14.7,11.2,1.9,2,12*s)
            box('w2',s*12.4,6,5.7,4,16,6,-s*7,9)
            box('w4',s*13.5,6,7.4,1.45,13,2,-s*7,9)
        else:
            for j in range(5):
                box('g3' if j%2 else 'g4',s*(3.02+1.57*j),-.37+j*.3,16.16-j*.09,1.2,2.9,1,-12*s)
            box('w0',s*6,5,13.9,13,3,1.85,s*32,yaw=-s*21)
            box('m5',s*6,5.6,14.7,13,1.88,1.3,s*32,yaw=-s*21)
            box('m3',s*11,-5,10,2.4,12,2.4,-s*25,yaw=-s*28)
            dash('n4',s*9,8.6,11.5,2,4.6,-s*35)
        disc('w0' if chariot else 'e0',s*14,-.35,0,7,3,side=s)
        disc('w3' if chariot else 'm4',s*15.3,-.35,0,5,2,side=s)
        box(a+'2',s*7,4,-12.5,6,14,2,-s*22,yaw=s*32)
        box(a+'4',s*8,5,-13,1.6,10,2,-s*22,yaw=s*32)
    if chariot:
        bevel('w2',0,9,0,26,11,23,4)
        bevel('w3',0,13,0,21,6,20,3)
        box('w4',-3,15.4,1,8,2,11)
        box('w0',0,8,0,4,16,29,0,12)
        box('w4',0,8,0,1.6,16.8,29.8,0,12)
        box('e4',0,4,16,3.1,3.1,1.8,45)
        dash('b5',-.44,4.4,17,1.6,1.7)
        panel('k1',0,-8.4,13.7,16.8,10,4,e=3)
        for j in range(-3,4):
            box('w3',j*2.5,-8.4,15.9,1.5,10-abs(j)*1.4,1.4,3*j)
            dash('w5',j*2.5-.21,-7.8,16.7,.68,6.2-abs(j),3*j)
        box('w4',0,-1.5,15.6,2,7,1.8)
        for f in sides:box('w2',0,-10,11*f,22,3,5)
    else:
        disc('m3',0,14.7,0,15,2.4,top=True)
        disc('m5',0,16,0,13.8,1.4,top=True)
        disc('n0',0,16.7,0,9,1.5,top=True)
        box('m3',0,9,13.1,3.4,15,2.7,0,16)
        box('m5',-.4,9,14.4,1.55,15,1,0,16)
        panel('m5',0,2,16,9.5,4.6,2)
        dash('m2',0,.58,17,3.75,.7)
        panel('k0',0,-8.3,13.8,10.7,14.7,5,e=3)
        panel('m3',0,-8.1,15.7,8.4,13.6,3,e=2)
        panel('m5',0,-8.2,17.2,6.7,10.4,1.6,e=1.4)
        dash('w5',-1,-7.4,18,2,6.8)
        for s in sides:
            box('n4',s*11.8,6.8,8.5,4.8,1.6,1.8,26*s,yaw=-s*55)
            box('n3',s*10.6,9,9.6,1.5,5,1.2,-s*31,yaw=-s*55)
            dash('n4',s*4.4,8.6,14.27,3.8,1.4,-s*42)
            box('n1',s*12.5,-6,-8.1,1.2,7,6,11*s,yaw=s*28)
        box('m4',0,0,-14.1,2,28,1.9)
        for i in range(3):dash('n3',0,3-4*i,-15.35,7-i,1.3,28)
def warrior(star):
    a='p' if star else 'm'
    group('Torso')
    for s in sides:
        # Painted stepped pectorals and obliques are flush with the block.
        panel(a+'1',11*s,11,12.3,21,15,.9,8*s,2.4)
        panel(a+'3' if star else 'g3',11*s,12,12.99,20,13,1,8*s,2.1)
        dash(a+'4' if star else 'g4',s*10,14,13.7,13,3,8*s)
        dash(a+'5' if star else 'g5',s*7,14.5,14,4.8,1.6,8*s)
        dash(a+'2' if star else 'g2',s*11,7.6,13.66,12,1.5,8*s)
        for i in range(3):
            y=1-i*5.85
            panel(a+'3' if star else 'g3',s*5,y,12.6,8.9,5.6,1.7,4*s,1)
            dash(a+'4' if star else 'g4',s*4.5,y+1,13.67,4.8,1.36,4*s)
            dash(a+'1',s*(17-i),y+1,12.36,11,3.24,32*s)
            dash(a+'3',s*(10-i),y,-12.4,13-i,3.6,23*s)
        panel(a+'3',11*s,12,-12.41,18,13,.9,-18*s,3)
        dash(a+'4',s*11,14.5,-13,11,2,-18*s)
        dash(a+'1',s*18,-5,-12.41,4,19,-18*s)
        if star:
            dash('g3',s*12,-6,13.42,1.54,18,-10*s)
            dash('g4',s*17,9,14,1.6,13,-30*s)
            dash('g3',s*14,3,-12.99,1.24,26,-24*s)
        else:
            # Segmented oxygen hoses, continuous over each shoulder.
            for i,(u,y,z,angle) in enumerate([(13,14,-15,0),(16,21,-13,-35),(18,25,-8,-65),(18.5,26,-2,-90),(18.5,26,5,-98),(18,24,11,-124),(17,19,15,-159),(16,13,16,0),(15,7,16,0),(13,1.5,15.9,0),(11,-4,15.5,0),(9,-9,15,0),(7,-14,14.5,0)]):
                d=9.8-max(0,i-5)*.45
                ang=-s*(12 if i<9 else 19)
                box('g0',s*u,y,z,d,7,d-.7,ang,angle)
                box('g3',s*u,y+.24,z,d+.3,5.1,d,ang,angle)
                if i>=6:dash('g5',s*u-1,y+1,z+d*.5+.15,d*.62,1.5,ang)
            bevel('m0',s*10,1,-14,13,31,11,2)
            bevel('g2',s*10,1,-16,11,29,10,2)
            box('g4',s*11.6,3,-21,4,20,1.25)
            for y in (-10,12):box('g1',s*10,y,-16,13,3,11)
    box('k1' if star else 'g0',0,-20,0,48.6,8.5,24.7)
    box('g2',0,-17.5,0,49.2,5,25.5)
    box('g4',0,-16.5,0,49.6,2,26.3)
    for s in sides:
        disc('g1',18*s,-18,12.7,9,4)
        disc('g4',18*s,-17.3,15,7,2)
        dash('g5',18*s-1,-16,16.15,4,1.5)
    if star:
        bevel('r1',0,20.2,1,35,9.4,28,4)
        box('r3',0,21,14.3,32,6,5,9)
        box('r2',-2,19,15.3,23,4.3,5,-11)
        dash('r4',1,22.6,17.1,24,1.45,9)
        box('r3',-3,21.6,-13,29,6,4,-9)
        group('Scarf')
        for i in range(4):
            box('r'+str(3-i%2),-11-i*3,21+i*.8,-12-i*5,9-i,3.7,8,8,9,30)
        group('Sash')
        box('w4',0,-18,14,28,6,4,-5)
        box('w5',0,-18.2,16,21,2.3,1,6)
        for s in sides:
            for j in range(4):
                x=(6+3*j)*s;y=-21-4.3*j
                box('w'+str(3+j%2),x,y,15+j*1.22,13-j*1.5,7,3,-s*(25+j*3),-10)
                dash('w5',x-s*2,y,16.7+j*1.22,2.4,6,-s*(25+j*3))
            for j in range(3):
                box('w'+str(2+j%2),s*(6+3*j),-20-6*j,-14-j*3,15-2*j,9,4,-s*16,23)
    else:
        heart(0,-18,17,1.59)
def veins(w,y,h,z=1,side=0):
    # Irregular branching emerald facets. Lighter edges interrupt the dark pattern.
    def mark(c,x,v,len,width,angle,d):
        if side:box(c,d*side,v,x,.51,len,width,pitch=angle)
        else:dash(c,x,v,d*z,width,len,angle)
    for j in range(round(w*h/96)):
        x=rng.uniform(-w*.37,w*.37); v=y+rng.uniform(-h*.33,h*.33)
        a=rng.choice([42,-37,18,-67,80])
        mark('n0' if j%2==0 else 'n1',x,v,8,5.9,a,12.31+.13*(j%2))
        mark('n3',x,v,6,2.5,a,12.68)
        offset=1 if j%2 else -1
        for u,r in enumerate([a+offset*54,a-offset*17]):
            l=5.4
            x1= -l*sin(radians(r));y1=l*cos(radians(r))
            mark('n4' if u==0 else 'n5',x+x1*.5,v+y1*.5,l+.36,1.32-u*.41,r,12.97+.17*u)
            x+=x1;v+=y1
def greenTorso():
    group('Torso')
    for f in sides:
        veins(42,3,30,f)
        for s in sides:
            for j in (0,1):
                u=13+8*j
                # Paired ceramic collar rails, converging at the breast clasp.
                if f>0:
                    box('e0',s*u,24,0,8,8,29,-s*18)
                    box('m4',s*u,25,0,7.6,7.62,30,-s*18)
                    box('m5',s*u,28,0,5,3.8,26,-s*18)
                ang=-s*(26+13*j)
                box('e0',s*(9+4*j),16,14.2*f,8,25+j*2,5,ang)
                box('m4',s*(9+4*j),16,15.6*f,7,25+j*2,5,ang)
                box('m5',s*(9+4*j),16,18*f,4.2,24+j*2,1.5,ang)
        box('m3',0,6,17*f,15,15,4.4,45)
        box('m5',0,6.6,19*f,14,14,2,45)
        for i in range(2):dash('m3',0,6-i*2,20.23*f,9-3*i,1.03)
        box('m5',0,-12,13*f,5.4,18,2.6)
        for s in sides:
            dash('m5',s*17,-7,13.22*f,11,1.6,-s*17)
    for j,c in enumerate(['e0','m4','n0','n3','m2','m5']):
        disc(c,0,-8,14+j*.95,[14,13,11,10,6.8,5][j],2)
    box('m3',0,-20,0,49,6,26)
    for s in sides:
        for f in sides:box('m5',s*12,-19,14*f,25,5,2,-s*-12)
    panel('m5',0,-22,15,14,11,3,e=3)
def knightTorso():
    group('Torso')
    box('w1',0,21,0,33,6,27)
    box('w3',0,22,0,31,5,27.7)
    for f in sides:
        for s in sides:
            box('w3',s*11,20,14*f,23,2.3,1.67,s*13)
            panel('k0',s*11,10,12.83*f,22,21,2,14*s,4)
            panel('w2',s*11,10,14*f,21,20,2.33,14*s,4)
            panel('w3',s*10,11,15*f,17,18,1.76,14*s,3)
            dash('w4',s*8,12,16.21*f,10,14,14*s)
            dash('w5',s*6,14,16.62*f,2.4,8,14*s)
            dash('w3',s*17.5,-4,12.47*f,2,16,-s*35)
            for i in range(3):
                y=-.3-i*5
                box('k0',s*6,y,14*f,12,5.5,2,-s*14)
                box('w2',s*6,y,15*f,11,4,1.55,-s*14)
                dash('w4',s*4.5,y+.5,15.9*f,6.7,3,-s*14)
            for j in (0,1):box(['w1','w4'][j],s*11,-20+j*1.4,14*f,25,5-j*2,3+j,18*s)
        box('w4',0,-4,16*f,1.7,22,1)
    box('w2',0,-14,0,48.5,2.6,27)
    box('w4',0,-13.2,0,48.8,1,27.5)
def shoulder(s,star):
    if star:
        for j,(x,y,w,h) in enumerate([(0,18,27,14),(-1,20,26,13),(-2,24,23,9)]):
            box(['g0','g3','g4'][j],s*x,y,0,w,h,28-2*j,-s*14)
        for f in sides:
            box('g3',-.55*s,19.4,14.1*f,25,12,1,-s*14)
            for x,y,w,h in [(-.5,3.8,18,1.36),(8,.5,1.4,7),(-.4,-2.6,17.9,1.4),(-8.7,-1.8,1.5,3),(-4,-.6,10.4,1.24)]:
                box('g1',s*(x*.97+y*.242-.55),19.4+y*.97-x*.242,14.8*f,w,h,.55,-s*14)
            box('g5',-1*s,25,14.6*f,19,1.6,.8,-s*14)
        box('g2',s*12,19,0,4,11,21,-s*14)
        for i in sides:box('g4',s*14,18,i*7.5,1.3,9,1.8,-s*14)
    else:
        box('g1',0,16,0,25,15,25)
        box('g3',0,17,0,26,13,26)
        bevel('g4',0,23,0,24,7,25,3)
        bevel('g5',-1,26,2,15,3,16,2)
        for z in sides:
            dash('g2',0,12,13.21*z,20,2.5)
            dash('g4',-1,19,13.3*z,16,4)
            dash('g5',-3.5,20,13.6*z,5,1.66)
        box('g4',s*13,17,.5,1.2,7.3,11)
        box('g2',s*12,13,.5,2.5,2,15)
def warriorArm(s,star):
    a='p' if star else 'm'
    shoulder(s,star)
    for f in sides:
        dash(a+'1',s*7,5,12.36*f,3,11,-s*24)
        dash(a+'3',-s,6,12.44*f,11,8,14*s)
        dash(a+'4',-s*2,7,12.8*f,6,2,14*s)
    box(a+'3',s*12,5,0,1,8,13)
    box(a+'4',s*12.6,7,-2,.58,2,6)
    glove='e' if star else 'g'
    box(glove+'1',0,-8,0,24.7,16,24.7,echo=1)
    box(glove+('2' if star else '3'),0,-7,0,25.2,13,25.2)
    for i in range(3):
        box(glove+'0',0,-1.5-i*5,0,26.1,2,26.1,s*3)
        box(glove+('3' if star else '4'),0,-.5-i*5,0,26.4,1.32,26.4,s*3)
    box('g4',0,-15,0,26,2.21,26,echo=1)
    fist='e' if star else 'm'
    box(fist+'1',0,-20.5,0,24.7,9.6,24.7,echo=1)
    for i in range(4):
        x=i*5.4-8.1
        box(fist+'2',x,-21,11,4.94,8,5)
        box('g2',x,-21,13,4.15,4.3,2.85)
        dash('g5',x-.6,-20.45,14.65,2.33,2.12)
        box('g2',x,-25.5,7,4.56,2,6,echo=1)
        box('g4',x,-26.4,7,3.7,1.1,4.35)
        box(fist+'3',x,-25.24,-2,4.7,1.7,10)
    box(fist+'2',-s*11,-19,6,5,9,9,-s*11)
def greenArm(s):
    # Pattern wraps past the shoulder so the back of a raised arm reads as emerald.
    box('n1',0,24.11,0,20,.58,20)
    box('n3',1,24.45,0,13,.55,12,yaw=23)
    box('n4',-2,24.8,2,7,.48,2,yaw=-16)
    box('m4',s*9,24.51,0,3,.58,21)
    for f in sides:
        dash('n3',-4,20.7,f*12.39,10,4,13*s)
        dash('n4',-6,21.6,f*12.75,5.5,1.4,13*s)

    for f in sides:
        veins(21,8,13,f)
        box('m2',0,-9,11*f,17,19,4)
        box('m5',0,-9,12*f,13,18,4)
        dash('m4',-3,-9,14.33*f,3,14)
    veins(21,0,23,side=s)
    box('m3',0,16,0,25.1,5,25.1)
    box('m5',0,17,0,25.7,3.5,25.7)
    box('m4',0,-16,0,25,5,25,echo=1)
    box('m2',0,-20,0,24.7,9.4,24.7,echo=1)
    box('m5',s*12.61,-9,0,1.2,17,9)
    for j,c in enumerate(['e0','m4','m2','n3','m5']):
        disc(c,s*(13+j),-14,0,[11,10,8,6,3][j],2,side=s)
    for i in range(4):
        x=i*5.5-8.25
        box('m4',x,-22,8,4.6,7,10)
        box('m5',x,-25,2.5,4.6,2,8,echo=1)
        dash('m1',x,-22.4,13.1,4.7,1)
def sword():
    # Guard is just below the knuckles. Tip sits 78 cells from the limb pivot.
    box('k1',0,-23,0,3.5,16,3.5)
    for y,c,d,h in [(-26.5,'w0',17,2),(-28,'w4',16,2),(-30,'w2',14,3),(-32,'w3',11,2),(-33.6,'w4',7,1.6),(-35,'w0',4.3,2)]:
        disc(c,0,y,0,d,h,top=True,echo=int(y==-28))
    box('w3',0,-56.5,0,1.63,43,1.62,echo=1)
    box('w5',-.36,-56.5,.27,1,43,1.55,echo=1)
    box('w5',-.48,-49,.99,.6,27,.48)
    for s in sides:box('w5',s*4,-30,4,2.4,4,2.65,34*s)
def knightArm(s):
    for i in range(7):
        y=9-i*4
        box('w0',0,y,0,24.7,3.3,24.7)
        for f in sides:dash('w1',-s*3,y+.3,12.7*f,10,2.4)
    for i,c in enumerate(('w0','w2','w4')):
        box(c,0,-3+1.2*i,0,26.5-i*.24,2.64,26.5-i*.24)
    # Long side lames and spiked wheel pauldrons.
    box('w0',s*14,9,0,6,31,18,s*9)
    box('w2',s*16,9,0,4,30,16,s*9)
    box('w4',s*17.7,10,0,1.35,26,10,s*9)
    for f in sides:
        for j,c in enumerate(['k0','w2','w4','w0','w2','w4']):
            disc(c,s*2,18,(11.8+j*.78)*f,[19.5,18,16,12.6,10,8][j],2.6)
        dash('w5',s*2-2,20,17.3*f,3,4,-28)
    bevel('w1',s*2,19,0,22,19,27,3)
    for i in range(4):
        a=radians(-26+i*37)
        for j,c in enumerate(['w0','w2','w4']):
            u=12+j*3.25
            box(c,s*(2+sin(a)*u),18+cos(a)*u,0,7-j*2.8,6.3,7-j*2.8,-s*math.degrees(a))
    box('w2',0,-19.8,0,24.7,9.2,24.7,echo=1)
    box('w4',0,-16,0,25.7,3,25.7,echo=1)
    disc('w4',13*s,-20,1,7,2,side=s)
    disc('e3',14*s,-20,1,3,1,side=s)
    for i in range(4):
        x=i*5.44-8.16
        box('w3',x,-21.76,10,4.7,6.8,6)
        box('w4',x,-24.5,4,4.7,2,9,echo=1)
    if s<0:sword()
def leg(s,index):
    star,world,green,silver=(index==i for i in range(4))
    a=['p','g','n','w'][index];b=['e','g','m','w'][index]
    for f in sides:
        if green:
            veins(20,12,19,f)
            dash('n4',0,15,13.46*f,7,1.32,-s*27)
            dash('n3',s*3,11,13.37*f,2.75,7,-s*9)
        else:
            panel(a+'3',0,13,12.46*f,18,18,.82,-s*9,4)
            dash(a+'4',-s*3,14,13.05*f,4,13,-s*9)
            dash(a+'1',s*8,11,12.91*f,2.3,15,-s*9)
            dash('g4' if star else a+'5',-s*6,14,13.52*f,1.12,11,-s*9)
        if green:box('m5',s*9,11,12.72*f,6,26,1.9,-s*12)
    if green:veins(20,12,19,side=s)
    else:box(a+'3',s*12.12,14,0,1,14,14)
    box(b+'1',0,-12,0,24.35,23,24.7)
    box(b+('4' if green else '2'),0,-12.25,0,24.49,21,25.1)
    for f in sides:
        dash(b+('5' if green else '3'),0,-10,13*f,14,15)
        dash(b+('3' if green else '4'),-3,-10,13.39*f,3,14)
        if green:dash('n2',0,-10,13.65*f,2,14)
    if star or world:
        for j in range(3 if star else 4):
            box(b+'1',0,-5-4*j,0,24.65,2.5,26.1)
            box(b+('3' if star else '4'),0,-4-4*j,0,24.8,1.45,26.6)
    else:
        box(b+'4',s*12.4,-11,0,1.2,15,10)
        disc('w1' if silver else 'e0',s*12.6,1,0,11.4,2.6,side=s)
        disc(b+'4',s*14,1,0,8,2,side=s)
    if world:heart(0,1,14.7,1.77)
    else:
        k='g' if star else b
        for j,c in enumerate([k+'0',k+'3',k+'4']):
            disc(c,0,1,13.22+j*1.27,13.1-j*1.66,2.7)
        dash(k+'5',-2,3,17.24,4.6,2.3,19)
    box(b+'0',0,-23,2,24.6,3.3,30)
    box(b+'1',0,-24.75,2,19.8,.66,24)
    for tread in (-5,2,9):
        box(b+'2',0,-25.17,tread,16,.55,3.4)
    box(b+('4' if green else '3'),0,-20.4,9,23.88,4.42,16)
    dash(b+'5',-3,-20,17.15,12,1.4)
import random
rng=random.Random(719)
for i,name in enumerate(['Star Platinum','The World','Hierophant Green','Silver Chariot']):
    start(name)
    bases[name]={'Head':['b3','m3','n2','w1'][i],'Torso':['p2','m2','n2','k1'][i]}
    group('Head',0,36)
    if i<2:
        face(i==0)
        for bone in ('Head','Hair'):
            for row in data[model].get(bone,[]):
                for j in [1,2,3,4,5,6]:row[j]*=1.36 if j not in (2,5) else 1.21
                if bone=='Head' and row[3]<-10: row[3]-=1.63
    else:metalFace(i==3)
    if i<2:warrior(i==0)
    elif i==2:greenTorso()
    else:knightTorso()
    for s in sides:
        limb='Left ' if s==1 else 'Right '
        group(limb+'Arm',s*36,0)
        bases[name][part]=['p2','m2','n2','k1'][i]
        if i<2:warriorArm(s,i==0)
        elif i==2:greenArm(s)
        else:knightArm(s)
        group(limb+'Leg',s*12,-48)
        bases[name][part]=['p2','g2','n2','w1'][i]
        leg(s,i)

# King Crimson. Keep the silhouette on the R6 blocks. The lattice is cut at
# each face boundary so neither the stripes nor their shadows bridge a joint.
def lattice(width,lo,hi,phase,step=24,pitch=1.32,depth=13.1,stroke=1.63):
    for sign in sides:
        m=sign*pitch
        for n in range(-4,5):
            b=phase+n*step*pitch
            x1,x2=sorted(((lo-b)/m,(hi-b)/m))
            x1=max(-width/2,x1)
            x2=min(width/2,x2)
            if x2-x1<.7:continue
            x=(x1+x2)/2
            y=x*m+b
            angle=math.degrees(math.atan(m))
            length=(x2-x1)*math.hypot(1,m)
            for f in sides:
                box('i5',x,y,f*depth,length,stroke,.68,angle)
    # The edge of the side panel continues the same diamond as the front.
    for sign in sides:
        m=sign*pitch
        for n in range(-4,5):
            b=phase+(n*step+width/2+12)*pitch
            z1,z2=sorted(((lo-b)/m,(hi-b)/m))
            z1=max(-12,z1);z2=min(12,z2)
            if z2-z1<.7:continue
            z=(z1+z2)/2
            for f in sides:
                box('i4',f*(width/2+.64),m*z+b,z,.73,(z2-z1)*math.hypot(1,m),stroke,pitch=90-math.degrees(math.atan(m)))

def crimsonHead():
    group('Head',0,36)
    # Curved red cowl. The silver lattice wraps from the temples to the nape.
    # Chords tangent to the native rounded head keep the pattern connected.
    for j in range(12):
        theta=45+(j+.5)*22.5
        t=radians(theta)
        start=11.9*(1-abs(j%4-2)/2)
        end=11.9*(1-abs((j+1)%4-2)/2)
        chord=2*15.55*math.tan(pi/16)
        for sign in sides:
            angle=math.degrees(math.atan2(sign*(end-start),chord))
            box('i5',15.55*sin(t),sign*(start+end)*.5,15.55*cos(t),
                math.hypot(end-start,chord)+.58,1.58,1.36,angle,yaw=theta)
    for a in (-45,45):box('i4',0,14.84,0,20,1.2,1.6,yaw=a)
    # Face, open jaw and under-eye ink
    panel('k0',0,-4.1,12.5,24,21.8,5.8,e=4)
    panel('i3',0,-4.5,13.3,22.9,20.9,5,e=4)
    panel('i4',0,-4.8,14.6,18.9,19.2,3.8,e=3.1)
    for s in sides:
        box('i5',s*8.61,-5.6,16.28,2.3,12,1,-s*15)
        dash('i2',s*5.3,-3.25,16.92,3.1,1.18,s*27)
        dash('k1',s*3.69,-2.26,17,3.4,1.35,-s*48)
        box('k0',s*6.45,.67,16,9.6,5.92,2.04,s*19)
        panel('n0',s*6.93,.8,17.3,6.5,6.43,1.11,e=1.33)
        panel('a3',s*6.94,.75,18.06,5.19,5.18,.79,e=1.02)
        dash('a5',s*6.82,.28,18.62,3.9,2.66)
        dash('k0',s*6.79,.7,19,2.05,2.94)
        dash('w5',s*6.73-.83,1.69,19.34,1.25,1.24)
        dash('k0',s*4.78,2.1,19.41,9.6,1.86,34*s)
        box('c3',s*10.86,5.6,11.62,5.1,9,4,s*15,yaw=s*26)
        dash('i5',s*10.95,6.28,14.49,5.9,1.5,s*48)
    box('i3',0,-3.31,16.97,2.46,3.28,1.9)
    dash('i5',-.5,-3.52,18,1.26,2.21)
    panel('k0',0,-7.61,16.67,9.4,4.41,1.6,e=1.52)
    for s in sides:
        dash('i5',s*1.94,-6.93,17.65,3.91,1.21,-s*11)
    dash('i5',0,-8.46,17.73,6.8,.84)
    box('k1',0,-11.2,16.68,2.6,2.6,.7,45)
    # Epitaph has its own raised bezel, inset gem, pupils and grimace.
    panel('k0',0,9.6,12.14,18.8,15.2,8,e=3)
    panel('i1',0,10.4,14.7,16.6,14.4,5.6,e=3)
    box('k0',0,5.7,16.56,10.8,10.8,2.15,45)
    panel('f2',0,10.87,17.42,13.9,13.83,2.48,e=2.74)
    panel('f4',0,11.18,18.13,12.29,12.5,2.06,e=2.63)
    panel('f3',0,6.2,18.12,8.9,6.76,2.55,e=2.18)
    dash('f5',-1.7,15.01,19.34,4.51,1.4,9)
    dash('k1',0,12.82,19.5,2.2,2.2,45)
    for s in sides:
        dash('k0',s*3.43,10.42,19.63,4.71,2.94,s*20)
        dash('a4',s*3.67,10.19,20.05,2.51,2.17)
        dash('k0',s*3.61,10.26,20.43,.86,1.46)
        dash('f1',s*3.02,8.03,19.75,1.06,2.04,-s*24)
    dash('k0',0,6.9,19.71,4.56,1.94)
    dash('i5',0,7.17,20.04,3.2,.83)
    dash('f0',0,4.49,19.7,1.21,1.21,45)

def crimsonChest():
    group('Torso')
    for f in sides:
        for s in sides:
            panel('c1',s*11.9,10,12.14*f,22.6,16,1.03,6*s,3)
            panel('c3',s*11.87,11,12.41*f,21.6,14,.97,6*s,3)
            dash('c4',s*12.2,14,13.02*f,15,3.72,7*s)
            dash('c5',s*11.1,15.05,13.36*f,7.48,1.42,7*s)
            dash('c1',s*14.73,-.55,12.42*f,15.9,4.3,20*s)
            dash('c3',s*14.1,-1.04,12.78*f,10.6,3.52,20*s)
            box('i2',s*20,-11.63,11.45*f,7,14.9,4,5*s)
            box('i4',s*19.56,-10.8,13.5*f,5.13,11.81,1,5*s)
        for j in range(3):
            w=35-3*j
            y=-5.6-j*6.32
            for s in sides:
                box('i1',s*(w/4),y,13*f,w*.52,7.36,3.26,10*s)
                box('i3',s*(w/4),y+.71,14.42*f,w*.51,6,2.37,10*s)
                box('i4',s*(w/4-.48),y+1.39,15.61*f,w*.47,3.93,1.07,10*s)
            dash('i5',-4.1,y+.88,16.33*f,6.45,2.56,10)
    lattice(48,-4,22,21.3,24,1.055,13.84,1.79)
    # Raised graphite gorget and shell-shaped hip armour.
    box('i0',0,21.93,0,35.6,6.75,26.6)
    box('i2',0,22.88,0,35.92,4.36,27.5)
    box('i3',0,24.34,0,36.41,1.61,28.64)
    box('i1',0,-21.45,0,48.8,6.17,25.8)
    for s in sides:
        box('i3',s*24.1,-10.93,0,1.79,15.16,24.52)
        box('i4',s*24.87,-9.95,0,.91,12.16,13.5)
        for f in sides:
            box('i0',s*11.84,-21.62,14.6*f,24.8,6.16,4.31,12*s)
            box('i2',s*11.84,-20.4,15.4*f,24.67,5.78,4.12,12*s)
            dash('i3',s*11.96,-19.43,17.59*f,23.67,2,12*s)
            box('i4',s*15.35,21,12.9*f,7.4,10.94,3.6,21*s)
            dash('i5',s*16,22,14.96*f,3.8,8.8,21*s)

def crimsonArm(s):
    group('Left Arm' if s>0 else 'Right Arm',s*36,0)
    for f in sides:
        for y in (7,-9):
            panel('c3',0,y,f*12.28,19,11,.86,9*s,2)
            dash('c4',-3,y+1,f*12.91,8.4,3.4,13*s)
        box('c4',s*12.31,6,f*3.5,.64,8,6)
    lattice(24,-16.9,17,-1.6,24,1.19,13.23)
    # Domed pearl shoulder shells over dark armholes.
    for j,c in enumerate(('i0','i2','i4')):
        bevel(c,.62*s,17.76+j*2,0,28.8-j,12.38,29.4-j*.51,2.6,r=-s*13)
    bevel('i5',-.7*s,25.91,0,20.4,5.14,23.22,3.5,r=-s*13)
    for f in sides:
        panel('i2',s*.3,18.83,13.78*f,25,11.4,1.62,-s*13,2.42)
        panel('i4',s*.1,20.8,14.57*f,24.2,10.85,1.38,-s*13,2.28)
        dash('i5',-s*3.9,23.24,15.44*f,13.7,2.23,-13*s)
        dash('i3',3*s,18.6,15.44*f,12.43,2.21,-s*12)
    box('i4',s*13.7,17.6,0,3.42,11.8,22.2,-s*9)
    box('i5',s*15.3,18.71,-2,.83,7.46,12,-s*9)
    for f in sides:
        box('i3',s*12.75,14.87,9*f,2.57,7.3,3.7,12*s)
        box('i4',s*11.67,16.5,12*f,4.3,8,2.4,-14*s)
    box('i5',s*7.2,23.86,0,10.62,4.13,22.27,-s*22)
    # Diamond elbow cap, tapered gauntlet, four bright green finger studs.
    box('i0',s*12.83,-1,0,2.78,12.3,12.3,pitch=45)
    box('i2',s*14,-1,0,1.59,10.61,10.61,pitch=45)
    box('i3',s*14.93,.32,0,1.15,6.94,6.94,pitch=45)
    box('c3',0,-7,0,24.18,14.5,24.18,echo=1)
    box('i0',0,-15.94,0,25.6,4.5,26.7,echo=1)
    box('i2',0,-15.45,0,25.94,2.58,27.1)
    box('i3',0,-20.9,0,24.7,9.05,25,echo=1)
    for f in sides:
        box('i0',0,-15.15,13.57*f,10.46,10.46,2.35,45)
        box('i2',0,-14.68,14.61*f,8.49,8.49,1.56,45)
        dash('i3',-1.29,-13.86,15.53*f,4.67,4.67,45)
    for i in range(4):
        x=(i-1.5)*5.42
        box('i4',x,-21.76,9,4.82,7.62,9.34)
        box('i4',x,-25.51,2.23,4.59,2.34,17.32)
        box('i5',x,-26.53,2.25,4.06,.76,9.2)
        box('i2',x,-26.76,-3.36,4.42,.62,1.18)
        box('i1',x,-26.56,6.82,3.81,1.21,4.81)
        box('n0',x,-21.43,13.94,3.61,3.61,1.83,45)
        box('a2',x,-21.16,14.75,2.88,2.88,1.41,45)
        dash('a4',x-.34,-20.7,15.61,1.63,1.37,45)
        box('a2',x,-27.23,6.82,2.86,1.14,3.2,echo=1)
        box('a4',x-.69,-27.8,7.16,1.18,.46,1.76)
    box('i4',-s*11.36,-19.42,6.1,4.06,9.74,10,-s*13)

def crimsonLeg(s):
    group('Left Leg' if s>0 else 'Right Leg',s*12,-48)
    box('i1',0,20.53,0,24.2,7.54,24.6)
    for f in sides:
        box('i2',0,19.93,12.41*f,23.19,5.38,1.6,-14*s)
        dash('i3',-5,20.68,13.5*f,5.22,3.56,-14*s)
        panel('c3',0,8.7,12.17*f,20.51,14.7,1,9*s,3)
        dash('c4',-3,10.63,12.81*f,7,9,9*s)
        dash('c4',-3,-10.4,12.78*f,6.4,10.21,-12*s)
        dash('c1',7,-9,12.52*f,4.87,12.31,15*s)
    box('c3',12.23*s,8.36,0,.83,13.27,17)
    box('c4',12.4*s,-9.03,0,.83,12.16,9)
    lattice(24,-18.5,17,0,24,1.17,13.25,1.8)
    for j,c in enumerate(('i0','i1','i2')):
        w=11-j*1.62
        box(c,0,j*.43,13.94+j*1.34,w,w,2.13,45)
    dash('i3',-1.28,2.3,17.87,4.1,4.16,45)
    box('i0',0,-19.27,0,24.49,6.75,25.78)
    box('i4',0,-21.42,2.15,24.69,5.71,29.67)
    box('i5',0,-21.2,13.19,22.42,4.71,8.86)
    box('a1',0,-24.2,2.3,24.58,1.81,30.51)
    box('a0',0,-25.22,2.4,19.67,.83,24.82)
    for z in (-5,0,5,10):box('a1',0,-25.75,z,16.62,.58,3.44)
    box('a3',0,-24.18,17.59,22.42,1.32,.73)
    panel('i1',0,-17.1,14.4,8.65,9.32,2.8,e=2)
    panel('a2',0,-17,15.99,6.4,7.56,1.44,e=1.8)
    dash('a4',-1,-15.94,16.94,2.61,3.22,26)

def kingCrimson():
    start('King Crimson')
    bases[model]={key:'c2' for key in ('Head','Torso','Left Arm','Right Arm','Left Leg','Right Leg')}
    crimsonHead()
    crimsonChest()
    for s in sides:
        crimsonArm(s)
        crimsonLeg(s)
kingCrimson()

# Candy enamel over a rose undersuit. Hearts and the corrugated hoses are
# attached to individual R6 bones, including the insides of the gauntlets.
def jewel(x,y,z,k,steel=False):
    ramp='i' if steel else 'd'
    for s in sides:
        box('d0',x+s*2.1*k,y,z,6.5*k,9*k,2*k,-39*s)
        box(ramp+'2',x+s*2.1*k,y,z+k,5.7*k,8*k,1.6*k,-39*s)
        box(ramp+'4',x+s*2.1*k,y+.55*k,z+k*1.65,5*k,7.35*k,1.4*k,-39*s)
    box(ramp+'3',x,y-2.1*k,z+k*2.14,4.23*k,4.23*k,k,45)
    dash('d5',x-2.65*k,y+2*k,z+2.65*k,2.25*k,1.38*k,24)
def spike(x,y,z,k,ang):
    for i in range(4):
        w=(7.4-1.83*i)*k
        box(['d0','i2','i3','i4'][i],x-2.38*i*k*sin(radians(ang)),y+2.38*i*k*cos(radians(ang)),z,w,3*k,w,ang)
def crazy():
    start('Crazy Diamond')
    bases[model]={key:'q2' for key in ('Head','Torso','Left Arm','Right Arm','Left Leg','Right Leg')}
    bases[model]['Head']='d1'
    group('Head',0,36)
    bevel('d1',0,7,0,32,19,32,5)
    bevel('d3',0,10,0,33,16,33,5)
    bevel('d4',0,16,0,29,7,30,5)
    bevel('d5',0,19,0,22,3,22,4)
    panel('k0',0,-.4,15.1,28,12,3,e=3)
    panel('q1',0,-9,14.1,17,12,4.5,e=2)
    panel('q4',0,-8,16.5,13,10,1.4,e=2)
    dash('q1',0,-9,17.42,7,1.3)
    dash('q2',0,-10,17.6,4,1.1)
    for s in sides:
        box('d2',s*12.5,-6,12,5,18,5,-10*s)
        box('d4',s*11.6,-6,14.8,3.1,17,2,-10*s)
        panel('d2',s*9,5,16.9,10,11,1.8,21*s,2)
        box('d4',s*10,6.2,17.77,8.6,10,1.1,21*s)
        box('d0',s*5.4,.32,17,9.5,5,1.24,18*s)
        dash('d5',s*5.4,-.1,17.9,7,2.45,23*s)
        dash('c3',s*4.75,-.23,18.4,2.72,2.57)
        dash('k0',s*4.75,-.14,18.84,1.21,2.2)
        dash('w5',s*4.18,.45,19.22,.83,.95)
        box('d0',s*5,-4.35,17,10.82,2.6,1.7,16*s)
        for i in range(3):dash('i3',s*5,-3.33-i*.92,18.2,9.2,.46,16*s)
        box('d2',s*15,-1,0,5,9,10)
        box('d4',s*17.6,-1,0,1,6,6)
        box('d4',s*14.3,3,-7,4,15,6,10*s)
        box('d2',s*6,1,-14,9,19,4,-13*s)
        box('d4',s*6,4,-16.1,7,14,1.2,-13*s)
    jewel(0,12,18,1.71)
    box('d3',0,2.5,18.2,2.44,8,2.5)
    jewel(0,-13.5,17,.61)
    group('Torso')
    bevel('d1',0,22,0,40,6,31,4)
    bevel('d4',0,23.5,0,40,4,32,4)
    for s in sides:
        # Two ribbed hoses rise behind the helmet and turn into the shoulder blades.
        for j in (0,1):
            for i in range(9):
                a=pi*i/8
                x=s*(18+4*j+(6+j)*cos(a))
                y=19+(13-4*j)*sin(a)
                box('h1' if i%2 else 'i2',x,y,-14-j*2,5.4,5.8,5,math.degrees(a)*s)
                if i%2==0:box('i3',x,y+.4,-11.6-j*2,2.5,2.5,.6)
        for f in sides:
            z=13*f
            panel('q3',s*11,6,z,22,29,1.6,8*s,4)
            panel('d0',s*11.5,12,14*f,23,20,4,9*s,4)
            panel('d2',s*11.5,12.4,16*f,22,18.5,3,9*s,4)
            panel('d4',s*11.5,14,17.5*f,20,14.3,1.4,9*s,3)
            dash('d5',s*11-2,17,18.55*f,10,2,9*s)
            panel('d2',s*19,-2,14.42*f,11,13,3,29*s,2)
            box('d4',s*19,-.79,16.25*f,9,9,1.5,29*s)
            for i in range(2):
                panel('q3',s*6.4,-6-i*8,13.48*f,11,8,1.8,-8*s,1.3)
                dash('q4',s*6.5,-4.2-i*8,14.6*f,6,1.2,-8*s)
            box('d3',s*12,-18.45,13.9*f,24,5.2,3,12*s)
            dash('d5',s*12,-17,15.8*f,23,1.3,12*s)
    jewel(0,-2,16.8,1.31)
    jewel(0,-19.8,16.8,.91,True)
    jewel(0,-3,-18,1)
    for s in sides:
        group('Left Arm' if s>0 else 'Right Arm',s*36,0)
        bevel('d0',s*1.6,15,0,29,9,30,4,-14*s)
        bevel('d2',s*1,18,0,29.35,9,31,4,-14*s)
        bevel('d4',s,21,0,28,8,29.6,4,-14*s)
        bevel('d5',s,24.6,0,25,5.5,28,4,-14*s)
        spike(4*s,24,4,1.1,-17*s)
        spike(14*s,17,-6,.89,-60*s)
        bevel('h1',0,0,0,26,5,26,3)
        box('i3',s*13,0,0,3.5,7,8)
        for f in sides:
            panel('d2',1*s,7,12.44*f,15,14,2,-12*s,3)
            panel('d4',1*s,8,13.7*f,12.2,12,1.2,-12*s,3)
            panel('d1',s*6,-8,12.4*f,12,14,2,14*s,2)
            panel('d3',s*6,-7.7,13.57*f,10,13,1.58,14*s,2)
            dash('d5',s*6,-7,14.65*f,2,9,14*s)
        box('d3',s*12.6,-8,0,2,14,21)
        bevel('d1',0,-14.4,0,26,5,26,3,echo=1)
        for i in range(-2,3):
            box('d4',i*4.7,-14.6,12.57,3.74,5.2,3)
            box('d3',s*12.6,-14.6,i*4.7,3,5.2,3.75)
        box('q3',0,-20,0,24.3,8.45,24.3,echo=1)
        for i in range(4):
            x=(i-1.5)*5.6
            box('d0',x,-22.21,11,5.5,7.27,5)
            box('d4',x,-23.3,11.8,4.6,5.35,4.36,echo=1)
            box('d2',x,-25,3,4.6,3,14)
        group('Left Leg' if s>0 else 'Right Leg',s*12,-48)
        box('d2',s*12.4,16,0,3,15,18)
        box('d4',s*14,17,0,1.9,11,13)
        for f in sides:
            panel('q3',s*3,13,12.4*f,16,20,1.2,12*s,4)
            panel('d2',-s*6,14,13*f,10,21,2,-14*s,2)
            dash('d4',-s*6,16,14.4*f,7.7,16,-14*s)
            panel('d2',s*6,-9,12.4*f,11,18,2,-9*s,2)
            dash('d4',s*6,-8,13.7*f,8,14,-9*s)
        bevel('i1',0,1.55,0,24.45,6,25,2)
        jewel(0,1.5,14,1.23,True)
        bevel('d3',0,-16,0,24.4,6,26,3)
        spike(s*12,-16,0,.71,-90*s)
        bevel('d1',0,-23,4,24,5.4,34,3)
        bevel('d4',0,-20.8,4,24.26,5.6,35,3)
        dash('d5',-2,-19,21.8,14,1.3)
crazy()

def equipment():
    # Dark articulated undersuit. Keep the stock blade with the same local tip pivot.
    start('Chariot Core')
    bases[model]={k:'k1' for k in bases['Silver Chariot']}
    group('Head',0,36)
    bevel('w0',0,6,0,27,14,27,4)
    bevel('w1',0,11,0,23,8,22,4)
    box('w3',0,14,0,2.5,3,22)
    panel('k0',0,0,14,24,11,4,e=3)
    for s in sides:
        box('w2',s*6,6,14,14,2.4,3,26*s)
        dash('g4',s*6,.4,16.4,7,2.36,11*s)
        dash('w5',s*5.2,.42,16.8,3,2.1)
        box('w2',s*8,-6,13.8,2.13,10,2,-18*s)
        disc('w2',s*14,0,0,6,2,side=s)
        box('w2',s*6,4,-14,2,12,1,s*17)
    for i in range(-2,3):box('w2',i*2.4,-8,15,1.36,7,1)
    box('e4',0,4.6,16,3,3,1.6,45)
    group('Torso')
    for y in range(-19,22,6):
        box('w0',0,y,0,48.4,4.6,24.5)
        for f in sides:
            for s in sides:
                dash('w1',s*10,y,12.62*f,15.3,2.4,11*s)
    for f in sides:
        for s in sides:
            box('w2',s*11,15,13*f,24,2,1,24*s)
            box('w1',s*17,-2,13*f,3,32,1,-s*12)
        disc('w2',0,10,13.7*f,10,2)
        disc('e3',0,10,15*f,7,2)
        dash('b5',0,11,16.32*f,3,3,45)
    box('w2',0,-18,0,48.8,2.16,26)
    for s in sides:
        for arm in [True,False]:
            group(('Left ' if s>0 else 'Right ')+('Arm' if arm else 'Leg'),s*(36 if arm else 12),0 if arm else -48)
            for j in range(8):
                box('w0',0,21-j*5.8,0,24.34,4.8,24.4)
                for f in sides:dash('w1',-4,21.6-j*5.8,12.52*f,7,2)
            box('w2',0,-15,0,24.81,2.2,25.4,echo=1)
            box('w1',0,-20,0,24.64,8.32,25.14,echo=1)
            box('w2',s*12.54,1,0,1.7,8,8,pitch=45)
            if arm:
                for x in (-8,-3,3,8):box('w3',x,-23,9,4.6,4,9)
                if s==-1:sword()
            else:box('w3',0,-22,10,23,5,12)
    start('Props')
    group('Knives')
    # Knife, launch blade and faceted emerald travel along local -Z.
    box('k0',0,0,-5,3.3,3.4,13)
    for z in [-10,-8,-6,-4,-2]:box('g2',0,0,z,3.58,3.65,.83)
    box('g4',0,0,1,11,3,2)
    for j in range(6):
        box('w2',0,0,3+j*3.3,6-j,.98,3.7)
        box('w5',-(6-j)*.24,.23,3+j*3.3,(6-j)*.49,1,3.7)
        box('w4',0,0,3+j*3.3,1.05,1.65,3.7)
    group('Blade')
    for j in range(4):
        box('w2',0,0,-18+12*j,3.8-.63*j,2,12.4)
        box('w5',-.53,.74,-18+12*j,1.2,1.4,12.4)
    box('e4',0,0,-22,5,4,4,45)
    group('Splash')
    for j in range(-3,4):
        d=14-abs(j)*3.2
        box('n3' if j<0 else 'n4',0,0,j*3.4,d,d,3.9,45)
        box('n2',d*.26,-d*.26,j*3.4,d*.56,d*.35,4,45)
        box('n5',-d*.25,d*.27,j*3.4,d*.61,d*.35,4.1,45)
    group('Recall')
    for i in range(-2,3):
        k=10-abs(i)*3
        box('d1',0,0,i*4,k,k,4.2,45)
        box('d4',-k*.21,k*.2,i*4,k*.52,k*.46,4.6,45)
        box('q4',k*.2,-k*.22,i*4,k*.56,k*.5,4.5,45)
    group('Hook')
    box('n1',0,0,0,9,9,11,45)
    box('n4',0,0,3,8,8,8,45)
    for s in sides:
        box('e4',s*5,0,4,4,6,10,yaw=22*s)
        box('n5',s*6,0,10,2,3.3,7,yaw=-28*s)
    group('Roller')
    # Construction yellow crawler. Stepped rotating surfaces, recessed hubs,
    # articulated yokes, cabin frame, exhaust and chevron paint.
    box('k0',0,0,0,144,27,194)
    box('g2',0,12,0,154,24,202)
    box('g4',0,23,0,158,7,206)
    box('g3',0,39,-54,140,40,84)
    box('g4',0,61,-54,142,5,86)
    box('k1',0,48,-98,123,26,6)
    for y in range(39,61,6):box('w1',0,y,-102,112,2,3)
    for s in sides:
        # Drum axis X, tessellated round profile
        for i in range(16):
            angle=i*pi/8
            box('w0' if i%3 else 'w1',0,-15+39*cos(angle),s*71+39*sin(angle),148,10,16.5,pitch=22.5*i)
        for f in sides:
            for j,c in enumerate(['k0','w1','k0','g2','g4','k1','w3']):
                disc(c,f*(74+j*2),-15,s*71,68-j*9.8,6,side=f)
            box('g2',f*83,3,s*55,8,13,60,pitch=-s*44)
            for i in range(6):
                box('w3',f*84,-15+19*sin(i*pi/3),s*71+19*cos(i*pi/3),4,4,4,pitch=i*60)
            box('k1',f*58,62,44+s*41,8,77,7)
            box('g4',f*59,62,44+s*41,4,75,8)
            box('w5',f*54,30,101*s,17,9,5)
        box('g3',s*73,42,-57,7,33,60)
        for z in range(-77,-29,8):box('k0',s*77,43,z,3,20,3,pitch=9)
        box('g4',s*79,11,0,6,17,111)
        for j in range(6):box('k0',s*83,11,-42+17*j,2,16,7,pitch=-23)
        box('k1',s*59,51,45,6,6,81)
        box('w1',s*58,68,0,12,7,8)
    box('w0',0,30,43,101,7,72)
    box('k0',0,43,28,39,13,35)
    box('k1',0,56,13,39,34,8,0,-12)
    box('w2',0,47,70,6,28,7,0,22)
    box('k1',0,60,63,31,5,7)
    box('k0',0,100,42,138,6,105)
    box('g4',0,105,42,141,7,106)
    box('g2',0,110,42,115,4,91)
    box('k0',41,83,-58,10,46,10)
    box('w1',41,106,-61,11,10,19)
    for x in (-45,45):box('r4',x,113,14,10,7,11)

equipment()
arrow()
out=['-- Blender pixel relief. Color, local translation, extent, XYZ rotation and echo mask.','return {','Palette={'+','.join('0x'+c for c in col.values())+'},']
out.append("Bases={")
for name,tints in bases.items():
    out.append('["'+name+'"]={'+','.join('["%s"]=%d'%(k,pal.index(v)+1) for k,v in tints.items())+'},')
out.append("},")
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
# Local inspection only. At runtime these surfaces are supplied by Roblox.
if '--render' in sys.argv:
    gray=bpy.data.materials.new('Dummy')
    gray.diffuse_color=(.43,.43,.43,1)
    names=list(bases)
    bases['Dummy']={k:None for k in bases[names[0]]}
    for name,colors in bases.items():
        for key,tint in colors.items():
            if key=='Head':
                bpy.ops.mesh.primitive_cylinder_add(vertices=32,radius=15,depth=30)
                ob=bpy.context.object
                mod=ob.modifiers.new('Classic round edge','BEVEL')
                mod.width=4;mod.segments=5
                bpy.ops.object.modifier_apply(modifier=mod.name)
                bpy.ops.object.shade_smooth_by_angle()
            else:
                bpy.ops.mesh.primitive_cube_add(size=1)
                ob=bpy.context.object
                ob.dimensions=(48 if key=='Torso' else 24,24,48)
                bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
            ob.location=roots[names[0],key]
            ob.data.materials.append(material(pal.index(tint)+1) if tint else gray)
            ob['character']=name
            ob.name=name+' • '+key;ob.data.name=key
    sc.render.engine='BLENDER_WORKBENCH'
    sc.view_settings.view_transform='Standard'
    sh=sc.display.shading
    sh.light='STUDIO';sh.studio_light='paint.sl';sh.color_type='MATERIAL'
    sh.show_specular_highlight=False
    sh.show_cavity=True;sh.cavity_type='WORLD';sh.cavity_valley_factor=1.36
    sh.show_object_outline=True;sh.object_outline_color=(.005,.003,.014)
    sc.world=bpy.data.worlds.new('Slate');sc.world.color=(.047,.057,.097)
    sh.background_type='WORLD'
    sc.render.resolution_x=500;sc.render.resolution_y=640;sc.render.resolution_percentage=100
    camera=bpy.data.objects.new('Preview',bpy.data.cameras.new('Preview'))
    sc.collection.objects.link(camera);sc.camera=camera
    camera.data.type='ORTHO';camera.data.ortho_scale=161
    for i,name in enumerate([*bases, 'Props']):
        if '--equipment' in sys.argv and name not in ('Chariot Core','Props'):continue
        if '--diamond' in sys.argv and name!='Crazy Diamond':continue
        if '--king' in sys.argv and name!='King Crimson':continue
        for obj in sc.objects:
            if obj!=camera:obj.hide_render=obj.get('character')!=name or (name=='Props' and obj.name!='Props Roller')
        for j,loc in enumerate([(0,-300,0),(300,0,0),(0,300,0),(-164,-300,65)]):
            camera.data.ortho_scale=408 if name=='Props' else 161
            camera.location=Vector(loc)*2+Vector((0,0,26 if name=='Props' else -6))
            camera.rotation_euler=(-Vector(loc)).to_track_quat('-Z','Y').to_euler()
            sc.render.filepath='../%s%d.png'%('king' if '--king' in sys.argv else 'inspect'+str(i),j)
            bpy.ops.render.render(write_still=True)
