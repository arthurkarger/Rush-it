from .layout import Plan

def plan():
    m=Plan('Wildwood','grove',108)
    g,t,j=m.go,m.turn,m.jump
    m.sector('Forest Entrance')
    g(132,70,0,'grove',(91,'vault',-10,29,2))
    t(38,96,50)
    g(58,48,8,'trail')
    g(83,46,0,'trail',(36,'vault',9,24,2.35))
    m.sector('Woodland Trail')
    t(-56,107,42,'trail')
    g(84,52,0,'trail',(36,'slide',-10,25,3))
    m.split('Quartz',1,206,86,35,'trail',6,
        [(46,5,20,'rock'),(42,0,20,'rock'),(-16,0,18,'shelf'),
         (53,0,19,'rock'),(49,-5,21,'rock')])
    g(61,52,0,'trail',(26,'vault',9,25,2.75))
    t(-26,64,43,'trail')
    m.sector('Treetop Village')
    g(78,40,19,'rope')
    g(58,52,0,'tree')
    m.split('Canopy',-1,280,110,32,'rope',16,
        [(59,15,19,'rope'),(41,0,20,'tree'),(-16,0,18,'net'),
         (66,0,15,'rope'),(-16,0,18,'net'),(36,0,21,'tree'),(46,-15,20,'rope')])
    g(67,52,0,'tree',(38,'vault',-10,23,2.7))
    t(58,113,38,'rope')
    m.sector('Ancient Ruins')
    g(55,42,10,'stairs')
    g(71,52,0,'ruin',(36,'vault',12,23,2.9))
    m.split('Aqueduct',1,255,103,32,'ruin',0,
        [(68,0,19,'ruin'),(-42,0,18,'wall'),(43,0,20,'ruin'),
         (-7,4.65,19,'ledge'),(54,0,20,'ruin'),(41,-4.65,21,'ruin')])
    g(57,54,0,'ruin')
    t(47,95,42,'ruin')
    m.sector('Waterfall Crossing')
    g(68,43,0,'rock')
    j(13,42,0,'bay',-1)
    g(61,50,0,'rock')
    m.split('Falls',-1,276,119,32,'rope',0,
        [(62,0,20,'rock'),(-51,0,19,'combo'),(58,0,19,'rock'),
         (-41,0,19,'double'),(64,0,20,'rock')])
    g(68,54,0,'rock')
    t(-34,84,44,'trail')
    m.sector('Forest Descent')
    g(53,44,-10,'trail')
    g(51,44)
    j(12,44,-10,'light')
    g(93,48,0,'trail',(59,'slide',9,24,3.05))
    t(-48,112,46,'trail')
    g(64,44,-13,'trail')
    g(65,44,0,'trail',(37,'vault',-7,27,2.5))
    m.sector('Final Clearing')
    t(21,66,46)
    g(58,48,-4,'trail')
    g(72,50,0,'grove',(32,'vault',0,23,2.3))
    j(11,48,0,'light',-1)
    g(125,64,0,'grove')
    m.finish()
    return m

from .layout import Point,Deck
from .kit import (WHITE,GOLD,MINT,TURQ,CYAN,INK,LEAF,LIME,PINE,WOOD,OAK,BROWN,STONE,LIGHT,
                  MAIN,ALT,REC,SIDES)
from math import sin,pi,cos,hypot
MOSS='779044'
SHADE='235651'
FERN='5BCD36'
SLATE='536571'
MARBLE='BECAAD'
CEDAR='69352A'

def roots(k,q,r,h):
    for j in range(5):
        p=q.at(0,0,0,j*72)
        k.beam(p.at(0,h,r*.44),p.at(0,-.3,r*1.47),r*.33,r*.32,CEDAR if j%2 else WOOD,'Raiz')

def elder(k,p,height=72,r=13):
    f=k.part
    f(p.at(y=height*.34),'Tronco mestre',r,height*.68,r,CEDAR,stud=True)
    roots(k,p,r,height*.22)
    for t in range(4):
        q=p.at(a=t*90+17)
        k.beam(q.at(0,height*.32,0),q.at(0,height*.7,r*1.3),r*.42,r*.42,WOOD,'Ramo')
        f(q.at(0,height*.72,r*1.22),'Copa baixa',r*1.84,r*1.22,r*1.91,PINE if t%2 else LEAF,stud=True)
        f(q.at(1,height*.72+r*.7,r*1.29),'Copa ao sol',r*1.5,r*.46,r*1.7,LEAF if t%2 else LIME,stud=True)
    f(p.at(y=height*.87),'Copa alta',r*2.35,r*1.74,r*2.35,FERN,stud=True)
    f(p.at(0,height*.87+r,0,15),'Topo',r*1.83,r*.64,r*1.91,LIME,stud=True)

def totem(k,p,height,ruin=False):
    f=k.part
    c=SLATE if ruin else WOOD
    f(p.at(y=height/2),'Pilar',5,height,5,c,stud=True)
    for y,h,w,mat in [(1.1,2.2,7.5,MARBLE if ruin else CEDAR),(3,.95,6.2,GOLD),
                       (height-2.1,.9,5.3,TURQ),(height,1.7,7.1,MARBLE if ruin else CEDAR)]:
        f(p.at(y=y),'Anel',w,h,w,mat,stud=True)
    f(p.at(0,height*.56,-2.54),'Pedra do rio',3,3,.33,GOLD,roll=pi/4)
    f(p.at(0,height*.56,-2.77),'Turquesa',1.85,1.85,.21,TURQ,roll=pi/4)
    f(p.at(y=height+1.65),'Limo',6,1.7,7,LEAF,stud=True)

def temple(k,p,w,h):
    f=k.part
    for s in SIDES:
        a=p.at(s*w/2)
        totem(k,a,h,True)
        for j in range(3):
            f(a.at(-s*(j+1)*2,h-3+j*1.55),'Aduela',5,2,5.3,STONE)
        for j in range(3):
            length=3+(3*j+int(s))%6
            f(a.at((j-1)*1.2,h+2-length/2,-3.55),'Cipó',.86,length,.7,PINE if j==1 else LEAF,stud=True)
    f(p.at(y=h+1),'Lintel',w+10,3.7,7,MARBLE,stud=True)
    f(p.at(y=h+3.65),'Musgo',w+8.5,1.6,7.5,LEAF,stud=True)
    for i in (-1,0,1):
        f(p.at(7*i,h+1,-3.56),'Inscrição',3.4,3.4,.48,SLATE,roll=pi/4)
        f(p.at(7*i,h+1,-3.93),'Gema',2.15,2.15,.37,TURQ if i else GOLD,roll=pi/4)

def treehouse(k,p,c):
    f=k.part
    ground=k.base
    k.post(p.at(0,34),ground,15,15,CEDAR,'Sequoia')
    for sign in SIDES:
        k.beam(p.at(sign*6,-25),p.at(sign*18,-1),3.6,3.6,WOOD,'Galho')
        k.beam(p.at(0,-23,sign*6),p.at(0,-1,sign*17),3.2,3.2,WOOD,'Galho')
    f(p.at(y=-1),'Plataforma da casa',42,2.4,38,OAK,stud=True)
    for sign in SIDES:
        f(p.at(sign*19,2),'Balaústre',1.5,4.2,37,WOOD,stud=True)
    k.cabin(p.at(0,0,2),27,21,14,c,True)
    for i in range(5):
        q=p.at(0,34,0,i*72)
        k.beam(q.at(y=-16),q.at(s=16),4,5,WOOD)
        f(q.at(0,3,16),'Folhagem',28,13,24,LEAF if i%2 else PINE,stud=True)
        f(q.at(0,11,17),'Folhagem',23,5,20,LEAF if i%2==0 else LIME,stud=True)
    f(p.at(y=49),'Coroa',41,19,40,LEAF,stud=True)
    f(p.at(y=61),'Coroa',34,7,33,LIME,stud=True)
    k.flag(p.at(-17,0,-12),14,GOLD)

def cascade(k,q,scale=1):
    """Strata, a rim, twin curtains and a stepped plunge pool in a single cliff."""
    f=k.part
    base=k.base
    for i in range(-3,4):
        h=(145+14*abs(i)+11*(i%3))*scale
        p=q.at(i*27,base-q.y,abs(i)*-7)
        f(p.at(y=h*.5),'Desfiladeiro',30,h,54,SLATE if i%2 else STONE,stud=True)
        for t in (0,.32,.71):
            f(p.at(0,h*t+3,-1),'Estrato',31,6,56,'6F8187' if t else SHADE,stud=True)
        f(p.at(0,h+1),'Musgo',31,2.5,56,LEAF,stud=True)
        if i:k.tree(p.at(0,h+2,2),32+abs(i)*4,'pine')
        if abs(i)>1:
            k.stone(p.at(0,0,-36),33,h*.58,32,STONE,LEAF)
            k.stone(p.at(0,0,-47),34,h*.24,35,SLATE,LEAF)
            continue
        # Each stream descends from a channel on top of a rock column.
        f(p.at(0,h+2.65,-7),'Rio',25,1.65,47,TURQ,stud=True)
        f(p.at(0,h*.5+1,-30),'Cortina',25,h+4,4,TURQ)
        for j in range(5):
            x=j*5-10
            ht=h*(.51+(j%3)*.17)
            f(p.at(x,h+3.45-ht*.5,-32.3),'Véu',4.4,ht,1.34,CYAN if j%2 else '86F5FD')
            f(p.at(x,3+(j%3),-34-(j%2)*7,10*j),'Espuma',10,5+j,15,WHITE,stud=True)
        f(p.at(0,h+3.5,-30),'Crista',25,2.5,7,WHITE)
    f(q.at(0,base-q.y+.3,-78),'Poço',182,.7,145,'009FAC')
    for j in range(10):
        f(q.at((j-5)*12,base-q.y+.83,-60-11*(j%3)),'Marola',10,.27,1.3,'96FDFF')

def art(k):
    m=k.m
    a=m.decks
    f=k.part
    base=k.base
    k.section=1
    for j in (680,2260):
        f(Point(0,base-2,j),'Curso de água',2048,4,1580,'189DAE',shadow=False)
    # The treeline follows the ground beyond the footprint of all traversable geometry.
    for j in range(-1,31):
        for i in range(-9,10):
            p=Point(i*77+(j%2)*32,base,j*102,((3*i+j)%5-2)*6)
            dist=min(hypot(p.x-r.at(r.length/2).x,p.s-r.at(r.length/2).s) for r in a)
            if dist>438 or dist<106:continue
            if 1560<p.s<2080 and -222<p.x<333 or (p.s>2840 and abs(p.x-318)<132):continue
            k.section=max(n for n,(_,q,_) in enumerate(m.sectors,1) if n==1 or q.s<=p.s)
            if not k.clear(p,72,79,0,False):continue
            h=41+((3*i+2*j)%7)*8+max(0,dist-180)*.46
            k.stone(p,98,h,129,'587577' if dist>175 else BROWN,PINE if dist>238 else LEAF)
            v=p.at(y=h+.8)
            k.tree(v,28+7*((j+i)%6),'pine',PINE if i%2 else FERN)
            if dist<204:
                k.tree(v.at(26,0,26),35,'crown')
                k.tree(v.at(-22,0,-25),46,'pine')
    # Rooted terraces, lateral trails and naturally accessible lower slopes.
    for idx,sign in [(1,-1),(1,1),(6,-1),(11,1),(23,1),(27,-1),(40,1),(46,-1),(63,1),
                     (74,-1),(79,-1),(84,1),(89,-1),(89,1)]:
        r=a[idx]
        k.section=r.sector
        rise=6 if idx not in (27,40,63,74) else 10
        foot=r.at(5,sign*(r.width*.5+7),-rise)
        style='tree' if idx in (27,40) else 'trail'
        k.deck(Deck(foot,17,14,0,style,REC,r.sector))
        k.deck(Deck(foot.at(s=17),26,14,rise,'escape',REC,r.sector))
        k.deck(Deck(foot.at(y=rise,s=43),10,14,0,style,REC,r.sector))
        k.flag(foot.at(sign*5,0,17),7,MINT,sign)
        k.marker(foot.at(s=6),'Markers/Recovery','Retorno %02d'%idx)
    for idx in (1,6,11,23,78,79,84,88,89):
        r=a[idx]
        k.section=r.sector
        for sign in SIDES:
            q=r.at(12 if idx!=1 else 47,sign*(r.width/2-1))
            k.stone(q,5.4,3.3,7,SLATE,LEAF,7*sign)
            for j in range(3):
                f(q.at(-sign*1.4,4.6,(j-1)*1.8,22*j),'Flor',1.4,1.3,1.4,WHITE if j%2 else GOLD,stud=True)
        if idx in (1,11,79,89):
            for sign in SIDES:totem(k,r.at(r.length-16,sign*(r.width*.5-3)),13)
    for idx in (26,27,36,37,38,40):
        r=a[idx]
        k.section=r.sector
        q=r.at(r.length/2,0,-1.5)
        k.post(q,base,10,12,CEDAR,'Tronco de sustentação')
        for sign in SIDES:k.beam(q.at(y=-19),q.at(sign*(r.width*.5-2)),3,3,WOOD)
    # Hand-placed landmarks at forks. The shorter lines cut the inside of each turn.
    for name,side,p,d,off,h,lanes,line,loss in m.splits:
        k.section=lanes[0].sector
        q=p.at(side*off*.55,base-p.y,d/2)
        if name=='Quartz':
            k.stone(q,44,67,82,SLATE,LEAF)
            elder(k,q.at(y=68),61,11)
            k.stone(q.at(0,0,42),38,59,21,STONE,LIME)
            k.stone(q.at(0,0,-41),32,54,23,STONE,LIME)
            k.hazard(line[1],16,'vault',0,16,2.75)
        elif name=='Canopy':
            for i in (-1,0,1):
                b=q.at(0,p.y-base-9+15*(1-abs(i)),i*59,90)
                treehouse(k,b,TURQ if i else GOLD)
                if i<1:
                    k.beam(b.at(-19,-.42),b.at(-40,14.58 if i<0 else -15.42),9,1.25,OAK,'Ponte de acesso')
            for i in (1,5):
                lane=lanes[i]
                v=lane.at(lane.length*.51,side*48,1,-side*90)
                if k.clear(v,49,49):treehouse(k,v,'EF6946')
        elif name=='Aqueduct':
            k.stone(q,53,92,104,SLATE,LEAF)
            for i in range(3):
                f(q.at(0,95+6*i),'Degrau',51-7*i,6,95-10*i,MARBLE,stud=True)
            temple(k,q.at(y=110),28,25)
            for r in (lanes[1],lanes[5]):
                temple(k,r.at(r.length/2),r.width-4,17)
            k.hazard(line[2],25,'vault',-3,12,2.85)
        elif name=='Falls':
            cascade(k,p.at(123,base-p.y,d*.51,90))
            k.stone(q,43,67,70,SLATE,LEAF)
            k.tree(q.at(y=68),35,'pine')
            for n in (-1,1):
                k.stone(q.at(0,0,50*n),36,46,35,STONE,LEAF)
                k.tree(q.at(0,47,50*n),29,'crown')
        k.occupied.append((q,54,161))
    for idx in (46,58):
        r=a[idx]
        k.section=r.sector
        temple(k,r.at(r.length*.79 if idx==46 else 24),r.width-6,20)
    for i,r in enumerate(a):
        k.section=r.sector
        if r.area!=MAIN:continue
        for sign in SIDES:
            if r.sector==5:continue
            for j in range(11,int(r.length),38):
                dist=35+(j+2*i)%14
                p=r.at(j,sign*(r.width*.5+dist))
                if not k.clear(p,42,40,2):continue
                q=p.at(0,base-p.y)
                h=p.y-base-6-(i%4)*4
                k.stone(q,52,h,51,SLATE if r.sector in (3,4) else BROWN,LEAF)
                b=q.at(y=h+1)
                if r.sector==4:
                    totem(k,b,33+i%5*6,True)
                    k.tree(b.at(11,0,9),28,'pine')
                elif i%3==0 or r.sector==3:
                    elder(k,b,57+(i%4)*8,12)
                else:
                    k.tree(b,40+(i%3)*9,'pine')
                    k.tree(b.at(13,0,-13),29)
                    k.tree(b.at(-12,0,14),26,'crown',FERN)
    # Layer the banks at the waterline. The canopy and the waterfall span a real gorge.
    for i,r in enumerate(a):
        if r.sector in (3,5) or r.area!=MAIN:continue
        k.section=r.sector
        p=r.at(r.length*.5)
        for sign in SIDES:
            q=p.at(sign*(r.width*.5+16),base-p.y)
            h=p.y-base-24-4*((i+sign)%3)
            k.stone(q,47,h,r.length+9,BROWN,LEAF if i%2 else FERN)
            for j in range(0,int(r.length),29):
                q=r.at(j+4,sign*(r.width*.5+7),-15)
                k.stone(q.at(y=base-q.y),14,q.y-base,20,SLATE,PINE,8*sign)
                k.tree(q.at(y=1),15,'pine',LEAF)
    # A pair of landmark trees at the finish.
    k.section=7
    q=m.goal
    for sign in SIDES:
        p=q.at(sign*57,base-q.y,42)
        k.stone(p,43,q.y-base,71,BROWN,LEAF)
        elder(k,p.at(y=q.y-base),91,18)
    cascade(k,q.at(0,base-q.y,170),.79)
