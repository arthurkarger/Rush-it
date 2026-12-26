"""Island construction in studs. Local front is +Z. Angles on the plan are degrees."""
from math import sin, cos, radians, hypot, atan2, degrees
from random import Random

SMOOTH, GLOW, WOOD, BOARDS, SLATE, ROCK, GRASS, SAND, SNOW = 272,288,512,528,800,896,1280,1296,1328
BARK, DARK, OAK, ROPE, HONEY = '744932','4d332d','ac7147','ddb77c','ffcd74'
FROST='e0edf1'

def rotation(a,roll=0):
    c,s=cos(radians(a)),sin(radians(a))
    u,v=cos(radians(roll)),sin(radians(roll))
    return (c*u,-c*v,-s, v,u,0, s*u,-s*v,c)

def spin(x,z,a):
    c,s=cos(radians(a)),sin(radians(a))
    return x*c-z*s,x*s+z*c

def side(a,b,c):
    return (b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])

def triangles(poly):
    """Clip wide ears first so a winding shore needn't be tiled with square blocks."""
    pts=list(poly)
    if sum(side((0,0),a,b) for a,b in zip(pts,pts[1:]+pts[:1]))<0:
        pts.reverse()
    while len(pts)>3:
        ears=[]
        for i,b in enumerate(pts):
            a,c=pts[i-1],pts[(i+1)%len(pts)]
            if side(a,b,c)<=0: continue
            if any(side(a,b,q)>=0 and side(b,c,q)>=0 and side(c,a,q)>=0
                   for q in pts if q not in (a,b,c)): continue
            ears.append((side(a,b,c)/hypot(c[0]-a[0],c[1]-a[1])**2,i))
        _,i=max(ears)
        yield pts[i-1],pts[i],pts[(i+1)%len(pts)]
        pts.pop(i)
    yield tuple(pts)

class Local:
    def __init__(self,island,path,x,y,z,a):
        self.i=island
        self.path=path
        self.x,self.y,self.z,self.a=x,y,z,a

    def at(self,x,y,z):
        dx,dz=spin(x,z,self.a)
        return self.x+dx,self.y+y,self.z+dz

    def part(self,name,p,size,color,mat=SMOOTH,solid=False,yaw=0,roll=0,**kw):
        self.i.put(self.path,name,self.at(*p),size,color,mat,solid,self.a+yaw,roll,**kw)

    def beam(self,name,p,q,w,h,color,mat=WOOD,solid=False,shape=1):
        self.i.beam(self.path,name,self.at(*p),self.at(*q),w,h,color,mat,solid,shape)

class Island:
    def __init__(self,place,snow):
        self.p=place
        self.snow=snow
        self.name='Frostpeak Island' if snow else 'Wildwood Island'
        self.root=('ServerStorage/' if snow else 'Workspace/')+self.name
        self.r=Random(728 if snow else 491)
        self.stone='626e81' if snow else '726d63'
        self.rock=['768397','525e72','8c99a6','63788a'] if snow else ['80796d','625f57','918779','655f58']
        self.skin=FROST if snow else '79ab51'
        self.cover=SNOW if snow else GRASS
        self.count=self.solid=0
        self.anchors={}

    def local(self,path,x,y,z,a=0):
        return Local(self,path,x,y,z,a)

    def put(self,path,name,p,size,color,mat=SMOOTH,solid=False,yaw=0,roll=0,
            shape=1,shadow=None,alpha=0,rot=None):
        assert min(size)>=.049 and max(size)<=2048,(path,name,size)
        self.count+=1
        self.solid+=int(solid)
        if shadow is None: shadow=solid or min(size)>3
        matrix=rot or (rotation(yaw,roll) if yaw or roll else None)
        self.p.add(44,self.p.folder(self.root+'/'+path),Name=name,Anchored=True,
                   CanCollide=solid,CanQuery=solid,CanTouch=False,CastShadow=shadow,
                   CFrame=(p,matrix),size=size,Color3uint8=color,Material=mat,
                   shape=shape,Transparency=alpha,formFactorRaw=1)

    def beam(self,path,name,a,b,w,h,color,mat=WOOD,solid=False,shape=1):
        dx,dy,dz=(q-p for p,q in zip(a,b))
        self.put(path,name,tuple((p+q)/2 for p,q in zip(a,b)),(hypot(dx,dy,dz),h,w),
                 color,mat,solid,degrees(atan2(dz,dx)),degrees(atan2(dy,hypot(dx,dz))),shape)

    def poly(self,path,points,bottom,top,color,mat,solid=True,name='Estrato'):
        # Local X is the thickness. +Z points to the tall end of each right wedge.
        for tri in triangles(points):
            a,b,c=max(((tri[i-2],tri[i-1],tri[i]) for i in range(3)),
                      key=lambda t:hypot(t[0][0]-t[1][0],t[0][1]-t[1][1]))
            length=hypot(a[0]-b[0],a[1]-b[1])
            ux,uz=(b[0]-a[0])/length,(b[1]-a[1])/length
            run=(c[0]-a[0])*ux+(c[1]-a[1])*uz
            h=side(a,b,c)/length
            assert h>.05
            for pt,span,d in ((a,run,1),(b,length-run,-1)):
                if span<.05: continue
                # The right angle is the foot of the perpendicular from c.
                rot=(0,-uz,d*ux, d,0,0, 0,ux,d*uz)
                pos=((pt[0]+c[0])/2,(bottom+top)/2,(pt[1]+c[1])/2)
                self.put(path,name,pos,(top-bottom,h,span),color,mat,solid,
                         shape=3,rot=rot,shadow=solid)

    def bank(self,path,outline,y,base=-5,skin=None,rock=None,mat=None):
        self.poly(path,outline,base,y-1.7,rock or self.stone,ROCK)
        self.poly(path,outline,y-1.7,y,skin or self.skin,mat or self.cover,name='Cobertura')

    def shelf(self,path,x,y,z,w,d,base,a=0,color=None,cap=True):
        k=self.local(path,x,y,z,a)
        k.part('Escarpa',(0,(base-y)/2-.41,0),(w,y-base-.82,d),color or self.r.choice(self.rock),ROCK,True)
        k.part('Cornija',(0,-.49,0),(w+.18,.98,d+.18),self.skin if cap else self.r.choice(self.rock),
               self.cover if cap else SLATE,True)

    def slope(self,path,start,end,width,color=None,mat=None):
        # Thin tilted top follows the exact edge-to-edge grade over a solid fill.
        x,y,z=start
        u,v,w=end
        assert v>y
        length=hypot(u-x,w-z)
        a=degrees(atan2(w-z,u-x))
        self.put(path,'Talude',((x+u)/2,(v+y)/2-.72,(z+w)/2),
                 (width,v-y,length),self.stone,ROCK,True,a-90,shape=3)
        self.beam(path,'Encosta',(x,y-.4,z),(u,v-.4,w),width+.08,.82,color or self.skin,mat or self.cover,True)

    def block(self,path,x,y,z,w,h,d,a=0,cap=True,solid=True):
        k=self.local(path,x,y,z,a)
        k.part('Matacão',(0,h*.38,0),(w,h*1.24,d),self.r.choice(self.rock),SLATE,solid)
        if cap:
            k.part('Neve' if self.snow else 'Musgo',(-w*.055,h-.08,0),
                   (w*.91,.48,d*.94),self.skin if self.snow else '739358',self.cover,solid)

    def spawn(self,x,y,z,recovery):
        root='ServerStorage/Recuperacao/'+self.name+'/'
        def marker(group,name,p):
            self.p.add(44,self.p.folder(root+group),Name=name,Anchored=True,CanCollide=False,
                       CanQuery=False,CanTouch=False,CastShadow=False,CFrame=(p,None),size=(1,.1,1),
                       Transparency=1,shape=1,Color3uint8='ffffff',Material=SMOOTH,formFactorRaw=1)
            self.anchors[name]=p
        for n in range(12):
            marker('Vila',f'{n+1:02}',(x+(n%4-1.5)*7,y,z+(n//4-1)*7))
        for name,p in recovery.items():
            marker('Abrigos',name,p)

    def ocean(self):
        path='Costa/Mar'
        sea='508aa6' if self.snow else '259fa9'
        self.put(path,'Mar aberto',(0,-3,0),(2048,6,2048),sea,SMOOTH,shadow=False)
        for i in range(78):
            x,z=spin(self.r.uniform(243,439),0,self.r.uniform(0,360))
            self.put(path,'Marola',(x,.04,z),(self.r.uniform(4,24),.08,self.r.uniform(.3,1.4)),
                     'bbebeb',SMOOTH,False,self.r.uniform(-16,16),shadow=False,alpha=.42)
