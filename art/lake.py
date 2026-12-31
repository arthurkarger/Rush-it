"""Blender 4.3, 1 unit = 1 stud, +Y north. Run from repository root."""
import bpy as b, math, random, struct, ctypes, base64, os, sys, json, numpy as np
from math import sin,cos,pi,sqrt,atan2,exp
from mathutils import Vector as V, Euler
from pathlib import Path
b.ops.wm.read_factory_settings(use_empty=True)
s=b.context.scene; R=random.Random(617); u=R.uniform; pick=R.choice; tau=2*pi
out=Path(os.getenv('OUT','../out'));out.mkdir(exist_ok=True)
full='full' in sys.argv
assets={};simple={}
def rgb(h):
 if type(h)!=str:return h
 return tuple((int(h[i:i+2],16)/255)**2.2 for i in (0,2,4))
def tone(c,f):return tuple(min(1,max(0,x*f)) for x in rgb(c))
def mix(a,c,f):return tuple(x*(1-f)+y*f for x,y in zip(rgb(a),rgb(c)))
def tex():
 y,x=np.indices((256,256));a=x*tau/256;d=y*tau/256
 g=np.random.default_rng(618)
 # Seamless longitudinal growth rings, pores and fine cross grain
 grain=.91+.04*np.sin(33*d+np.sin(a*3)*1.6+2*np.sin(d*2+a))+.028*np.cos(87*d+np.sin(a)*4)+g.normal(0,.024,a.shape)
 grain-=.105*(np.cos(11*d+np.sin(a)*1.3+.6*np.sin(d*4-a))>.87)
 im=b.data.images.new('Salgueiro',width=256,height=256,alpha=True)
 im.pixels.foreach_set(np.stack([grain,grain,grain,np.ones_like(grain)],axis=-1).astype('f').ravel());im.filepath_raw=str(out/'Willow.png');im.file_format='PNG';im.save();im.pack()
 return im
woodtex=tex()
def shader(name,rough=.78,metal=0,glow=0):
 m=b.data.materials.new(name);m.use_nodes=True;t=m.node_tree;p=t.nodes['Principled BSDF'];p.inputs['Roughness'].default_value=rough;p.inputs['Metallic'].default_value=metal
 v=t.nodes.new('ShaderNodeVertexColor');v.layer_name='Pigment';base=v.outputs[0]
 if name=='Oak':
  q=t.nodes.new('ShaderNodeTexImage');q.image=woodtex;mul=t.nodes.new('ShaderNodeMixRGB');mul.blend_type='MULTIPLY';mul.inputs[0].default_value=1
  t.links.new(base,mul.inputs[1]);t.links.new(q.outputs[0],mul.inputs[2]);base=mul.outputs[0]
  bump=t.nodes.new('ShaderNodeBump');bump.inputs['Strength'].default_value=.28;bump.inputs['Distance'].default_value=.055;t.links.new(q.outputs[0],bump.inputs['Height']);t.links.new(bump.outputs[0],p.inputs['Normal'])
 t.links.new(base,p.inputs['Base Color'])
 if glow:t.links.new(base,p.inputs['Emission Color']);p.inputs['Emission Strength'].default_value=glow
 return m
mats=[shader('Earth'),shader('Oak'),shader('Brass',.34,.65),shader('Honey',.32,0,4),shader('Scales',.33,.2)]
def start():
 global vs,fs,cs,ms,uv,low
 low=[]
 vs=[];fs=[];cs=[];ms=[];uv=[]
def pt(p,c,xy=(0,0)):
 vs.append(tuple(p));cs.append(rgb(c));uv.append(xy);return len(vs)-1
def face(ids,m=0):fs.append(tuple(ids));ms.append(m)
def strip(a,d,m=0,closed=True):
 for j in range(len(a) if closed else len(a)-1):
  k=(j+1)%len(a);face([a[j],a[k],d[k],d[j]],m)
def build(name,keep=True):
 me=b.data.meshes.new(name);me.from_pydata(vs,[],fs);me.update()
 for m in mats:me.materials.append(m)
 me.polygons.foreach_set('material_index',np.array(ms,dtype='i'))
 cc=me.color_attributes.new(name='Pigment',type='FLOAT_COLOR',domain='POINT')
 cc.data.foreach_set('color',np.column_stack((np.array(cs),np.ones(len(cs)))).astype('f').ravel())
 ul=me.uv_layers.new(name='Grain');ids=np.empty(len(me.loops),dtype='i');me.loops.foreach_get('vertex_index',ids);ul.data.foreach_set('uv',np.array(uv,dtype='f')[ids].ravel())
 ob=b.data.objects.new(name,me)
 if keep:assets[name]=ob;simple[name]=low
 return ob
def put(name,p=(0,0,0),yaw=0,f=1):
 o=(assets[name] if type(name)==str else name).copy();s.collection.objects.link(o);o.location=p;o.rotation_euler[2]=yaw;o.scale=(f,)*3 if type(f)!=tuple else f;return o
def beam(a,d,w,h,c,m=1,roll=0):
 low.append([0,m,c,*a,*d,w,h])
 a=V(a);d=V(d);axis=d-a;q=axis.to_track_quat('Z','Y');x=q@V((cos(roll),sin(roll),0))*w*.5;y=q@V((-sin(roll),cos(roll),0))*h*.5
 rings=[]
 for i,k in enumerate([a,d]):
  rings.append([pt(k+x*j+y*l,tone(c,1+.04*j),(i*axis.length/5,r*.235)) for r,(j,l) in enumerate([(-1,-1),(1,-1),(1,1),(-1,1)])])
 strip(*rings,m);face(rings[0][::-1],m);face(rings[1],m)
def box(p,sz,c,m=1):
 a=V(p);d=V((sz[0]*.5,0,0));beam(a-d,a+d,sz[1],sz[2],c,m)
def tube(path,rad,c,n=7,m=0):
 if isinstance(rad,list):r=max(rad)
 else:r=rad
 if r>=.065 or r>=.035 and len(path)==2:
  step=max(1,len(path)//4)
  for i in range(0,len(path)-1,step):
   low.append([1,m,c,*path[i],*path[min(len(path)-1,i+step)],r*2,r*2])
 last=None;side=None;dist=0
 for i,p in enumerate(path):
  p=V(p);t=(V(path[min(i+1,len(path)-1)])-V(path[max(0,i-1)])).normalized()
  if side==None:side=t.orthogonal().normalized()
  v=t.cross(side).normalized();side=v.cross(t).normalized()
  r=rad[i] if isinstance(rad,list) else rad
  if i:dist+=(p-V(path[i-1])).length
  ring=[pt(p+r*(side*cos(j*tau/n)+v*sin(j*tau/n)),tone(c,1+.08*sin(j*4)),(dist/4,j/n)) for j in range(n)]
  if last:strip(last,ring,m)
  else:face(ring[::-1],m)
  last=ring
 face(last,m)
def blob(p,sz,c,n=9,k=5,m=0,rough=0,rot=0):
 low.append([2,m,c,*p,*sz,0,0])
 last=None
 for j in range(k+1):
  a=pi*(j/k-.5)*.98;ring=[]
  for i in range(n):
   t=tau*i/n;f=1+u(-rough,rough) if rough else 1;x=sz[0]*cos(t)*cos(a)*f;y=sz[1]*sin(t)*cos(a)*f
   ring.append(pt(V(p)+V((x*cos(rot)-y*sin(rot),y*cos(rot)+x*sin(rot),sz[2]*sin(a)*f)),tone(c,(.85+.25*sin(a))*f),(i/n,j/k)))
  if last:strip(last,ring,m)
  else:face(ring[::-1],m)
  last=ring
 face(last,m)
def arc(p,r,a,d,c,w=.07,n=16,m=2):
 tube([(p[0]+r*cos(t),p[1],p[2]+r*sin(t)) for t in np.linspace(a,d,n)],w,c,5,m)
def blade(a,d,w,c,bend=.5,segments=3):
 a=V(a);di=V(d)-a;v=V((-di.y,di.x,0)).normalized()*w;last=None
 for i in range(segments+1):
  t=i/segments;p=a+di*t+V((0,0,4*t*(1-t)*bend));q=tone(c,.38+.88*t)
  pair=[pt(p+v*j*(1-t**2+.015),q,(t,(j+1)*.5)) for j in [-1,1]]
  if last:strip(last,pair,0,False)
  last=pair
oak=['654533','80583a','795232','865e40','573b29','866348'];gold='c79750';iron='394248'
def log(a,d,r=.21):tube([a,d],r,pick(oak),8,1)
def rope(a,d,sag=1,r=.065):
 tube([V(a).lerp(V(d),t)-V((0,0,4*t*(1-t)*sag)) for t in np.linspace(0,1,10)],r,'b69768',5,1)
def lamp(x,y,z):
 for h in [-.49,.49]:tube([(x,y,z+h-.08),(x,y,z+h+.08)],.41,iron,6,2)
 tube([(x,y,z-.46),(x,y,z+.46)],.31,'ffac43',6,3)
 for i in range(4):
  a=i*pi/2;tube([(x+.32*cos(a),y+.32*sin(a),z-.5),(x+.32*cos(a),y+.32*sin(a),z+.5)],.036,iron,4,2)
 tube([(x,y,z+.55),(x,y,z+.89)],[.48,.08],iron,6,2)
def barrel(x,y,z):
 for i in range(13):
  a=i*tau/13;tube([(x+cos(a)*r,y+sin(a)*r,z+h) for r,h in [(.83,0),(.98,1.25),(.83,2.5)]],.235,pick(oak),6,1)
 for h,r in [(.34,1.14),(1.95,1.18),(2.32,1.1)]:tube([(x,y,z+h),(x,y,z+h+.115)],r,iron,16,2)
 tube([(x,y,z+.1),(x,y,z+2.49)],.87,'725038',13,1)
def cabin():
 start()
 for j in range(18):box((0,j-8.5,0),(22,1,.4),pick(oak))
 for i in range(11):
  z=.6+i*.78
  for x in [-10.5,10.5]:
   for a,d in ([(-9,-3),(3,9)] if 3<i<9 else [(-9,9)]):beam((x,a,z),(x,d,z),.49,.79,pick(oak))
  for a,d in ([(-10.5,-2.35),(2.35,10.5)] if i<9 else [(-10.5,10.5)]):beam((a,-8.6,z),(d,-8.6,z),.57,.79,pick(oak))
  box((0,8.5,z),(21,.58,.8),pick(oak))
 for x in [-10.5,10.5]:
  box((x,0,5.25),(.15,6,3.95),'f8a850',3)
  for y in [-3,-1,1,3]:box((x,y,5.25),(.74,.19,4.1),'392b23')
  for z in [3.1,5.15,7.3]:box((x,0,z),(.79,6.6,.19),'3a2a23')
 for y in [-8.96,8.86]:
  for x in [-10.6,-2.45,2.45,10.6]:log((x,y,-.55),(x,y,9),.42)
  for j in range(10):box((0,y,9+j*.88),(21.8-j*2.13,.4,.95),pick(oak))
  for x in [-1,1]:
   beam((x*11,y,8.65),(0,y,18.8),.65,.66,'4d3220')
   beam((x*2.5,y,8.5),(x*9.7,y,2),.42,.41,'442e21')
  box((0,y,8.72),(23,1.05,.72),'4d3828')
 for side in [-1,1]:
  beam((side*12.9,0,7.27),(0,0,18.64),23,.46,'352e29')
  for i in range(11):
   for j in range(14):
    x=12.4-i*1.16;y=(j-6.5)*1.68+u(-.11,.11);z=18.98-.888*x+u(-.08,.07)
    beam((side*(x+.94),y,z-.65),(side*(x-.92),y,z+.77),1.74,.24,pick(['494647','574e48','62564d','544d47','3b3c3e','575549']),0)
  for y in [-11.8,11.8]:
   log((side*13.7,y,6.98),(-side*1.5,y,20.5),.37)
  for x in [3.12,9.73]:
   log((side*x,-8.9,6.8),(side*x,-11,6.8),.14)
   lamp(side*x,-10.55,5.83)
 log((0,-12.5,19.33),(0,12.4,19.33),.36)
 for h in range(12):box((-6,4,12+h*.65),(2.55+u(0,.4),2.61,.69),pick(['777066','574f44','696460']),0)
 box((-6,4,20),(3.5,3.4,.48),'443f37',0)
 arc((0,-9.36,12.4),1.73,0,tau,gold,.112,26)
 arc((.57,-9.4,12.7),1.34,1.86,4.11,gold,.13)
 for j in range(5):box((0,-9.8-j,.13-j*.23),(6+j*.36,1.1,.32),pick(oak))
 for x in [-5,5]:box((x,2,1.7),(.48,2,3.4),'563626')
 box((0,2,3.36),(12,2.5,.38),'926d47')
 lamp(-4,2,4.12);barrel(7.7,5,.16);barrel(-7.6,-5,.15)
 for i in range(3):box((-8,7,2+i*2),(4,2,.19),pick(oak))
 build('Lodge')
def pier():
 start()
 for y in [-3.7,3.7]:log((y,0,-.55),(y,54,-.55),.37)
 for j in range(45):box((u(-.16,.16),.6+j*1.2,u(-.045,.045)),(u(9.5,10.2),1.17,.36),pick(oak))
 for x in [-4.45,4.45]:
  for y in range(1,54,10):
   log((x,y,-12),(x,y,2.9),.35)
   for z in [1.95,2.12,2.29]:tube([(x,y,z),(x,y,z+.14)],.39,'b09970',9,1)
   if y<40:rope((x,y,2.2),(x,y+10,2.2))
   if y in [1,31,51]:lamp(x,y,3.55)
 for i in range(12):rope((-4.61,11+i*.8,2.15),(-4.8,12+i*.75,-1.4),.32,.028)
 for i in range(6):rope((-4.65,11,2-i*.48),(-4.65,21,2-i*.48),.55,.034)
 barrel(3.35,14,.18);barrel(-3.2,40,.18)
 for i in range(3):log((-3.9+i*.23,41,.18),(-4.4+i*.35,39,7+i),.067)
 build('Pier')
def ruins():
 start()
 stone=['737165','848277','5f6158','6f7065','545957','858073']
 def block(x,y,z,w,d,h):box((x,y,z),(w,d,h),pick(stone),0)
 def post(x,y,h,w):
  for i in range(int((h+8)/3)):block(x+u(-.1,.1),y,i*3-6.5,w+u(-.2,.25),w,3.06)
  for z in [2,h*.6,h-2,h]:block(x,y,z,w+1.4,w+1.4,1.25)
 def arch(x,y,z,r,d):
  for side in [-1,1]:
   for i in range(8):
    def v(t):
     a=t*pi/3;return (x+side*r*(2*cos(a)-1),y,z+2*r*sin(a))
    beam(v(i/8),v((i+1)/8),d,2.1,pick(stone),0)
 for x in [-8,8]:
  for y in [-8,8]:
   h=53 if x<0 else 49
   post(x,y,h,4.7)
   for i in range(3):block(x,y,h+1.4*i,4.5-i,4.5-i,1.66)
   tube([(x,y,h+3),(x,y,h+u(10,17))],[2.5,.14],pick(stone),6)
  for y in [-6,6]:post(x*1.45,y,23,3.2)
  block(x,0,12,4,14,38)
  for y in range(-5,6,5):block(x,y,33,3.65,5,u(6,17))
 for y in [-8,8]:
  arch(0,y,14,7.2,4.3);arch(0,y,34,7.2,3.6)
  for z in [27,29,46]:block(0,y,z,21,4.8,2.05)
  for x in [-3.2,3.2]:post(x,y,13,1.1)
  for i in range(4):block(-7+i*4.5,y,47+u(0,2),4.6,4.1,u(2,6))
 for i in range(4):
  x=-10-i*16;post(x,0,14,3.1)
  if i<3:arch(x-8,0,4,7.3,3.2)
 for x in [20,33,52]:post(x,0,u(4,17),4.5)
 for i in range(50):
  x=u(-27,25);y=u(-15,15);blob((x,y,-1),(u(1,6),u(1,5),u(1,5)),pick(stone),7,3,0,.22)
 arc((0,-10.5,36.8),4.4,0,tau,'c69859',.18,30)
 build('Belfry')
def flora():
 for idx in range(3):
  start();h=[30,39,25][idx];r=[6.6,6,5.7][idx]
  tube([(0,0,-2),(.12,0,4),(-.25,.26,.55*h),(0,0,h)],[1.05,.75,.46,.075],'4c3c31',8,1)
  for i in range(6):
   a=i*tau/6;tube([(0,0,2),(1.3*cos(a),1.3*sin(a),.1),(3*cos(a),3*sin(a),-.86)],[.63,.43,.1],'534332',5,1)
  for j in range(10):
   f=j/10;z=h*(.18+.082*j)
   for k in range(9):
    a=k*tau/9+j*2.25+u(-.27,.27);D=V((cos(a),sin(a),0));W=V((-D.y,D.x,0));L=r*(1-f*.85)*u(.74,1.27)
    P=V((0,0,z+u(-1,1)));tip=P+D*L+V((0,0,L*u(-.37,.04)));col=tone(['294233','243b32','3a5138'][idx],u(.72,1.3)*(.68+f*.63))
    if j<3:tube([P,tip], [.14,.036],'544331',4,1)
    for l in range(3):
     A=P.lerp(tip,l*.25);B=P.lerp(tip,.62+l*.24);M=A.lerp(B,.59)+V((0,0,.55))
     top=pt(A+V((0,0,1.62)),tone(col,1.32));mid=pt(M,col);end=pt(B,col)
     for side in [-1,1]:
      e=W*side*(L*.25+.42)*(1-l*.19)
      ids=[pt(A+e*.63,tone(col,.67)),pt(M+e*.8-V((0,0,1.5)),col),pt(M+e*.53-V((0,0,.93)),tone(col,1.18)),pt(B+e*.42-V((0,0,1.33)),tone(col,.73))]
      for aa,bb in zip([top]+ids,ids+[end]):face([aa,mid,bb] if side>0 else [bb,mid,aa])
  build('Fir'+str(idx))
 start()
 tube([(0,0,-2),(.2,0,3),(-1,.3,8),(.5,1,13),(1,0,17)],[2.4,1.6,1.45,.84,.33],'483834',11,1)
 for j in range(9):
  a=j*2.4;v=V((cos(a),sin(a),0));tube([(0,0,2),v*2,v*u(4,7)-V((0,0,1))],[.94,.71,.15],'514234',6,1)
  p=v*u(6,10)+V((0,0,u(13,21)));tube([(-.5,0,8+j*.49),p*.59+V((0,0,1.4)),p],[.87,.61,.16],'433734',7,1)
  for i in range(7):
   q=p+V((u(-3,3),u(-3,3),u(-2,3)));blob(q,(u(2.7,5.6),u(3,5),u(2,3.5)),pick(['47563a','57623d','394f35','777537']),8,4,0,.31)
   if i%3==0:
    for k in range(5):
     base=q+V((u(-2,2),u(-2,2),-.62))
     blade(base,base+V((u(-1,1),u(-1,1),-u(1.6,4.2))),.34,'57613a',.13,3)
 build('Alder')
 for i in range(3):
  start()
  for j in range(4):
   blob((u(-1.45,1.45),u(-1,1),-.16),(u(1,2.7),u(1,2),u(.85,2.55)),pick(['606256','646159','615e57']),8,4,0,.25)
  build('Karst'+str(i))
 for i in range(3):
  start()
  for j in range(135):
   x,y=u(-2.4,2.4),u(-2,2);h=u(.74,2.37);a=u(0,tau);r=u(.13,1.2);d=(x+cos(a)*r,y+sin(a)*r,h)
   blade((x,y,-.45),d,u(.029,.084),pick(['92904d','828443','556338','b0a362','88894c','64763b']),r*.49,3)
   if j%10==0:
    tip=V(d)+V((.18,.02,.35));blade(d,tip,.075,pick(['d0b57b','dbbf81','f0d8ac']),.09,2)
   if i==2 and j%9==0:
    for k in range(5):blade(d,V(d)+V((.21*cos(k*tau/5),.21*sin(k*tau/5),.08)),.086,'e7dacf',.025,2)
    blob(d,(.09,.09,.1),'eeb348',5,2)
  build('Sedge'+str(i))
 start()
 for i in range(19):
  x,y=u(-1.8,1.8),u(-1.7,1.7);h=u(2.25,5);v=V((u(-.58,.58),u(-.58,.58),h));p=V((x,y,-.29))
  tube([p,p+v],.038,'85834d',4);tube([p+v*.78,p+v*.97],.105,'764931',5)
  for a in range(4):blade(p,p+V((u(-1.5,1.5),u(-1.5,1.5),u(1.15,2.96))),.091,'798343',.96)
 build('Reeds')
 start()
 for j in range(12):
  a=j*2.39;v=V((cos(a),sin(a),0));w=V((-v.y,v.x,0));h=u(.58,1.45);r=u(.66,2.7)
  def fr(t):return v*r*t+V((0,0,sin(t*2.04)*h-.13))
  tube([fr(t) for t in np.linspace(0,1,7)],.027,'697138',3)
  for i in range(10):
   t=.16+i*.082
   for side in [-1,1]:blade(fr(t),fr(t+.15)+w*(sin(pi*t)*.53*side),.09,'58703a',.076,2)
 build('Fern')
def shore(x,y):
 a=atan2(y/179,x/210);d=(sqrt((x/210)**2+(y/179)**2)-1)*179
 return d+(8*sin(5*a+.7)+5*sin(9*a-1)+4*cos(13*a+1)+3*sin(x/13+y/18))*min(1,abs(x)/46+max(0,(y+140)/80))
def elev(x,y):
 d=shore(x,y);k=sin(x*.066+y*.035)+.5*cos(y*.124-x*.049)+.25*sin(x*.223+y*.15)
 h=max(-46,d*.35 if d<0 else 3.3*(1-exp(-d/6))+d*.083+min(d/21,1)*k*2.7+max(0,d-63)*(.23+.12*k))
 t=max(0,min(1,(25-max(abs(x+20),abs(y+197)))/9))
 return h+(4-h)*t
def sun(a,energy,color):
 data=b.data.lights.new('Skylight','SUN');data.energy=energy;data.angle=.11;data.color=rgb(color);o=b.data.objects.new('Light',data);s.collection.objects.link(o);o.rotation_euler=V(a).to_track_quat('-Z','Y').to_euler();return o
def view(p,target,size=0,lens=39):
 d=b.data.cameras.new('Field');c=b.data.objects.new('Camera',d);s.collection.objects.link(c);s.camera=c;c.location=p;c.rotation_euler=(V(target)-V(p)).to_track_quat('-Z','Y').to_euler();d.lens=lens;d.clip_end=2300
 if size:d.type='ORTHO';d.ortho_scale=size
def world(color,strength):
 s.world=b.data.worlds.new('Skies');s.world.use_nodes=True;bg=s.world.node_tree.nodes.get('Background');bg.inputs[0].default_value=(*rgb(color),1);bg.inputs[1].default_value=strength
def render(name,w,h,samples=3):
 s.render.engine='CYCLES';s.cycles.samples=samples;s.cycles.use_denoising=False;s.cycles.max_bounces=3;s.cycles.diffuse_bounces=1;s.cycles.glossy_bounces=1;s.render.resolution_percentage=100;s.render.resolution_x=w;s.render.resolution_y=h;s.render.image_settings.file_format='PNG';s.render.filepath=str(out/(name+'.png'));s.view_settings.view_transform='AgX';s.view_settings.look='AgX - Medium High Contrast';b.ops.render.render(write_still=True)
def scenic():
 put('Lodge',(-20,-197,4));put('Pier',(0,-191,3.09));put('Belfry',(38,-7,0),-.19)
 start();last=None
 for j in range(-135,201):
  row=[]
  for i in range(-175,176):
   x=i*2;y=j*2;z=elev(x,y);d=shore(x,y)
   path=abs(x+min(13,max(0,(-y-194)*.4))+1.8*sin(y*.17))<3.6 and y<-188
   row.append(pt((x,y,z),tone('9a7957' if path else ('6c7443' if d>6 else '81725a' if d>-5 else '304340'),u(.75,1.15))))
  if last:strip(last,row,0,False)
  last=row
 put(build('Basin',False));start()
 for j in range(54):
  a=j*tau/54;r=u(425,610);h=u(68,232);blob((r*cos(a),r*sin(a),-7),(u(94,210),135,h),'4c5459',12,8,0,.27)
 put(build('Ridges',False))
 start();last=None
 for j in range(-201,202):
  row=[pt((i,j,.043*sin(i*.74+j*1.26)+u(-.034,.034)),'30515a') for i in range(-242,243)]
  if last:strip(last,row,0,False)
  last=row
 o=put(build('Water',False));m=shader('Tarn',.145,.35);o.data.materials[0]=m
 for i in range(1270):
  x,y=u(-346,346),u(-260,345);d=shore(x,y)
  if d<6 or (x>-39 and x<14 and y<-166):continue
  if d<24 and R.random()<.74:continue
  put(pick(['Fir0','Fir1','Fir2','Alder']),(x,y,elev(x,y)-.42),u(0,tau),u(.55,1.52))
 for i in range(1750):
  x,y=u(-86,74),u(-236,-160);d=shore(x,y);p=(x,y,elev(x,y)-.04)
  if (abs(x)<5.2 and -194<y<-170) or d< -4 or (-32<x<-8 and -209<y<-187) or abs(x)<5 and y>-196:continue
  if d<3:put('Reeds' if i%3 else 'Karst0',p,u(0,tau),u(.46,1.18))
  elif abs(x+min(13,max(0,(-y-194)*.4))+1.8*sin(y*.17))>3.6:
   put(pick(['Sedge0','Sedge1','Sedge2','Fern'] if i%20 or abs(x)<9 else ['Karst2']),p,u(0,tau),u(.6,1.21))
 for x,y in [(-37,-205),(-43,-208),(20,-204),(24,-212),(39,-188),(17,-215)]:put('Fir1',(x,y,elev(x,y)-.5),0,.91)
 for x,y,z in [(-23,-208,10),(-17,-208,10),(4,-160,7),(-4,-190,7),(-4,-140,7),(-9,-197,10)]:
  L=b.data.lights.new('Ember','POINT');L.energy=500;L.color=rgb('ff9b4a');L.shadow_soft_size=.64;o=b.data.objects.new('Oil',L);s.collection.objects.link(o);o.location=(x,y,z)
 # Aerial perspective in the concept render only
 b.ops.mesh.primitive_cube_add(size=1,location=(0,0,100));mist=b.context.object;mist.dimensions=(1500,1500,650)
 m=b.data.materials.new('Mist');m.use_nodes=True;t=m.node_tree;q=t.nodes.new('ShaderNodeVolumeScatter');q.inputs[1].default_value=.0035;q.inputs[2].default_value=.26
 t.links.new(q.outputs[0],t.nodes['Material Output'].inputs['Volume']);t.links.remove(t.nodes['Material Output'].inputs['Surface'].links[0]);mist.data.materials.append(m)
 view((4,-222,10.3),(-3,-140,12),0,26)
 light=sun((-.25,-.87,-.29),9,'ffca80');world('ffe1ba',1.52)
 mist.hide_render=True
 s.use_nodes=True;ct=s.node_tree;rl=ct.nodes['Render Layers'];s.view_layers[0].use_pass_mist=True
 def air(c):
  s.world.mist_settings.start=8;s.world.mist_settings.depth=790;s.world.mist_settings.falloff='LINEAR'
  fog=ct.nodes.new('CompositorNodeMixRGB');fog.inputs[2].default_value=(*rgb(c),1);ct.links.new(rl.outputs['Image'],fog.inputs[1]);ct.links.new(rl.outputs['Mist'],fog.inputs[0]);ct.links.new(fog.outputs[0],ct.nodes['Composite'].inputs[0])
 air('ffcf96')
 if full:b.ops.wm.save_as_mainfile(filepath=str(out/'Basin.blend'),compress=True)
 render('Dourado',1260 if full else 840,700 if full else 468,48 if full else 3)
 light.data.energy=1.36;light.data.color=rgb('98bcff');world('5973aa',.8);air('364d78')
 view((-7,-207,8.4),(6,-77,11),0,29);render('Luar',1260 if full else 840,700 if full else 468,48 if full else 3)
cabin();pier();ruins();flora()
if 'scene' in sys.argv:scenic()
def review(names):
 world('e4e6ea',.75);sun((.35,.6,-.85),2.25,'ffeacb');sun((-.2,-.6,-.5),1.12,'cceaff')
 for name in names:
  ob=put(name)
  lo,hi=map(V,(np.min(ob.bound_box,axis=0),np.max(ob.bound_box,axis=0)));p=(lo+hi)*.5
  for num,angle in enumerate([(0,-1,0),(1,0,0),(.66,-.8,.36)]):
   v=V(angle).normalized();q=(-v).to_track_quat('-Z','Y').inverted();corners=[q@(V(c)-p) for c in ob.bound_box]
   length=max((max(v[i] for v in corners)-min(v[i] for v in corners))*(1 if i==0 else 1.36) for i in [0,1])
   view(p+v*(4*length+1),p,length*(1.1 if num<2 else .87))
   render(name+str(num),408,300,6)
  b.data.objects.remove(ob,do_unlink=True)
if 'inspect' in sys.argv:review(list(assets))
def tackle():
 start()
 tube([(0,0,z) for z in [-.66,.8,3,5,7.6]],[.096,.113,.072,.051,.021],'58351f',9,1)
 for z in [-.63,-.5,.19,.39,1,2.8,4.95,6.5,7.52]:
  r=.13 if z<1.3 else .093-z*.007
  tube([(0,0,z),(0,0,z+.074)],r,gold,10,2)
  if z>0.6:
   tube([(r+.064+cos(t)*.071,sin(t)*.071,z) for t in np.linspace(0,tau,10)],.018,gold,4,2)
 for i in range(10):tube([(0,0,i*.062-.44),(0,0,i*.062-.389)],.124,'402820',8,1)
 tube([(0,.01,.54),(0,.34,.54)],.074,iron,6,2)
 for x,r,c in [(-.13,.29,gold),(-.06,.21,'a38d71'),(.08,.29,gold)]:
  tube([(x,.33,.52),(x+.093,.33,.52)],r,c,15,2)
 tube([(.15,.33,.52),(.29,.33,.52),(.29,.5,.67),(.43,.5,.67)],.034,iron,6,2)
 blob((.44,.5,.67),(.09,.07,.07),'5c3722')
 build('Hazel')
 start()
 blob((0,0,0),(.19,.19,.29),'e7d7ab',12,8)
 tube([(0,0,-.61),(0,0,.48)],.042,'5a382b',7,1)
 tube([(0,0,0),(0,0,.13),(0,0,.26),(0,0,.31)],[.201,.185,.116,.048],'b03a25',12)
 tube([(0,0,.4),(0,0,.54)],.064,'ffd781',6,3)
 build('Float')
 start()
 for i in range(18):
  a=i*tau/18;blade((.48*cos(a),.37*sin(a),.94),(.99*cos(a),.68*sin(a),.39),.21,'3f5551',.05,3)
 last=None
 for j in range(10):
  t=j/9;l=[]
  for i in range(21):
   x=i/10-1;l.append(pt((x*(1.03+.41*t),-.45-.42*t*t+.12*cos(15*x),.89-3.31*t+(.21*cos(11*x)+.17*x)*t**4),tone('a87b44' if j==9 or i in [0,20] else '2c4545',1+.18*cos(15*x)),(i/20,t)))
  if last:strip(last,l,0,False)
  last=l
 build('Mantle')
def fish(name,profile,back,side,belly,fin,crest,tail):
 start();last=None
 def sample(t):
  q=t*(len(profile)-1);i=min(int(q),len(profile)-2)
  return [a+(d-a)*(q-i) for a,d in zip(profile[i],profile[i+1])]
 def surface(t,a,add=0):
  h,w,z=sample(t);return V((-1.6+2.65*t,(w+add)*cos(a),z+(h+add)*sin(a)))
 for i in range(33):
  t=i/32;ring=[]
  for j in range(24):
   a=tau*j/24;v=sin(a);c=mix(side,back,v**.71) if v>=0 else mix(side,belly,(-v)**1.1)
   if name=='Trout' and abs(v)<.22:c=mix(c,'d4746b',.52)
   if name=='Perch' and v>-.55 and t>.2 and cos(44*t+.7*v)>v*-.64+.42:c=tone(c,.32)
   if name=='Lunar' and sin(21*t+v*3)>.7:c=mix(c,'7facfa',.62)
   ring.append(pt(surface(t,a),tone(c,1+.095*cos((i+j)*pi)),(t,j/24)))
  if last:strip(last,ring,4)
  else:face(ring[::-1],4)
  last=ring
 face(last,4)
 def fan(coords,c,sy=0):
  p=V(coords[0]);a=pt(p,tone(c,.74))
  for i in range(1,len(coords)):
   d=V(coords[i]);l=pt(d,c)
   if i>1:face([a,prev,l])
   tube([p,d],[.018,.006],tone(c,1.35),4,4);prev=l
 for (x,z),(x2,z2) in zip(crest,crest[1:]):
  root=(x,0,sample(min(1,(x+1.6)/2.65))[0]*.72)
  fan([root,(x,0,z),(x2,0,z2),(x2,0,root[2])],fin)
 fan([(x,0,z) for x,z in tail],fin)
 fan([(.38,0,-.13),(.69,0,-.43),(.84,0,-.39),(.71,0,-.09)],fin)
 for sg in [-1,1]:
  a=pi if sg<0 else 0
  def eye(t,z,r):
   p=surface(t,a+.22*sg,.017);p.z+=z
   for w,dy,c in [(1.18,0,'372d1c'),(1,.018,'e7b761'),(.66,.041,'141b20')]:blob(p+V((0,dy*sg,0)),(r*w,.036,r*w),c,10,5,4)
   blob(p+V((-.022,sg*.073,.028)),(.024,.013,.024),'fff8d5',6,3,3)
  eye(.163 if name=='Pike' else .103,.025,.083)
  tube([surface(.214+.035*cos(t),a+sg*t,.012) for t in np.linspace(-1.16,1.13,9)],.012,tone(back,.54),5)
  tube([surface(t,a-.24*sg,.017) for t in np.linspace(0,.15 if name=='Pike' else .087,7)],.014,'45342f',5)
  for t in [.276,.57]:
   x,y,z=surface(t,a-.53*sg,.012)
   fan([(x,y,z),(x+.28,y+sg*.2,z-.09),(x+.54,y+sg*.23,z-.27),(x+.39,y+sg*.2,z-.33),(x+.17,y,z-.16)],fin)
  for i in range(84):
   t=u(.23,.93);ang=u(-.44,1.34);p=surface(t,a+sg*ang,.009);r=u(.012,.04)
   c='302c26' if name=='Trout' else 'd8d792' if name=='Pike' else 'd8faff' if name=='Lunar' else tone(side,1.26)
   ids=[pt(p+V((r*cos(w)*1.3,0,r*sin(w)*.83)),c) for w in np.linspace(0,tau,6)[:-1]];face(ids if sg<0 else ids[::-1],4)
  if name in ['Carp','Lunar']:tube([(-1.55,sg*.064,-.09),(-1.51,sg*.145,-.24),(-1.31,sg*.19,-.32)],[.02,.014,.005],fin,4)
 build(name)
def trout():
 fish('Trout',[(.055,.045,0),(.255,.205,.026),(.354,.249,.012),(.396,.268,0),(.37,.235,0),(.315,.19,0),(.215,.137,0),(.127,.082,.019),(.117,.055,.02)],'334f42','b7ac88','ece4ce','965941',[(-.47,.29),(-.37,.67),(-.14,.64),(.16,.39),(.18,.28)],[(.94,0),(1.04,.13),(1.59,.43),(1.5,.13),(1.41,0),(1.54,-.33),(1.15,-.16),(1.0,-.08)])
if 'tackle' in sys.argv: 
 tackle();trout();review(['Hazel','Float','Mantle','Trout'])
# R6 local-space rotations with retargeting for R15
def rig():
 arm=b.data.armatures.new('Angler');obj=b.data.objects.new('Angler',arm);s.collection.objects.link(obj);b.context.view_layer.objects.active=obj;obj.select_set(True)
 b.ops.object.mode_set(mode='EDIT')
 for nm,x in [('Spine',0),('Right',1.44),('Left',-1.44),('Tip',1.44)]:
  bone=arm.edit_bones.new(nm);bone.head=(x,0,1 if nm!='Tip' else -1);bone.tail=(x,0,-1 if nm!='Tip' else -2)
  if x:bone.parent=arm.edit_bones['Right' if nm=='Tip' else 'Spine']
 b.ops.object.mode_set(mode='POSE')
 data={}
 # frames, right upper arm, left arm, torso pitch, rod pitch, inward rotation
 for label,a,d,f in [('Equip',[0,0,0,0,0],[55,28,-3,18,6],12),('Charge',[55,28,-3,18,6],[147,108,-13,72,14],24),('Flight',[147,108,-13,72,14],[67,48,10,-21,16],10),('Wait',[67,48,10,-21,16],[56,38,2,0,10],22),('Inspect',[56,38,2,0,10],[60,42,4,-5,11],12),('Bite',[60,42,4,-5,11],[73,61,6,-14,15],6),('Fight',[73,61,6,-14,15],[95,74,-9,16,21],9),('Strain',[95,74,-9,16,21],[118,90,-16,30,17],11),('Catch',[118,90,-16,30,17],[79,102,-3,41,17],17),('Stow',[55,28,-3,18,6],[0,0,0,0,0],12)]:
  obj.animation_data_create();obj.animation_data.action=b.data.actions.new(label);obj.animation_data.action.use_fake_user=True
  for fr,k in [(1,a),(f+1,d)]:
   for nm,vec in [('Right',(k[0],0,-k[4])),('Left',(k[1],0,1.45*k[4])),('Spine',(-k[2],0,0)),('Tip',(k[3],0,0))]:
    pb=obj.pose.bones[nm];pb.rotation_mode='XYZ';pb.rotation_euler=Euler([math.radians(i) for i in vec]);pb.keyframe_insert(data_path='rotation_euler',frame=fr)
  data[label]=[]
  for frame in range(1,f+2):
   s.frame_set(frame);r,l,sp,t=[obj.pose.bones[n].rotation_euler for n in ['Right','Left','Spine','Tip']]
   data[label].append([round(math.degrees(i),3) for i in [r.x,l.x,-sp.x,t.x,-r.z]])
 b.ops.object.mode_set(mode='OBJECT');obj.select_set(False)
 Path('src/shared/Clips.luau').write_text('return {\n'+''.join(k+'='+json.dumps(v).replace('[','{').replace(']','}')+',\n' for k,v in data.items())+'}\n')
if 'rig' in sys.argv:
 rig();b.ops.wm.save_as_mainfile(filepath=str(out/'Angler.blend'),compress=True)
def school():
 trout()
 fish('Carp',[(.081,.067,-.068),(.31,.215,0),(.486,.306,.07),(.562,.369,.07),(.535,.344,.053),(.468,.31,.022),(.341,.24,0),(.178,.15,0),(.151,.088,0)],'493f2b','c28940','f5ce87','b25731',[(-.63,.48),(-.52,.84),(-.31,.72),(.31,.53),(.58,.29),(.13,.29)],[(.93,0),(1,.12),(1.65,.55),(1.51,.2),(1.32,0),(1.58,-.48),(1.25,-.32),(.94,-.12)])
 fish('Perch',[(.081,.073,0),(.326,.21,.03),(.483,.273,.062),(.492,.282,.055),(.471,.254,.02),(.36,.232,0),(.236,.187,0),(.134,.118,0),(.131,.068,0)],'324732','92a348','f3cd75','c84e26',[(-.92,.42),(-.77,.81),(-.7,.68),(-.59,.91),(-.52,.75),(-.38,.93),(-.28,.71),(-.16,.88),(-.12,.63),(.05,.77),(.19,.39),(.31,.63),(.48,.58),(.69,.19),(.31,.21)],[(.92,0),(1,.13),(1.58,.45),(1.51,.17),(1.34,.01),(1.52,-.2),(1.54,-.41),(1.04,-.14)])
 fish('Pike',[(.052,.12,-.072),(.109,.162,-.043),(.199,.172,.02),(.24,.208,0),(.26,.222,.02),(.24,.186,.02),(.229,.156,.014),(.165,.108,0),(.074,.051,.01)],'243a2e','737f48','e0e2bb','7f6735',[(.34,.173),(.49,.42),(.67,.44),(.89,.36),(.98,.18),(.75,.08)],[(.98,0),(1.07,.1),(1.48,.344),(1.55,.28),(1.412,0),(1.56,-.266),(1.5,-.33),(1.03,-.093)])
 fish('Lunar',[(.054,.034,0),(.32,.197,0),(.422,.261,.035),(.476,.283,.025),(.422,.226,0),(.29,.198,-.02),(.183,.133,.01),(.089,.078,0),(.07,.053,.025)],'415e8f','c6e6f3','f8f6ee','73b9dd',[(-.76,.35),(-.48,.69),(.21,.87),(.76,.93),(.29,.63),(.78,.66),(.12,.23)],[(.94,0),(1.1,.18),(1.63,.62),(2.02,.71),(1.52,.34),(1.39,.081),(1.75,.013),(1.34,-.06),(1.75,-.53),(1.97,-.79),(1.32,-.43),(1.02,-.1)])
if 'school' in sys.argv:school();review(['Trout','Carp','Perch','Pike','Lunar'])
def srgb(c):return bytes(int(min(255,max(0,x)**(1/2.2)*255+.5)) for x in rgb(c))
def pack():
 import subprocess
 directory=Path('src/shared/Geometry');directory.mkdir(exist_ok=True)
 def encode(data):
  return base64.b64encode(subprocess.run(['zstd','-q','-10','-c','--stream-size='+str(len(data))],input=data,stdout=subprocess.PIPE,check=True).stdout).decode()
 def v3(p):return (p[0],p[2],-p[1])
 (out/'GLB').mkdir(exist_ok=True)
 summary={}
 for nm,ob in assets.items():
  me=ob.data;me.calc_loop_triangles()
  tri=me.loop_triangles;verts=me.vertices;vc=me.color_attributes['Pigment']
  assert len(verts)<60000 and len(tri)<20000
  unit=400 if nm in ['Belfry','Pier'] else 700 if nm.startswith('Fir') else 1000 if nm in ['Lodge','Alder'] else 3600
  data=bytearray(struct.pack('<HHH',len(verts),len(tri),unit))
  for i,v in enumerate(verts):data.extend(struct.pack('<hhh',*[round(k*unit) for k in v3(v.co)])+srgb(vc.data[i].color[:3]))
  for tr in tri:data.extend(struct.pack('<HHH',*tr.vertices))
  proxy=bytearray()
  if nm in ['Lodge','Pier','Belfry','Hazel','Float']:
   for typ,m,c,*q in simple[nm]:
    if nm=='Pier' and q[6]<.1:continue
    if nm=='Lodge' and m==0 and q[6]==1.74 and q[1]>-8 and int(q[1])%2:continue
    proxy.extend(bytes([typ,m])+srgb(c)+struct.pack('<8h',*[round(v*380) for v in (*v3(q[:3]),*v3(q[3:6]),*q[6:])]))
  print(nm,len(verts),len(tri),len(proxy)//21,flush=True)
  summary[nm]=[len(verts),len(tri),len(proxy)//21]
  (directory/(nm+'.luau')).write_text('return {"'+encode(data)+'","'+(encode(proxy) if proxy else '')+'"}\n')
  o=put(nm);b.ops.object.select_all(action='DESELECT');o.select_set(True);b.context.view_layer.objects.active=o
  b.ops.export_scene.gltf(filepath=str(out/'GLB'/(nm+'.glb')),export_format='GLB',use_selection=True,export_yup=True,export_vertex_color='ACTIVE',export_all_vertex_colors=True)
  o.location=(list(assets).index(nm)%5*90,list(assets).index(nm)//5*80,0)
 Path('art/stats.json').write_text(json.dumps(summary,indent=1))
 b.ops.wm.save_as_mainfile(filepath=str(out/'Models.blend'),compress=True)
if 'pack' in sys.argv:tackle();school();pack()
if 'revise' in sys.argv:tackle();school();review(['Perch','Alder','Mantle','Float'])
