"""Common Roblox building kit. Parts are baked into the place, never generated in Play."""
from math import radians,sin,cos,hypot,atan2,pi
from .layout import MAIN,ALT,ART,REC,LIMIT,FALL,Point,Deck
WHITE='FFF9E7'
INK='21304C'
GOLD='FFCE32'
RED='FF4443'
CYAN='35E7F1'
MINT='68F797'
OAK='C8864D'
WOOD='86452F'
LEAF='4CC640'
LIME='9DEA42'
PINE='11794E'
STONE='808CA0'
LIGHT='C5CFD7'
BROWN='905039'
BLUE='2385F3'
CORAL='FF6452'
TURQ='00BBB4'
SAND='FFE59C'
BRICK='D95A47'
VIOLET='6353C5'
SIDES=(-1,1)

def matrix(a,p=0,r=0):
    if not(a or p or r):return None
    c,t=cos(radians(a)),sin(radians(a))
    b,f=cos(p),sin(p)
    u,v=cos(r),sin(r)
    return (c*u-t*f*v,-c*v-t*f*u,-t*b,b*v,b*u,-f,t*u+c*f*v,-t*v+c*f*u,c*b)

class Kit:
    def __init__(self,place,plan):
        self.place=place
        self.m=plan
        self.path=('Workspace/' if plan.name=='Rooftop' else 'ServerStorage/')+plan.name
        self.city=plan.name=='Rooftop'
        self.sea=plan.name=='Tropical'
        self.forest=not self.city and not self.sea
        self.color=RED if self.city else CORAL if self.sea else TURQ
        self.base=38 if self.city else 78 if self.sea else 48
        self.pole=INK if self.city else WOOD
        self.section=1
        self.idx=0
        self.parts=0
        self.solid=0
        self.safe=[]
        self.anchors=[]
        self.occupied=[]
        self.paints={'plaza':'DEECF0','roof':'D1DDE9','shop':'BDD4ED','steel':'FFBC43','beam':'FF9641',
            'skybridge':'ABC4E4','ramp':'C3D0DF' if self.city else 'FCC479','garden':'F6DAAE',
            'beach':'FFE4A1','tile':'FFF3CB','timber':'E8A866','village':'FFCC85','awning':'FF755A',
            'cliff':'F9CB8B','grove':'8FDE43','trail':'C4E556','rock':'B0C4A8',
            'tree':'ECAC58','rope':'E7A85A','ruin':'B8C9AF','stairs':'C0C9AF' if self.forest else 'FFD792',
            'escape':'8CCFA2'}
    def part(self,q,name,w,h,d,color,solid=False,*,pitch=0,roll=0,area=ART,stud=False,
             shape=1,alpha=0,shadow=None,mat=256):
        assert .048<=min(w,h,d) and max(w,h,d)<=2048,(name,w,h,d)
        assert len(color)==6,color
        key=area
        if key in [ART,MAIN,ALT,REC]:
            key+='/'+('%02d '%self.section)+self.m.sectors[self.section-1][0]
        folder=self.place.folder(self.path+'/'+key)
        self.parts+=1
        self.solid+=int(solid)
        self.place.add(44,folder,Name=name,Anchored=True,CanCollide=solid,CanQuery=solid,CanTouch=False,
            CastShadow=(alpha==0 and min(w,h,d)>.7 and w*h*d>125) if shadow is None else shadow,
            CFrame=(q.xyz(),matrix(q.a,pitch,roll)),size=(w,h,d),Color3uint8=color,Material=mat,
            shape=shape,TopSurface=3 if stud else 0,Transparency=alpha,formFactorRaw=1)
    def post(self,q,foot,w,d,color,name='Pilar',**kw):
        if q.y>foot+.1:
            self.part(q.at(y=(foot-q.y)*.5),name,w,q.y-foot,d,color,**kw)
    def beam(self,p,q,w,h,color,name='Escora',**kw):
        ds,dx,dy=q.s-p.s,q.x-p.x,q.y-p.y
        a=atan2(dx,ds)*180/pi
        c=Point((q.x+p.x)/2,(p.y+q.y)/2,(p.s+q.s)/2,a)
        self.part(c,name,w,h,hypot(dx,ds,dy),color,pitch=atan2(dy,hypot(dx,ds)),**kw)
    def marker(self,p,folder,name,w=1,h=.15,d=1):
        self.part(p,name,w,h,d,CYAN,area=folder,alpha=1)
    def envelope(self,p,length,width,drop,margin=21):
        # Each horizontal plate stores the lowest legitimate return height.
        self.idx+=1
        self.marker(p.at(0,-drop,length/2),FALL,'Critical %03d'%self.idx,width+2*margin,.18,length+2*margin)
        self.marker(p.at(0,0,length/2),LIMIT,'Envelope %03d'%self.idx,width+2*margin,.12,length+2*margin)
    def stone(self,p,w,h,d,c=STONE,cap=None,angle=0):
        self.part(p.at(0,h/2,0,angle),'Basalto',w,h,d,c,stud=True)
        if cap:
            self.part(p.at(0,h+.35,0,angle),'Cobertura',w+.55,.8,d+.6,cap,stud=True)
    def flag(self,p,height=13,color=None,side=1):
        f=self.part
        c=color or self.color
        f(p.at(0,height/2),'Mastro',.48,height,.48,self.pole)
        f(p.at(0,height+.1),'Ponteira',.8,.8,.8,GOLD)
        f(p.at(2.45*side,height-2),'Flâmula',4.8,3.3,.35,c)
        f(p.at(4.22*side,height-2),'Ponta',.66,3.34,.37,WHITE)
    def brace(self,p,w,style):
        wood=style not in ('steel','beam','skybridge') and not self.city
        c=WOOD if wood else INK
        self.part(p.at(0,-1.7),'Travessa',w+.6,1.1,1.65,c)
        for side in SIDES:
            x=side*(w*.5-2)
            self.post(p.at(x,-1),self.base-5,1.65,1.65,c,'Estaca')
            self.beam(p.at(x,-11),p.at(x*.44,-2.2),1,1, OAK if wood else GOLD)
    def deck(self,r):
        p,d,w,h,style,area=r.start,r.length,r.width,r.rise,r.style,r.area
        self.section=r.sector
        f=self.part
        tilt=atan2(h,d)
        z=hypot(d,h)
        body=1.35 if style!='beam' else 2
        def face(name,x,y,wid,thick,ln,c,solid=False,**kw):
            f(r.at(d*.5+0,x).at(0,y*cos(tilt),-y*sin(tilt)),name,wid,thick,ln,c,solid,pitch=tilt,area=area,**kw)
        # Avoid coplanar overlapping materials at bends, without physical steps.
        overlap=r.overlap
        k=(.023+(self.idx%3)*.019) if overlap else 0
        face(style,0,-body*.5-k,w,body,z+2*overlap,self.paints[style],True,stud=style not in ('beam','stairs'))
        band=CYAN if area==ALT else MINT if area==REC else GOLD
        for sign in SIDES:
            # Fascia and inset lip carry the same colours through all three maps.
            face('Borda',sign*(w*.5-.48),-.49-k*.3,.99,1.13,z+.5*overlap,band)
            if w>=32 and d>45:
                face('Friso',sign*(w*.5-1.3),.022,.48,.075,z-.12,WHITE)
        height=min(p.y,p.y+h)
        self.envelope(p.at(y=height-p.y),d,w,17 if area!=REC else 9)
        self.safe.append(r)
        if style in ['beam','steel','skybridge','timber','rope','ramp','stairs','escape','tree'] or h:
            count=max(1,round(d/33))
            for n in range(count):
                self.brace(r.at((n+.5)*d/count),w,style)
            if style in ['rope','timber','tree','escape','beam','steel']:
                for sign in SIDES:
                    face('Longarina',sign*(w*.5-1.8),-1.8,1.85,1.36,z+overlap,WOOD if not self.city else INK)
            if style in ['rope','timber','tree'] and d>=26:
                for j in range(1,int(d/6)):
                    f(r.at(j*6,0,.018),'Junta',w-2,.065,.14,WOOD,pitch=tilt)
            if style=='stairs':
                # Steps frame a continuous accessible central ramp.
                n=round(d/3)
                for i in range(n):
                    for sign in SIDES:
                        f(r.at((i+.5)*d/n,sign*(w*.5-3.3),-.18),'Degrau',5.1,.85,d/n-.04,WHITE,stud=True)
        else:
            self.footprint(r)
        if style=='rope':
            self.cables(r)
        if style=='steel':
            self.scaffold(r)
    def footprint(self,r):
        p=r.at(r.length*.5,0,-1.24)
        w,d=r.width-1.4,r.length+1.35*r.overlap
        color=LIGHT if self.city else 'E6A46B' if self.sea else '986443'
        if r.style in ['rock','ruin','cliff']:color=STONE if not self.sea else 'C5835F'
        if r.style=='awning':color='FFE9A7'
        self.post(p,self.base-4,w,d,color,'Fundação',solid=True,area=r.area)
        if self.city or r.style in ('tile','village','awning'):
            self.part(p.at(0,-1.4),'Cornija',w+.9,2.3,d+.5,self.color if r.sector%2 else BLUE)
            self.part(p.at(0,-5.7),'Vidraça',w+.23,4.1,d+.25,'3665A0' if self.city else TURQ)
            if r.length>39:
                for side in SIDES:
                    for j in (-.36,-.12,.12,.36):
                        self.part(p.at(w*.5*side,-5.5,d*j),'Montante',.6,5,1.5,WHITE)
        elif r.style in ('trail','grove'):
            self.part(p.at(0,-1.2),'Grama',w+.7,2.2,d+.6,LEAF,stud=True)
    def cables(self,r):
        for sign in SIDES:
            x=sign*(r.width*.5-.8)
            last=None
            for i in range(5):
                t=i/4
                a=r.at(t*r.length,x)
                b=a.at(y=3.1+3.6*(2*t-1)**2)
                if i%2==0:
                    self.post(b.at(y=.42),a.y-.2,1.05,1.05,WOOD,'Amarra')
                else:self.beam(a,b,.32,.32,OAK,'Corda')
                if last:self.beam(last,b,.52,.52,OAK,'Cabo')
                last=b
    def scaffold(self,r):
        for sign in SIDES:
            x=sign*(r.width*.5-.7)
            for t in (.07,.93):
                self.post(r.at(r.length*t,x,1),self.base,1.05,1.05,GOLD,'Tubo')
            for y,v in ((-15,-2),(-2,-15)):
                self.beam(r.at(.07*r.length,x,y),r.at(.93*r.length,x,v),.72,.72,RED,'Contravento')
    def hazard(self,r,station,kind,x,w,h):
        f=self.part
        self.section=r.sector
        p=r.at(station,x)
        assert abs(x)+w*.5<=r.width*.5+.1,(r,station,x,w)
        tag=r.area
        if kind=='slide':
            color=RED if self.city else CORAL if self.sea else WOOD
            for side in SIDES:
                q=p.at(side*(w*.5-.8))
                f(q.at(y=h/2+.6),'Apoio',1.5,h+1.2,2.25,self.pole,True,area=tag)
                f(q.at(y=.55),'Sapata',1.93,1.1,2.55,GOLD)
            f(p.at(y=h+1.05),'Canal de slide',w,2.1,2.1,color,True,area=tag,shape=2 if self.city or self.forest else 1)
            for a in (-.4,.4):
                f(p.at(a*w,h+1.05),'Cinta',1,2.24,2.24,GOLD,shape=2 if not self.sea else 1)
            for n in (-1,0,1):
                f(p.at(0,.046,n*2.1-7),'Pintura',w*.52,.07,.79,WHITE)
        elif kind=='vault':
            c=WOOD if self.forest else CORAL if self.sea else RED
            f(p.at(y=h*.5),'Tronco' if self.forest else 'Mureta',w,h,2.25,c,True,area=tag,stud=True)
            f(p.at(y=h-.24),'Topo',w+.04,.56,2.32,GOLD)
            for side in SIDES:
                f(p.at(side*(w*.5-1.35),h*.5),'Faixa',1.2,h+.05,2.33,WHITE)
        elif kind=='unit':
            f(p.at(y=h*.5),'Condensadora',w,h,9,'8194AA',True,area=tag,stud=True)
            f(p.at(y=h-.16),'Aro',w+.1,.41,9.16,GOLD)
            f(p.at(y=h+.12),'Ventoinha',.28,7.4,7.4,INK,shape=2,roll=pi/2)
            for a in [-32,28,88]: f(p.at(0,h+.29,0,a),'Pá',6,.13,1.06,LIGHT)
            for y in (1,2,3):f(p.at(0,y,-4.52),'Veneziana',w-2,.4,.16,INK)
    def lip(self,q,w,c):
        self.part(q.at(0,.051),'Faixa de salto',w-.65,.09,1.48,c)
        for x in (-.32,-.24,.24,.32):
            self.part(q.at(x*w,.09),'Dente',.94,.08,1.53,WHITE)
    def recovery(self,p,gap,w,h,kind,side,section):
        self.section=section
        f=self.part
        basic=kind in ('light','shoal','bay')
        risk=kind in ('combo','wall','double')
        self.lip(p.at(s=-1.2),w,GOLD if basic else CYAN)
        self.lip(p.at(0,h,gap+1.2),w,WHITE)
        # A single non-query volume covers airborne travel at each opening.
        self.envelope(p,gap,w,22+max(0,-h))
        if risk:
            for sign in ([-side,side] if kind=='double' else [-side]):
                x=sign*(5.7 if kind=='double' else w*.5-.1)
                start=-12 if kind!='double' else -7
                end=gap-14 if kind=='combo' else gap+3
                a=p.at(x+sign*1.5,0,(start+end)/2)
                height=17
                f(a.at(y=(height+self.base-p.y)/2),'Parede de corrida',3,p.y-self.base+height,end-start,INK if self.city else 'C16B48' if self.sea else '536E75',True,area=ALT)
                for y,c in ((2,CYAN),(13,WHITE),(16,self.color)):
                    f(a.at(-sign*1.52,y),'Guia',.14,1.15,end-start-.12,c)
                # Blank wall face: no catchable trim or pillars in the contact band.
                f(a.at(0,17.26),'Coroamento',3.3,.6,end-start+.4,WHITE)
        if kind=='ledge':
            self.deck(Deck(p,gap,w,0,'ruin',ALT,section))
            return
        # An outside shelf drains forward on the main path. Failed chords instead
        # climb back towards takeoff. The painted lip meets the existing deck.
        depth=4.4 if basic else 11 if not risk else 15
        floor=min(h,0)-depth
        if kind=='shoal': floor=-4.15
        if kind=='bay':floor=-8.5
        q=p.at(0,floor)
        edge=w/2
        # Paired wall shafts have a gate out at their downstream end.
        if kind=='double':
            self.recover_shaft(p,gap,w,side,section)
            return
        rw=12
        ledge=q.at(side*rw/2,0,gap/2)
        c='4DDFD5' if kind=='shoal' else 'C99766' if not self.city else '81A1BD'
        f(ledge.at(y=-.7),'Raso' if kind=='shoal' else 'Patamar',w+rw,1.4,gap,c,True,area=REC,stud=True)
        for sg in SIDES:self.post(ledge.at(sg*((w+rw)/2-2),-1.3),self.base-3,1.6,1.6,self.pole)
        self.marker(ledge,'Markers/Recovery',('Leve' if basic and depth<5 else 'Intermediária')+' %02d'%self.idx)
        self.envelope(q.at(side*rw/2),gap,w+rw,8)
        if basic:
            length=25 if kind!='bay' else 33
            foot=q.at(side*(edge+rw/2),0,gap)
            rise=h-floor
        else:
            length=36 if risk else 31
            foot=q.at(side*(edge+rw/2),0,0,180)
            rise=-floor
        self.deck(Deck(foot,length,rw,rise,'escape',REC,section))
        self.deck(Deck(foot.at(0,rise,length),10,rw,0,'escape',REC,section))
        self.flag(foot.at(-rw*.4,0,2),7,MINT,1)
    def recover_shaft(self,p,gap,w,side,section):
        # The shaft has a shallow maintenance deck. Its only way out is a
        # series of jumps back to the roof using broad transverse landings.
        for i in range(3):
            d=gap/3
            a=p.at(0,-4*(3-i),i*d)
            self.deck(Deck(a,d,11.4,0,'escape',REC,section))
        self.marker(p.at(0,-12,4),'Markers/Recovery','Intermediária • Poço')
    def arch(self,p,width,finish=False):
        f=self.part
        pole=self.pole
        main=self.color
        for sign in SIDES:
            a=p.at(sign*width/2)
            f(a.at(y=11),'Pórtico',3.2,22,4.2,pole,True,area=MAIN)
            f(a.at(y=2),'Base',4.2,4,5.3,main,stud=True)
            self.beam(a.at(0,13),a.at(-sign*7,20),1.9,2.1,GOLD)
            for j in range(3):f(a.at(0,6+2.5*j),'Faixa',3.5,1,4.5,WHITE)
            self.flag(a.at(y=23),9,GOLD,sign)
        f(p.at(y=21),'Testeira',width+6,6,3.2,main,stud=True)
        f(p.at(y=21,s=-1.52),'Painel',width+1,5.2,.54,INK)
        f(p.at(y=24.24),'Coroa',width+7,.67,4,GOLD,stud=True)
        # Simple block lettering built into the gantry. No surface GUI.
        chars={'F':['111','100','110','100','100'],'I':['111','010','010','010','111'],
            'N':['1001','1101','1011','1001','1001'],'S':['111','100','111','001','111'],
            'H':['101','101','111','101','101'],'T':['111','010','010','010','010'],
            'A':['010','101','111','101','101'],'R':['110','101','110','101','101']}
        x=-12 if finish else -9
        for ch in ('FINISH' if finish else 'START'):
            for row,bits in enumerate(chars[ch]):
                for col,b in enumerate(bits):
                    if b=='1':f(p.at(x+col,(2-row)*.82+21,-1.86),'Letra',1,.82,.22,WHITE)
            x+=len(chars[ch][0])+1
        for sign in SIDES:
            for i in range(3):
                f(p.at((width*.5-3-2.4*i)*sign,21,-1.87),'Listras',1.25,4,.2,GOLD,roll=-.32)
        for i in range(20):
            for j in range(2):
                f(p.at((i-9.5)*width/20,.055,(j-.5)*2.4),'Quadriculado',width/20,.092,2.4,INK if (i+j)%2 else WHITE)
    def markers(self):
        m=self.m
        f=self.part
        self.section=1
        for i in range(12):
            q=m.start.at((i%6-2.5)*8.4,0,-(i//6)*9)
            self.marker(q,'Markers/Starts','%02d'%(i+1),4,.12,4)
            for sign in SIDES:
                f(q.at(sign*2.9,.04,0),'Box',.41,.074,4,WHITE)
            f(q.at(0,.04,-2),'Box',6.18,.074,.42,WHITE)
        self.arch(m.start.at(s=24),58)
        self.marker(m.goal,'Markers','Finish',57,.1,5)
        self.section=len(m.sectors)
        self.arch(m.goal,58,True)
        # Closed end of the runoff, with room to turn around.
        f(m.goal.at(0,2,73),'Parapeito',68,4,3,self.pole,True,area=MAIN,stud=True)
        for side in SIDES:
            for d in (-85,-55,-25,27,57):
                self.flag(m.goal.at(side*(30 if d<0 else 33),0,d),13,GOLD if d in (-55,27) else self.color,side)
        for n,(name,p,dist) in enumerate(m.sectors,1):
            self.section=n
            self.marker(p,'Markers/Sectors','%02d %s'%(n,name),25,.12,2)
            self.marker(p.at(y=.18),'Markers/FutureCheckpoints','%02d'%n,4,.14,4)
            if n>1:
                for sign in SIDES:self.flag(p.at(sign*19),11,self.color,sign)
        for name,side,p,d,off,high,lanes,line,loss in m.splits:
            self.section=lanes[0].sector
            self.marker(p.at(0,.1,8),'Markers/Alternatives',name,12,.12,6)
            self.flag(line[0].at(9,-side*(line[0].width*.5-.85)),10,CYAN,-side)
            self.flag(lanes[0].at(14,side*(lanes[0].width*.5-1.5)),13,GOLD,side)
            for leg in [lanes[0],line[0]]:
                color=GOLD if leg.area==MAIN else CYAN
                for i in (9,16,23):
                    f(leg.at(i,0,.062),'Entrada',leg.width*.48,.092,1.4,color,pitch=atan2(leg.rise,leg.length))
            for bend in (lanes[2],lanes[4]):
                self.flag(bend.at(bend.length*.53,side*(bend.width*.5-1.4)),9,GOLD,side)
            # Each bypass has a different interaction on the outer approach.
            if name in ('Billboard','Atrium','Quartz','Canopy'):
                self.hazard(lanes[1],lanes[1].length*.58,'vault',side*5,18,2.3)
            if name in ('Crane','Mercado','Aqueduct','Ferry'):
                self.hazard(lanes[5],lanes[5].length*.44,'slide',-side*5,18,3.12)
            if name in ('Blue Line','Grotto','Falls'):
                self.hazard(lanes[3],lanes[3].length*.5,'vault',-side*6,16,2.8)
    def tree(self,p,h=20,style='crown',color=LEAF):
        f=self.part
        r=h/20
        f(p.at(y=h*.34),'Tronco',3*r,h*.68,3*r,WOOD,stud=True)
        if style=='pine':
            for i,c in enumerate((PINE,color,LIME)):
                f(p.at(0,h*(.46+i*.23),0,i*12),'Galhada',r*(14-3*i),h*.28,r*(14-3*i),c,stud=True)
        elif style=='palm':
            for i in range(6):
                q=p.at(0,h*.68,0,i*60)
                self.beam(q,q.at(0,2.7*r,7*r),3.9*r,1.35*r,LEAF if i%2 else LIME,'Palma')
                self.beam(q.at(0,2.7*r,7*r),q.at(0,-2.1*r,12*r),3.1*r,1.35*r,PINE if i%2 else LEAF,'Ponta')
            for x in (-1.7,1.7):f(p.at(x*r,h*.62,-1.5*r),'Coco',2.4*r,2.4*r,2.4*r,BROWN)
        else:
            for x,y,z,w,c in [(0,.78,0,13,color),(5,.64,1,9,LEAF),(-4,.71,-3,8,PINE),(-2,1,0,8,LIME)]:
                f(p.at(x*r,y*h,z*r),'Copa',w*r,.72*w*r,w*r,c,stud=True)
    def planter(self,p,length=13):
        f=self.part
        f(p.at(y=.84),'Floreira',5,1.68,length,WHITE if self.city else WOOD,True,area=MAIN,stud=True)
        f(p.at(y=2.07),'Folhas',4.6,1.05,length-.4,LEAF,stud=True)
        for i,c in enumerate([WHITE,GOLD,RED,WHITE]):
            f(p.at((i%2-.5)*1.2,2.91,(i-1.5)*length*.21,15*i),'Flor',1.45,.88,1.48,c,stud=True)
    def cabin(self,p,w,d,h,c,awning=False):
        f=self.part
        f(p.at(y=h*.5),'Chalé',w,h,d,WHITE if self.sea else OAK,stud=True)
        f(p.at(0,4,-d*.5),'Porta',4,8,.36,WOOD)
        f(p.at(1,4,-d*.5-.25),'Trinco',.5,.5,.5,GOLD)
        for sign in SIDES:
            x=w*sign*.31
            f(p.at(x,6,-d*.5),'Janela',w*.21,4,.46,INK)
            f(p.at(x,6,-d*.5-.29),'Reflexo',w*.17,3.3,.17,CYAN)
            f(p.at(x,6,-d*.5-.44),'Caixilho',.42,3.4,.18,WHITE)
            f(p.at(0,h+2.3,sign*(d+4)*.25),'Telha',w+4,1.52,hypot(4.6,d/2+2),c,pitch=-sign*atan2(4.6,d/2+2),stud=True)
            f(p.at(sign*(w*.5-1),h*.5,-d*.5),'Canto',1.2,h,1.2,WOOD)
        f(p.at(0,h+4.6),'Cumeeira',w+4.4,1.3,1.6,GOLD)
        if awning:
            for i in range(7):
                f(p.at((i-3)*w/7,9,-d*.5-2),'Toldo',w/7,.7,5,WHITE if i%2 else c,pitch=.22)
    def clear(self,p,w,d,pad=3,claim=True):
        """2D separating axes for set dressing. Silhouettes stay out of running space."""
        if not self.anchors:
            for r in self.safe:
                self.anchors.append((r.at(r.length/2),r.width,r.length+2*r.overlap))
            for q,L,W,*_ in self.m.rifts:self.anchors.append((q.at(s=L/2),W+6,L))
        def intersects(q,u,v):
            dx,ds=q.x-p.x,q.s-p.s
            if abs(dx)+abs(ds)>w+d+u+v+2*pad:return False
            for a,b,k,m,n,o in [(p.a,q.a,w,d,u,v),(q.a,p.a,u,v,w,d)]:
                c,t=cos(radians(a)),sin(radians(a))
                cc,tt=abs(cos(radians(a-b))),abs(sin(radians(a-b)))
                if abs(dx*c-ds*t)>(k+n*cc+o*tt)/2+pad:return False
                if abs(dx*t+ds*c)>(m+n*tt+o*cc)/2+pad:return False
            return True
        if any(intersects(*rect) for rect in self.anchors):return False
        if any(intersects(*rect) for rect in self.occupied):return False
        if claim:self.occupied.append((p,w,d))
        return True
