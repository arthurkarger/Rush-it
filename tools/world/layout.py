"""Authoring units are studs. A positive heading turns right. Distances refer to deck tops."""
from dataclasses import dataclass
from math import sin,cos,radians,degrees,atan2,hypot,sqrt
from pathlib import Path

@dataclass(frozen=True)
class Point:
    x:float=0
    y:float=100
    s:float=0
    a:float=0
    def at(self,x=0,y=0,s=0,a=0):
        c,t=cos(radians(self.a)),sin(radians(self.a))
        return Point(self.x+c*x+t*s,self.y+y,self.s+c*s-t*x,self.a+a)
    def xyz(self):
        return (self.x,self.y,-self.s)

@dataclass
class Deck:
    start:Point
    length:float
    width:float
    rise:float
    style:str
    area:str
    sector:int
    overlap:float=0
    def at(self,s,x=0,h=0,a=0):
        return self.start.at(x,h+self.rise*s/self.length,s,a)

MAIN='Playable Area'
ALT='Advanced Route'
REC='Recovery Area'
ART='Decorative Area'
LIMIT='Out of Bounds'
FALL='Fall Zone'

class Plan:
    def __init__(self,name,style,y=100):
        self.name=name
        self.style=style
        self.start=self.p=Point(y=y)
        self.sectors=[]
        self.decks=[]
        self.hazards=[]
        self.rifts=[]
        self.splits=[]
        self.distance=0
        self.turns=[]
        self.events=[]
        self.deck(self.p.at(s=-34),34,70,0,style,MAIN)
    def sector(self,name):
        self.sectors.append((name,self.p,self.distance))
    def deck(self,p,d,w,h,style,area=MAIN,overlap=0):
        span=Deck(p,d,w,h,style,area,max(1,len(self.sectors)),overlap)
        self.decks.append(span)
        return span
    def go(self,d,w=44,h=0,style=None,*features):
        """Each feature is (station, type, lateral center, width[, height])."""
        r=self.deck(self.p,d,w,h,style or self.style)
        for f in features:
            assert 8<=f[0]<=d-8 and not h,f
            self.hazards.append((r,*f))
        self.p=r.at(d)
        self.distance+=hypot(d,h)
        return r
    def turn(self,angle,length,w=42,style=None,h=0):
        # A faceted circular arc with miter overlap. Each seam is level on the centreline.
        n=max(2,round(abs(angle)/14))
        step=angle/n
        gap=abs(w*.5*sin(radians(step)))+.15
        for i in range(n):
            p=self.p.at(a=step/2)
            self.deck(p,length/n,w,h/n,style or self.style,MAIN,gap)
            self.p=p.at(y=h/n,s=length/n,a=step/2)
        self.turns.append((self.p,angle))
        self.distance+=hypot(length,h)
    def jump(self,gap=11,w=40,landing=0,save='light',side=1):
        assert 0<gap<=0.75*(52+sqrt(52**2-392.4*landing))*36/196.2
        self.rifts.append((self.p,gap,w,landing,save,side,len(self.sectors)))
        self.distance+=gap
        self.p=self.p.at(y=landing,s=gap)
    def split(self,kind,side,run,offset,width,style,high,spans):
        """Sweeping outside lane, skill line along its chord, then a flat merge.
        Spans are lengths, rises, deck widths and surface keys. A negative length
        reserves air over a recovery pocket or a critical drop.
        """
        assert abs(sum(abs(s[0]) for s in spans)-run)<.01
        before=self.p
        # Outside arc reaches a distinct landmark before turning back to the merge.
        # Tailor the tangent points to a square, bay, ridge or island.
        profiles={
            'Billboard':[(.13,.27),(.30,.8),(.41,1),(.62,1),(.75,.77),(.89,.28)],
            'Crane':[(.15,.28),(.33,.83),(.47,1),(.60,1),(.72,.87),(.87,.36)],
            'Blue Line':[(.14,.20),(.30,.72),(.43,1),(.55,.98),(.71,.62),(.86,.23)],
            'Ferry':[(.16,.33),(.29,.84),(.42,1),(.57,.97),(.69,.75),(.84,.25)],
            'Mercado':[(.13,.23),(.27,.76),(.37,.98),(.62,1),(.72,.81),(.88,.25)],
            'Atrium':[(.15,.30),(.30,.88),(.46,1),(.57,1),(.71,.79),(.88,.24)],
            'Grotto':[(.15,.18),(.33,.65),(.43,.94),(.56,1),(.69,.78),(.87,.26)],
            'Quartz':[(.12,.25),(.30,.83),(.42,.95),(.55,.93),(.72,.55),(.86,.23)],
            'Canopy':[(.13,.29),(.28,.81),(.42,.99),(.55,1),(.70,.69),(.86,.22)],
            'Aqueduct':[(.12,.26),(.25,.74),(.37,1),(.62,1),(.73,.85),(.88,.32)],
            'Falls':[(.16,.23),(.33,.67),(.45,.94),(.57,1),(.71,.86),(.86,.34)]}
        knots=[(0,0),*profiles[kind],(1,0)]
        length=0
        lanes=[]
        for i,((t,x),(u,v)) in enumerate(zip(knots,knots[1:])):
            dx=(v-x)*side*offset
            ds=(u-t)*run
            d=hypot(dx,ds)
            yaw=degrees(atan2(dx,ds))
            p=before.at(x*side*offset,0,t*run,yaw)
            lane=self.deck(p,d,width,0,style,MAIN,10)
            lanes.append(lane)
            length+=d
        self.distance+=length
        # Chord enters and exits on the inner shoulder of the two junctions.
        origin=before.at(x=-side*14)
        p=origin
        direct=[]
        for d,h,w,mat in spans:
            if d>0:
                direct.append(self.deck(p,d,w,h,mat,ALT))
            else:
                self.rifts.append((p,-d,w,h,mat,side,len(self.sectors)))
            p=p.at(y=h,s=abs(d))
        assert abs(p.y-before.y)<.01,kind
        self.splits.append((kind,side,origin,run,offset,high,lanes,direct,(length-run)/36))
        self.p=before.at(s=run)
        return lanes,direct
    def finish(self,runoff=76):
        self.goal=self.p
        self.deck(self.p,runoff,70,0,self.style)
    def report(self):
        print(self.name,round(self.distance),'studs',round(self.distance/36,1),'to',round(self.distance/29,1),'s')
        for k,side,p,d,offset,h,lanes,direct,dt in self.splits:
            print(' ',k,round(dt,2),'s',round(p.s))
        for r in self.decks:
            assert r.length>0 and abs(r.rise/r.length)<.53
        for a,b in zip(self.sectors,self.sectors[1:]+[('end',self.goal,self.distance)]):
            print(' ',a[0],round(b[2]-a[2]),tuple(round(v) for v in a[1].xyz()))
