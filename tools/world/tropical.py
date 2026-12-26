from .layout import Plan

def plan():
    m=Plan('Tropical','beach',92)
    g,j,t=m.go,m.jump,m.turn
    m.sector('Beach Promenade')
    g(142,70,0,'beach',(86,'vault',10,34,2.1))
    t(-31,91,54)
    g(65,50,6,'ramp')
    g(91,48,0,'tile',(36,'vault',-8,27,2.4))
    t(46,107,44,'tile')
    g(47,42,-6,'timber')
    m.sector('Boardwalk')
    g(69,42,0,'timber',(29,'slide',-8,23,3.1))
    j(11,42,0,'shoal')
    g(65,52,0,'timber')
    m.split('Ferry',-1,225,101,34,'timber',0,
        [(91,0,22,'timber'),(-34,0,22,'return'),(100,0,22,'timber')])
    g(77,54,0,'timber',(33,'vault',-8,30,2.5))
    j(12,44,0,'shoal',-1)
    g(48,46,0,'timber')
    t(42,98,42,'timber')
    m.sector('Tropical Village')
    g(82,56,0,'beach',(45,'vault',12,22,2.6))
    m.split('Mercado',1,262,99,38,'village',10,
        [(50,10,20,'awning'),(50,0,24,'awning'),(-15,0,23,'alley'),
         (80,0,23,'awning'),(-16,0,22,'alley'),(51,-10,23,'awning')])
    g(65,54,0,'village')
    t(-74,147,47,'village')
    m.sector('Resort Heights')
    g(70,44,14,'stairs')
    g(66,52,0,'tile',(32,'vault',10,26,2.8))
    m.split('Atrium',-1,212,88,32,'tile',0,
        [(62,0,21,'tile'),(-42,0,20,'wall'),(108,0,21,'tile')])
    g(70,50,12,'stairs')
    g(61,46,0,'tile',(24,'slide',-9,24,3))
    t(-28,70,44,'cliff')
    m.sector('Coastal Cliffs')
    g(64,44,0,'cliff')
    j(13,40,0,'bay')
    g(75,52,0,'cliff')
    m.split('Grotto',1,265,113,32,'cliff',0,
        [(74,0,19,'cliff'),(-53,0,19,'combo'),(65,0,21,'cliff'),
         (-16,0,21,'shelf'),(57,0,22,'cliff')])
    g(52,54,0,'cliff')
    t(67,122,42,'cliff')
    g(55,43,-12,'cliff')
    m.sector('Sunset Pier')
    g(56,46,-14,'timber')
    t(24,78,47,'timber')
    g(83,48,0,'timber',(39,'slide',5,32,3.15))
    j(13,46,0,'shoal',1)
    g(80,48,0,'timber',(38,'vault',-11,24,2.8))
    g(144,64,0,'timber')
    m.style='timber'
    m.finish()
    return m

from math import pi,sin,cos
from .kit import (WHITE,INK,GOLD,BLUE,TURQ,CYAN,WOOD,OAK,RED,CORAL,LEAF,LIME,PINE,SAND,
                  SIDES,MAIN,REC,ART,STONE,MINT)
from .layout import Point,Deck

def parasol(k,p,c):
    f=k.part
    f(p.at(y=4),'Haste',.53,8,.53,WHITE)
    for j in range(8):
        q=p.at(a=j*45)
        f(q.at(0,7,3),'Ombrelone',3.1,1,6.7,c if j%2 else WHITE,pitch=-.33)
    f(p.at(y=8.3),'Pino',1,1,1,GOLD)
    for s in SIDES:
        f(p.at(s*3,.66,6),'Espreguiçadeira',3.4,.9,7,WHITE,stud=True)
        f(p.at(s*3,1.24,6),'Toalha',2.8,.3,5.5,c)
        f(p.at(s*3,2,2),'Encosto',3.4,.54,3.8,WHITE,pitch=-.69)

def beacon(k,p):
    f=k.part
    # The lighthouse stands on a ring of wave-cut sandstone.
    for j in range(5):
        k.stone(p.at(0,j*5,0,14*j),81-9*j,5.2,67-8*j,'BE7753' if j<3 else SAND,LEAF if j==4 else None)
    for j in range(6):
        d=31-2*j
        f(p.at(y=32+j*14),'Farol',14,d,d,WHITE if j%2==0 else CORAL,shape=2,roll=pi/2)
        if j%2:
            f(p.at(0,32+j*14,-d/2),'Vigia',4.5,6.4,1.2,INK)
    for y,d,c in [(109,29,INK),(111,28,GOLD),(125,23,INK),(127,21,CORAL),(129,14,CORAL),(131,7,WHITE)]:
        f(p.at(y=y),'Galeria',2.1,d,d,c,shape=2,roll=pi/2)
    f(p.at(y=118),'Lente',12,15,15,'FFEC8B',shape=2,roll=pi/2,mat=288)
    for j in range(6):
        f(p.at(a=j*60).at(0,118,8),'Armação',1.05,13,1.05,INK)
    k.flag(p.at(y=132),14,CORAL)

def boat(k,p,c,sail=True):
    f=k.part
    f(p.at(y=1),'Casco',12,3,29,c,stud=True)
    f(p.at(y=2.8),'Convés',12.4,.8,30,WHITE)
    f(p.at(y=3.5),'Banco',10,.75,21,OAK,stud=True)
    f(p.at(0,2,15),'Proa',8,2.8,4,c)
    if sail:
        f(p.at(y=18),'Mastro',.9,31,.9,WOOD)
        for i in range(5):
            f(p.at(0,9+i*4.9,-(6-i)),'Vela',.65,5,12-i*2,WHITE if i!=1 else c)
        k.flag(p.at(y=33),5,GOLD)
    else:
        f(p.at(0,6,-3),'Cabine',8,5,9,TURQ)
        f(p.at(0,9,-3),'Teto',9,1,11,WHITE)
    for s in SIDES:f(p.at(8*s,.25,-14,10*s),'Espuma',1,.18,17,'A5FFEA')

def hotel(k,p,w,d,levels,color):
    f=k.part
    h=12*levels
    f(p.at(y=h/2),'Hotel',w,h,d,WHITE,stud=True)
    f(p.at(y=h+1),'Cobertura',w+4,2.2,d+3,color,stud=True)
    f(p.at(y=h+4),'Solário',w*.64,5,d*.68,WHITE)
    for i in range(levels):
        f(p.at(y=6+12*i),'Vidro',w+.3,6,d+.3,'1984B8')
        for sign in SIDES:
            f(p.at(0,i*12+2,sign*(d*.5+2)),'Sacada',w+1,1.4,6,WHITE)
            f(p.at(0,i*12+4,sign*(d*.5+4.5)),'Guarda-corpo',w+1,2.9,1,color)
    for j in (-.48,-.25,0,.25,.48):
        f(p.at(j*w,h*.5),'Coluna',1.3,h,d+.7,color if j==0 else WHITE)
    for sign in SIDES:k.tree(p.at(sign*w*.25,h+6.5),19,'palm')

def sands(k,p,w,d,h):
    k.post(p,k.base-5,w,d,'EDB467','Areia')
    k.part(p.at(y=-.48),'Praia',w+.55,1,d+.5,SAND,stud=True)
    for i in SIDES:
        k.part(p.at(w*.45*i,-h*.59),'Banco',w*.33,h*.7,d*1.02,'FFDF94',stud=True)
        k.part(p.at(w*.60*i,-h+.21),'Espuma',w*.11,.3,d,'ACFFED')

def art(k):
    f=k.part
    m=k.m
    a=m.decks
    base=k.base
    k.section=1
    for z in (610,2550):
        f(Point(130,base-2,z),'Oceano',2048,4,1940,'0BBCCF',shadow=False)
    # Coloured shallows and small wavelets break up the water without particles.
    for n in range(88):
        p=Point(-482+((n*221)%1330),base+.065,n*35-85,(n%5)*3)
        f(p,'Marola',18+(n%6)*6,.11,1.24,'69F7EB',shadow=False)
        f(p.at(13,0,3.1),'Reflexo',12,.1,.8,'91FCED',shadow=False)
    for j in range(17):
        x=-358 if j%2 else 807
        q=Point(x,base,174*j+19,(j%5)*14)
        for t in range(3):
            k.stone(q.at(0,t*16,0,12*t),130-t*27,16.25,119-28*t,'CE8260',LEAF if t==2 else 'EFA870')
        k.tree(q.at(0,49),39,'palm')
    # Red and white navigation tower aligned with the last 210 studs of pier.
    q=m.goal.at(-25,base-m.goal.y,162)
    beacon(k,q)
    k.occupied.append((q,96,92))
    # Coastline behind the playable terraces. Low tidal shelves are outside
    # the marked return coves, well below the hotel and market circulation.
    for idx in (1,3,5,7,26,38,41,45,51,56):
        r=a[idx]
        q=r.at(r.length/2,-61,base-r.start.y+2.35)
        sands(k,q,184,152,2.35)
    # A family of side beaches, below the promenade. Walk or jump back via the green access.
    for index,sign in [(1,-1),(1,1),(5,-1),(26,1),(38,-1)]:
        r=a[index]
        k.section=r.sector
        w=31
        d=r.length-10
        p=r.at(5,sign*(r.width*.5+w/2),-8)
        if index==5:p=r.at(5,sign*(r.width*.5+w/2),-12)
        q=p.at(s=d*.5)
        sands(k,q,w,d,p.y-base)
        f(q.at(y=-.52),'Areia compacta',w,1,d,SAND,True,area=REC)
        k.envelope(p,d,w,8)
        k.marker(p.at(0,0,12),'Markers/Recovery','Praia %02d'%index)
        z=min(31,d-17)
        foot=p.at(-sign*(w/2-6),0,d-z-10)
        k.deck(Deck(foot,z,12,r.start.y-p.y,'escape',REC,r.sector))
        k.deck(Deck(foot.at(0,r.start.y-p.y,z),10,12,0,'escape',REC,r.sector))
        k.flag(foot.at(sign*5,0,1),7,MINT,sign)
        k.tree(p.at(sign*6,0,d*.74),26,'palm')
        parasol(k,p.at(sign*6,0,14),CORAL if sign==1 else TURQ)
    for index in (1,5,26,38,45,56):
        r=a[index]
        k.section=r.sector
        for sign in SIDES:
            x=sign*(r.width/2-3)
            k.planter(r.at(12,x),10)
            k.tree(r.at(12,x,2),33 if index==1 else 24,'palm')
    k.section=2
    # Mooring piles, rescue rings and small craft frame actual pier edges.
    for i in [9,10,11,19,20,21,22,78,81,82,83,84]:
        r=a[i]
        k.section=r.sector
        for j in range(8,int(r.length)-3,27):
            for sign in SIDES:
                x=sign*(r.width/2-.88)
                p=r.at(j,x)
                k.post(p.at(y=3),base-3,1.7,1.7,WOOD,'Cabeço')
                f(p.at(y=2.5),'Cinta',1.87,.48,1.87,WHITE)
                if (i+j+sign)%4==0:
                    f(p.at(-sign,1.6,0),'Boia',.74,3,3,CORAL,shape=2)
                    f(p.at(-sign*1.4,1.6,0),'Centro',.11,1.58,1.58,SAND,shape=2)
    for idx,side in [(10,-1),(11,1),(19,1),(21,-1),(22,1),(78,-1),(81,1),(82,-1),(83,1),(84,-1)]:
        r=a[idx]
        k.section=r.sector
        p=r.at(r.length*.5,side*(r.width/2+19),base-r.start.y,side*13)
        if k.clear(p,15,40):boat(k,p,CORAL if side==1 else GOLD,idx%3!=0)
    for name,side,p,d,off,h,lanes,line,loss in m.splits:
        k.section=lanes[0].sector
        q=p.at(side*.52*off,base-p.y,d/2)
        if name=='Ferry':
            # A fishing hut at the turning basin.
            k.post(q.at(y=10),base-5,44,65,WOOD,'Ancoradouro')
            f(q.at(y=10),'Trapiche',45,1,67,OAK,stud=True)
            k.cabin(q.at(y=10.5),32,26,14,CORAL,True)
            k.flag(q.at(0,29),15,GOLD)
            boat(k,q.at(-side*29,0,-1),BLUE,False)
        if name=='Mercado':
            sands(k,q.at(y=3.65),174,292,3.65)
            sands(k,q.at(y=11),49,96,11)
            for j in range(5):
                inn=p.at(-side*61,base-p.y+4,38+47*j,side*90)
                k.cabin(inn,33,32,15+(j%2)*4,(GOLD,CORAL,TURQ)[j%3],True)
                k.tree(inn.at(18,0,-6),27,'palm')
            for j in range(3):
                inn=p.at(side*141,base-p.y+4,79+j*52,-side*90)
                sands(k,inn,56,64,4)
                k.cabin(inn,32,30,12,(TURQ,CORAL,GOLD)[j],True)
                k.tree(inn.at(20,0,-8),26,'palm')
            for y in (66,194):
                for x in (32,59):
                    k.tree(p.at(x,base-p.y+3.7,y),29,'palm')
            k.occupied.append((p.at(-61,0,130),49,249))
            k.occupied.append((p.at(141,0,130),54,166))
            for j,c in enumerate((TURQ,GOLD,CORAL)):
                k.cabin(q.at(0,11,30*(j-1),-side*90),24,28,13,c,True)
            for i,r in enumerate([line[1],line[2]]):
                for x in SIDES:
                    f(r.at(r.length/2,x*(r.width/2-1),.54),'Beiral',1,1.06,r.length,WHITE,stud=True)
                k.flag(r.at(9,-side*9),8,WHITE)
        if name=='Atrium':
            sands(k,q.at(y=3.3),211,261,3.3)
            hotel(k,q,40,66,6,TURQ)
            for t in range(4):
                inn=p.at(33,base-p.y+3.3,31+42*t,-90)
                k.tree(inn,27,'palm')
                if t%2:parasol(k,inn.at(12),GOLD)
        if name=='Grotto':
            for t in range(6):
                out=p.at(-16,base-p.y,10+46*t,8*(t%3))
                k.stone(out,41,17+(t%2)*4,57,'BA775C',SAND)
                k.stone(out.at(-5,17+(t%2)*4),26,6+(t%3)*4,39,'F2AF75',LEAF)
            # Warm stone tunnel opens up onto the sea right before the merge.
            r=lanes[3]
            for lane in (lanes[2],r,lanes[4]):
                t=lane.at(lane.length/2)
                for sign in SIDES:
                    x=sign*(lane.width/2+4.6)
                    top=t.at(x,19)
                    k.post(top,base,10,lane.length+5,'C27B50','Parede da gruta',solid=True,area=MAIN)
                    f(top.at(0,-4),'Estrato',11,3,lane.length+5,'FFA669')
                f(t.at(0,23),'Teto da gruta',lane.width+27,9,lane.length+9,'AB6B50',stud=True)
                f(t.at(0,28),'Mato',lane.width+26,2,lane.length+8,LEAF,stud=True)
                k.tree(t.at(0,29),27,'palm')
            for i in (0,1,2):
                k.stone(q.at(0,i*13,0,7*i),40-6*i,14,83-i*14,'D1895D',LIME if i==2 else SAND)
        k.occupied.append((q,50,93))
    # Village kiosks and the crescent of beachfront hotels.
    for i,r in enumerate(a):
        k.section=r.sector
        if r.area!=MAIN:continue
        for sign in SIDES:
            if r.sector in (1,3,4):
                w=26 if r.sector==3 else 53
                d=36 if r.sector==3 else 44
                q=r.at(r.length*.5,sign*(r.width/2+(.5*w)+9),0,-90*sign)
                if not k.clear(q,w+6,d+10,1):continue
                if r.sector==3:
                    sands(k,q.at(y=-2),w+6,d+6,q.y-base-2)
                    k.cabin(q.at(y=-2),w,d-9,14,(CORAL,TURQ,GOLD)[i%3],True)
                elif sign==-1 or r.sector==4:
                    hotel(k,q.at(y=base-q.y),w,d,3+i%5,(CORAL,GOLD,TURQ)[i%3])
                else:
                    sands(k,q.at(y=-8),w+8,d,q.y-8-base)
                    parasol(k,q.at(-11,-8),GOLD)
                    k.tree(q.at(10,-8),33,'palm')
            if r.sector==5 and sign==1:
                q=r.at(r.length/2,58)
                if k.clear(q,61,55,3):
                    k.stone(q.at(y=base-q.y),58,q.y-base+14,52,'C7815B',LIME)
                    k.tree(q.at(y=15),28,'palm')
    for i in (1,5,26,38,44,45,55,56):
        r=a[i]
        k.section=r.sector
        for j in range(-2,3):
            q=r.at(71*j,-154,base-r.start.y,90)
            if k.clear(q,63,56,5):
                hotel(k,q,57,44,4+((i+j)%5),[TURQ,CORAL,GOLD][j%3])
    k.section=6
    # Open timber arcades at the start of Sunset Pier.
    for i in (81,82):
        r=a[i]
        for x in SIDES:
            for j in (14,59):
                q=r.at(j,x*(r.width/2-3))
                f(q.at(y=7),'Poste',1.05,14,1.05,WOOD)
                f(q.at(y=14),'Lanterna',2.3,3,2.3,'FFDD7C',mat=288)
                f(q.at(y=16),'Chapéu',2.8,1,2.8,CORAL)
