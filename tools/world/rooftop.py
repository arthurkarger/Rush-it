from .layout import Plan

def plan():
    m=Plan('Rooftop','roof',112)
    g,t,j=m.go,m.turn,m.jump
    m.sector('Central Rooftop')
    g(130,70,0,'plaza',(88,'vault',-12,34,2))
    g(57,50,0,'roof',(24,'vault',11,24,2.3))
    j(10,48)
    g(64,48)
    t(32,88,46)
    g(54,46,6,'ramp')
    g(42,46)
    j(11,44,0,'light',-1)
    g(68,50,0,'roof',(36,'unit',-12,14,4.3))
    m.sector('Commercial District')
    t(-32,84,50)
    g(85,54,0,'roof',(37,'slide',-7,34,3.1))
    # The red advertising deck cuts across two shop terraces.
    m.split('Billboard',1,224,96,36,'shop',0,
        [(80,0,25,'shop'),(-33,0,25,'return'),(111,0,26,'shop')])
    g(54,56,0,'shop',(32,'vault',11,22,2.6))
    t(-38,90,48,'shop')
    g(46,44,0,'shop')
    j(12,42)
    g(61,46)
    m.sector('Construction Site')
    g(68,42,12,'steel')
    g(46,52,0,'steel')
    m.split('Crane',-1,266,104,32,'steel',13,
        [(44,10,19,'steel'),(44,0,15,'beam'),(-16,0,15,'net'),
         (61,0,12,'beam'),(-14,0,13,'net'),(42,0,18,'steel'),(45,-10,20,'steel')])
    g(55,54,0,'steel',(27,'vault',-10,26,2.8))
    t(56,102,44,'steel')
    m.sector('Skyline Alley')
    g(50,44,-8,'ramp')
    g(76,54,0,'roof',(29,'slide',11,26,3.05))
    m.split('Blue Line',1,249,108,32,'skybridge',0,
        [(59,0,20,'roof'),(-43,0,20,'wall'),(57,0,20,'roof'),
         (-37,0,20,'double'),(53,0,20,'roof')])
    g(75,54,0,'roof',(44,'unit',-14,13,4.5))
    t(37,87,46)
    m.sector('Residential Heights')
    g(65,44,0,'garden',(31,'vault',6,27,2.25))
    j(12,42,-8,'light')
    g(96,46,0,'garden',(62,'vault',-8,24,2.6))
    t(-62,126,46,'garden')
    g(56,44,-10,'ramp')
    g(53,44)
    j(13,44,-4,'light',-1)
    g(88,50,0,'garden',(51,'slide',-10,23,3))
    m.sector('Final Skyline')
    t(-25,72,48)
    g(57,48,9,'ramp')
    g(60,52,0,'roof',(20,'vault',0,19,2.8))
    j(12,50)
    g(76,50,0,'roof',(33,'unit',13,13,4.7))
    j(13,50,0,'light',-1)
    g(82,50,0,'shop',(32,'vault',-12,22,2.4))
    j(11,50,-3)
    g(120,64,0,'plaza')
    m.finish()
    return m

from math import pi,hypot
from .kit import WHITE,INK,GOLD,RED,BLUE,CYAN,WOOD,LIGHT,STONE,LEAF,LIME,TURQ,VIOLET,SIDES,MAIN,REC
from .layout import Point,Deck

def tank(k,p,r=5,height=12):
    f=k.part
    for sign in SIDES:
        for t in SIDES:
            f(p.at(sign*r*.63,3,t*r*.63),'Pé do reservatório',.87,6,.87,INK)
        k.beam(p.at(sign*r*.63,5.6,-r*.63),p.at(sign*r*.63,.2,r*.63),.6,.6,STONE)
    f(p.at(y=5.6),'Base',2*r+.5,1,2*r+.5,INK)
    f(p.at(y=6+height*.5),'Caixa de água',height,2*r,2*r,BLUE,shape=2,roll=pi/2)
    for h in (6.3,6+height*.63,6+height):
        f(p.at(y=h),'Aro',.72,2*r+.62,2*r+.62,WHITE,shape=2,roll=pi/2)
    f(p.at(y=6.9+height),'Tampa',1,r,r,RED,shape=2,roll=pi/2)

def tower(k,p,w,d,h,tone,design=0,near=True):
    f=k.part
    top=p.at(y=h)
    f(p.at(y=h/2),'Edifício',w,h,d,tone,stud=True)
    f(top,'Platibanda',w+2,2,d+2,WHITE,stud=True)
    if near:
        for i in range(1,1+int((h-4)/12)):
            q=top.at(y=-12*i+4)
            f(q,'Janelas',w+.32,5,d+.32,'295887' if design%2 else '2853A7')
            if design%3==1:
                f(q.at(y=-3),'Sacada',w+3,1.35,d+3,WHITE,stud=True)
        for j in (-.45,.42):
            f(p.at(w*j,h*.5),'Pilar da fachada',2.5,h,d+.9,WHITE if design%2 else tone)
            f(p.at(0,h*.5,d*j),'Pilar lateral',w+.89,h,2.5,tone)
        if design%3==0:
            tank(k,top.at(-w*.19,1),min(6,w*.2),10)
        elif design%3==1:
            f(top.at(y=4),'Elevador',w*.48,6,d*.43,LIGHT,stud=True)
            f(top.at(y=7.8),'Rufo',w*.51,1.6,d*.47,tone)
        else:
            for sign in SIDES:
                f(top.at(sign*5,4),'Central',7,6,10,STONE,stud=True)
                for y in range(3):
                    f(top.at(sign*5,2.6+y*1.45,-5),'Grelha',6,.62,.35,INK)
    else:
        f(top.at(y=-h*.33),'Torre',w+.3,h*.51,d+.3,'4281B7')
        for x in SIDES:f(top.at(x*w*.35,-h*.5),'Coluna',3,h,d+.6,tone)

def crane(k,p,height,a):
    f=k.part
    q=p.at(0,height,0,a)
    for side in SIDES:
        for z in SIDES:k.post(q.at(side*4,1,z*4),k.base,1.65,1.65,GOLD,'Grua')
        for i in range(int(height/12)):
            v=4*(-1)**i
            k.beam(q.at(side*4,-i*12,v),q.at(side*4,-i*12-12,-v),1,1,GOLD)
            k.beam(q.at(v,-i*12,side*4),q.at(-v,-i*12-12,side*4),1,1,GOLD)
    f(q.at(0,2,29),'Lança',7,4,122,GOLD,stud=True)
    f(q.at(0,4.2,29),'Trilho',6,.6,120,INK)
    f(q.at(0,12),'Mastro',5,23,5,GOLD)
    for i in (-29,40,88):k.beam(q.at(0,23),q.at(0,4.5,i),.6,.6,INK,'Cabo')
    f(q.at(0,1,-26),'Contrapeso',10,9,13,STONE)
    f(q.at(-5,-3,5),'Cabine',7,8,9,BLUE)
    f(q.at(-5,-2,5),'Vidro',7.2,4,9.2,CYAN)
    for side in SIDES:k.beam(q.at(0,0,65),q.at(0,-19,65+side*8),.5,.5,INK)
    f(q.at(0,-20,65),'Carga',4,3,26,RED,stud=True)

def clock(k,p):
    f=k.part
    tower(k,p,39,37,134,RED,2,False)
    q=p.at(y=143)
    f(q,'Relógio',35,31,34,RED,stud=True)
    f(q.at(y=16),'Cornija',38,2,37,WHITE)
    f(q.at(y=19),'Coroa',30,5,30,BLUE,stud=True)
    f(q.at(y=24),'Cúpula',17,6,17,INK)
    k.flag(q.at(y=27),18,RED)
    for turn in (0,90,180,-90):
        b=q.at(a=turn)
        f(b.at(s=-17.54,a=90),'Mostrador',1.52,25,25,INK,shape=2)
        f(b.at(s=-18.41,a=90),'Fundo',.32,22,22,WHITE,shape=2)
        f(b.at(0,3.9,-18.7),'Minuto',1.6,9,.4,INK)
        f(b.at(2,-1.4,-18.75),'Hora',6,2,.4,RED,roll=-.5)

def art(k):
    f=k.part
    m=k.m
    a=m.decks
    base=k.base
    split={s[0]:s for s in m.splits}
    k.section=1
    # The street grid is scenery. There is no street collision plane to skip the roofs.
    for z in (700,2280):
        f(Point(0,base-1,z),'Asfalto',1550,2,1580,'465270',shadow=False)
    for i in range(-5,6):
        for z in (710,2280):f(Point(112*i,base+.07,z),'Eixo',1,.12,1570,GOLD)
    for j in range(27):
        f(Point(0,base+.09,j*114),'Cruzamento',1500,.1,1.1,WHITE)
        for i in range(3):
            q=Point(112*((j+i)%5-2)+7,base,j*114+18+i*27)
            f(q.at(y=1.8),'Táxi',6,3.4,12,GOLD if (j+i)%3==0 else RED)
            f(q.at(y=4),'Cabine',5.6,2.6,6.4,INK)
    # Side returns. Broad terraces connect by a continuous incline.
    for index,sign in [(1,1),(8,-1),(11,-1),(26,-1),(47,1),(63,-1),(70,1),(77,-1)]:
        r=a[index]
        q=r.start.at(sign*(r.width/2+7),-7,5)
        for off,ln,dy in [(0,20,0),(20,25,7),(45,10,0)]:
            k.deck(Deck(q.at(0,7 if off==45 else 0,off),ln,14,dy,'escape',REC,r.sector))
        k.marker(q.at(s=8),'Markers/Recovery','Varanda %02d'%index)
        k.flag(q.at(sign*5,0,20),8,'68F797',sign)
    # Closely placed skyline silhouettes frame the first two gaps.
    features=[(1,-1,63),(2,1,25),(3,-1,28),(7,-1,20),(21,-1,21),(26,1,27),(47,-1,34),(58,1,37),
              (62,1,31),(63,1,55),(69,-1,26),(70,-1,49),(74,1,29),(76,-1,42)]
    for i,sign,d in features:
        r=a[i]
        p=r.at(d,sign*(r.width*.5+8))
        k.section=r.sector
        if not k.clear(p,16,23,0):continue
        k.post(p.at(y=-.4),base,16,23,BLUE if i%2 else LIGHT,'Anexo')
        f(p.at(y=-.5),'Terraço',16,1,23,WHITE,True,area=MAIN,stud=True)
        k.envelope(p.at(s=-11.5),23,16,17)
        if i in (1,7,21,58,69,74):tank(k,p)
        elif i in (62,63,70):k.tree(p,23)
        else:
            f(p.at(y=4.5),'Casa de máquinas',13,9,18,BLUE,True,area=MAIN,stud=True)
            f(p.at(y=9),'Teto',14,1.3,19,WHITE)
            f(p.at(-sign*6.5,4,0),'Porta',.4,8,5,INK)
            for y in (2,4,6):f(p.at(0,y,-9),'Veneziana',10,.8,.41,INK)
    for i in (1,3,11,62,63,70,77):
        r=a[i]
        k.section=r.sector
        for sign in SIDES:
            k.planter(r.at(17 if i!=77 else 55,sign*(r.width/2-3)),11)
    k.section=2
    _,side,p,length,off,_,lanes,line,_=split['Billboard']
    # Elevated sign above a recessed shop, with a cutout sunburst.
    q=p.at(49,-16,length*.51)
    k.post(q,base,48,87,VIOLET,'Galeria')
    f(q,'Cobertura',50,2,89,WHITE,stud=True)
    for x in SIDES:f(q.at(14*x,18),'Montante',1.5,36,2,INK)
    f(q.at(y=36),'Painel',43,21,2.8,INK)
    f(q.at(0,36,-1.5),'Esmalte',40,18,.6,RED)
    f(q.at(-10,36,-2,90),'Sol',.5,14,14,GOLD,shape=2)
    for n in range(3):f(q.at(3+5*n,36,-2),'Raio',2.8,12,.6,WHITE,roll=-.43)
    k.occupied.append((q,53,90))
    k.section=3
    _,s,p,d,off,_,lanes,line,_=split['Crane']
    q=p.at(-52,base-p.y,d*.48)
    crane(k,q,150,87)
    k.occupied.append((q,22,22))
    k.section=4
    _,s,p,d,off,_,lanes,line,_=split['Blue Line']
    for x in (-35,47):
        q=p.at(x,base-p.y,d*.51)
        tower(k,q,34,125,119 if x<0 else 106,BLUE,2)
        k.occupied.append((q,38,130))
    k.section=5
    # Laundry terraces and terrace gardens in the residential blocks.
    for i in (62,63,70):
        r=a[i]
        p=r.at(r.length*.68)
        for side in SIDES:
            f(p.at(side*(r.width*.5-1),7),'Varal',.6,14,.6,INK)
        f(p.at(y=13.6),'Corda',r.width-2,.18,.18,INK)
        for j,c in enumerate([BLUE,WHITE,RED,GOLD,WHITE]):
            f(p.at((j-2)*5,11.8),'Roupa',3.6,3.8,.24,c,roll=.05*(j-2))
    k.section=6
    q=m.goal.at(4,base-m.goal.y,136)
    clock(k,q)
    k.occupied.append((q,50,50))
    tones=[BLUE,'F46C58','8AACDE',GOLD,'6383BA','DFE6EC','3BBDBD']
    # Shop fronts, apartments and skyline are on the same city grid.
    for j in range(-1,28):
        k.section=max(n for n,(_,p,_) in enumerate(m.sectors,1) if n==1 or p.s<=j*114+57)
        for i in range(-6,6):
            pos=Point(112*i+56,base,114*j+57)
            dist=min(hypot(pos.x-r.at(r.length/2).x,pos.s-r.at(r.length/2).s) for r in m.decks)
            if dist>432:continue
            n=(3*i+5*j)%11
            w=66+5*(n%4)
            d=79-5*(n%3)
            if not k.clear(pos,w+2,d+2,4):continue
            height=(61+(n*23)%79) if dist<230 else (98+(n*31)%106)
            tower(k,pos,w,d,height,tones[(i*3+j)%7],n,dist<202)
