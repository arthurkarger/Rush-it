"""Timber frames, jetties and footbridges shared by both settlements."""
from math import hypot, atan2, degrees
from .land import DARK, BARK, OAK, ROPE, HONEY, SMOOTH, WOOD, BOARDS, SLATE, GLOW, FROST, SNOW

def house(i,label,x,y,z,a,w,d,h,style):
    k=i.local('Vila/'+label,x,y,z,a)
    wall=['996044','bd8857','98654b','b77b4d','91614b','bb9666'][style%6]
    roof=(['734334','45495b','37525e'] if i.snow else
          ['864634','486454','46555a','a55239','647869'])[style%(3 if i.snow else 5)]
    beam='694131'
    r=w/2
    f=d/2
    front=f+.12
    rise=w*(.385 if i.snow else .255)+style%2
    k.part('Alicerce',(0,-.5,0),(w+.45,3.4,d+.5),'665956',SLATE,True)
    k.part('Madeiramento',(0,(h+1)/2,0),(w,h-1,d),wall,BOARDS,True)
    for sign in (-1,1):
        # Two triangular gables close the attic. Eaves are the playable surfaces.
        k.part('Oitão',(sign*r/2,h+rise/2,0),(d,rise,r),wall,BOARDS,True,sign*90,shape=3)
        for side in (-1,1):
            k.part('Esteio',(sign*(r-.32),h/2,side*f),(.88,h+.4,.78),beam,WOOD)
        edge=(sign*(r+1.65),h-1.65*rise/r+.1,0)
        k.beam('Telha',edge,(0,h+rise+.1,0),d+3.6,1.18,roof,BOARDS,True)
        if i.snow:
            k.beam('Manto',(edge[0],edge[1]+.82,0),(0,h+rise+.92,0),d+3.82,.84,FROST,SNOW,True)
        for side in (-1,1):
            k.beam('Testeira',(edge[0],edge[1],side*(f+1.85)),(0,h+rise,side*(f+1.85)),.38,1.15,beam)
        k.part('Frechal',(0,h-.38,sign*front),(w+.7,.86,.53),beam,WOOD)
        k.part('Meia cruz',(sign*(r-.9),h-2,front+.16),(1,3,.36),beam,WOOD,False,0,-sign*32)
        for j in ([-d*.21,d*.21] if d>17 else [0]):
            k.part('Caixilho',(sign*(r+.08),h*.54,j),(.22,4.55,4.4),DARK,WOOD)
            k.part('Luz lateral',(sign*(r+.22),h*.54,j),(.12,3.61,3.46),HONEY if i.snow else 'acd7cf',SMOOTH)
            k.part('Travessa',(sign*(r+.32),h*.54,j),(.22,.28,3.7),beam)
        k.part('Janela dos fundos',(sign*r*.52,h*.56,-front),(3.8,3.6,.28),HONEY if i.snow else 'b4d5cd')
        k.part('Peitoril',(sign*r*.52,h*.56-1.9,-front),(4.6,.48,.82),beam,WOOD)
    k.part('Cumeeira',(0,h+rise+(.66 if i.snow else .14),0),(1.1,1.18,d+4),FROST if i.snow else DARK,WOOD,True)
    k.part('Óculo',(0,h+rise*.38,front),( .25,2.35,2.35),DARK,WOOD,False,90,shape=2)
    k.part('Vidro',(0,h+rise*.38,front+.17),(.13,1.66,1.66),HONEY,GLOW,False,90,shape=2)
    door=-r*.24 if style%2 else r*.23
    k.part('Batente',(door,4.85,front),(5.15,7.5,.46),DARK,WOOD)
    k.part('Porta',(door,4.56,front+.23),(4.13,6.8,.31),roof,BOARDS)
    k.part('Fecho',(door+1.36,4.5,front+.52),(.37,.37,.48),HONEY)
    win=(1 if door<0 else -1)*r*.53
    k.part('Moldura',(win,5.85,front),(4.5,4.65,.47),beam,WOOD)
    k.part('Vidraça',(win,5.85,front+.22),(3.75,3.95,.22),HONEY,GLOW)
    for sx,sy in ((.28,4),(3.9,.28)):
        k.part('Grade',(win,5.85,front+.41),(sx,sy,.2),beam)
    k.part('Jardineira',(win,3.5,front+.57),(5.1,.75,1.2),OAK,BOARDS)
    k.part('Floreira',(win,4,front+.55),(4.44,.52,1),FROST if i.snow else '63923f')
    k.part('Alpendre',(0,.54,f+2.78),(w+1.2,1.28,5.9),OAK,BOARDS,True)
    for j in range(3):
        k.part('Degrau',(door,.18*(3-j),f+6.3+j*1.13),(6.5,.36*(3-j),1.18),OAK,WOOD,True)
    if style%3!=1:
        for sign in (-1,1):
            k.part('Pilar',(sign*(r-1),5,f+5.13),(.69,8,.7),beam,WOOD,True)
        k.beam('Marquise',(0,9.96,f),(0,8.42,f+6.5),w+1,.72,roof,BOARDS,True)
        if i.snow:
            k.beam('Beiral de neve',(0,10.43,f),(0,8.89,f+6.5),w+1.07,.35,FROST,SNOW,True)
    else:
        k.beam('Toldo',(door,9,f),(door,8.4,f+2.48),6.7,.55,roof,BOARDS,True)
    if style%4!=1:
        k.part('Chaminé',(-w*.24,h+rise*.55,-d*.24),(2.55,rise+3,2.74),'725e56',SLATE,True)
        k.part('Chapéu',(-w*.24,h+rise*1.05+1.44,-d*.24),(3.1,.85,3.25),FROST if i.snow else DARK,SLATE)
    if style%2:
        # A low stack of split wood makes the eave reachable from the yard.
        for j in range(3):
            k.part('Lenha',(r+1.85,1+j*1.8,-2),(d*.6,2.1,3.6),BARK if j!=1 else OAK,WOOD,True,90)
            k.part('Corte',(r+1.85,1+j*1.8,d*.3-1.95),(3.56,1.78,.14),ROPE,WOOD)
    if i.snow or style%2==0:
        k.part('Suporte',(door+3.3,7.7,f+.91),(.3,.31,2.1),DARK)
        k.part('Lanterna',(door+3.3,6.8,f+1.72),(1,1.4,.86),'ffae4c',GLOW)
        k.part('Base',(door+3.3,6.04,f+1.72),(1.12,.17,1),DARK)

def rail(i,x,y,z,a,n,path='Vila/Cercados'):
    k=i.local(path,x,y,z,a)
    for j in range(n+1):
        k.part('Mourão',(j*6,1.9,0),(.68,4.3,.72),BARK,WOOD)
        if i.snow: k.part('Floco',(j*6,4.1,0),(.83,.42,.79),FROST,SNOW)
    for h in (1.24,3.2):
        k.part('Trilho',(n*3,h,0),(n*6+.49,.51,.5),OAK,WOOD)

def cargo(i,x,y,z,a,count=2):
    k=i.local('Vila/Carga',x,y,z,a)
    for j in range(count):
        s=3.6 if j==0 else 3.21
        u,v=(0,0) if j==0 else ((3.67,0) if j==1 else (.45,3.6))
        k.part('Engradado',(u,v+s/2,0),(s,s,s),OAK,BOARDS,True)
        for b in (-1,1):
            k.part('Cinta',(u+b*s*.36,v+s/2,0),(.3,s+.07,s+.1),BARK,WOOD)
        k.part('Travessa',(u,v+s/2,s/2),(s*1.22,.31,.22),BARK,WOOD,False,0,43)

def bridge(i,path,a,b,w,suspended=False):
    x,y,z=a
    u,v,t=b
    k=i.local(path,x,y,z,degrees(atan2(t-z,u-x)))
    length=hypot(u-x,t-z)
    def point(f,lift=0,side=0):
        return (length*f,(v-y)*f+lift-(2.45*4*f*(1-f) if suspended else 0),side)
    n=6 if suspended else 1
    for j in range(n):
        l,r=j/n,(j+1)/n
        k.beam('Tablado',point(l,-.43),point(r,-.43),w,.9,OAK,BOARDS,True)
        for s in (-1,1):
            k.beam('Longarina',point(l,-.9,s*w*.44),point(r,-.9,s*w*.44),.74,1,BARK)
    for j in range(int(length/2)):
        f=(j+.5)/int(length/2)
        k.part('Junta',point(f,.05),( .11,.09,w),BARK,WOOD)
    count=max(3,round(length/6))
    for s in (-1,1):
        side=s*(w/2-.28)
        for j in range(count+1):
            f=j/count
            tower=j in (0,count)
            h=8 if tower and suspended else 3.3
            if tower or not suspended:
                k.beam('Estaca',point(f,-3.5,side),point(f,h+1,side),.88,.88,BARK)
            cable=3+(4.6*(2*f-1)**2 if suspended else 0)
            if suspended:
                k.beam('Tirante',point(f,-.6,side),point(f,cable,side),.24,.24,ROPE)
            if j:
                k.beam('Cabo',last,point(f,cable,side),.32,.32,ROPE)
            last=point(f,cable,side)

def dock(i,x,y,z,a):
    k=i.local('Costa/Ancoradouro',x,y,z,a)
    for u,v,w,d in [(0,22,13,45),(-8,48,29,10)]:
        k.part('Pontão',(u,-.65,v),(w,1.3,d),OAK,BOARDS,True)
    for s in (-1,1):
        for j in (4,16,29,42,52):
            p=s*5.95
            k.part('Amarra',(p,-y/2,j),(y+5,1.25,1.25),DARK,WOOD,True,0,90,shape=2)
            k.part('Volta',(p,1.63,j),(.67,1.4,1.4),ROPE,WOOD,False,0,90,shape=2)
    for u in (-11,-21):
        k.part('Pilar',(u,-y/2,48),(1.55,y+2.5,1.55),BARK,WOOD,True)
    k.part('Casco',(-15,.6-y,30),(7,1.78,19),'974e32',WOOD,True)
    k.part('Fundo',(-15,1.5-y,30),(5.94,.25,18.25),DARK,WOOD)
    for j in (24,30,36):
        k.part('Banco',(-15,1.94-y,j),(6.4,.58,1.62),OAK,BOARDS,True)
    k.part('Mastro',(-15,10-y,35),(.62,19,.62),BARK,WOOD)
    k.part('Vela',(-10.75,12-y,35),(.28,13,8.55),'f2e6bc',SMOOTH,False,90,shape=3)
    k.part('Flâmula',(-12,19-y,35),(5.77,1.87,.18),'be513b')

def bell(i,x,y,z,a):
    """Open belfry over the inn gable, visible from the snow field."""
    k=i.local('Vila/Campanário',x,y,z,a)
    k.part('Tambor',(0,-1.4,0),(6,5.1,6),'925d42',BOARDS,True)
    for s in (-1,1):
        for t in (-1,1):
            k.part('Pé direito',(s*2.53,3.5,t*2.53),(.78,6,.78),DARK,WOOD,True)
        k.beam('Água',(s*4,6.4,0),(0,10,0),8.6,.92,'445165',BOARDS,True)
        k.beam('Neve',(s*4,7,0),(0,10.6,0),8.8,.57,FROST,SNOW,True)
    k.part('Sino',(0,4.2,0),(3.2,2.71,2.71),'e6ab55',SMOOTH,False,0,90,shape=2)
    k.part('Boca',(0,2.65,0),(.71,3.6,3.6),'c58b46',SMOOTH,False,0,90,shape=2)
    k.part('Badalo',(0,2.08,0),(.8,.8,.8),DARK,SMOOTH,False,shape=0)

def stall(i,x,y,z,a):
    k=i.local('Vila/Feira',x,y,z,a)
    for s in (-1,1):
        k.part('Pilar',(s*5.8,4.2,0),(.68,8.4,.71),DARK,WOOD,True)
    for j in range(7):
        k.beam('Lona',(2*j-6,8.9,-3),(2*j-6,7.6,4),2,.4,'c66242' if j%2==0 else 'f6dfb3',SMOOTH,True)
        k.part('Franja',(2*j-6,7.13,4),(2,1.09,.22),'c66242' if j%2==0 else 'f6dfb3')
    k.part('Balcão',(0,1.64,1),(11.4,3.28,3.5),OAK,BOARDS,True)
    for j,col in enumerate(['b64f3c','dda249','91a855']):
        k.part('Caixote',(j*3.45-3.45,3.62,1),(3.24,.76,2.86),BARK,WOOD)
        for n in range(3):
            k.part('Fruta',(j*3.45+n-4.45,4.14,n%2+.61),(1.3,1.25,1.34),col,SMOOTH,False,shape=0)

def lean_to(i,x,y,z,a):
    k=i.local('Vila/Serraria',x,y,z,a)
    k.part('Plinto',(0,.5,0),(12,1,17),BARK,BOARDS,True)
    for s in (-1,1):
        k.part('Coluna',(-5,3.84,s*7),(.74,7.7,.74),DARK,WOOD,True)
        k.part('Coluna',(5,5.21,s*7),(.74,10.5,.74),DARK,WOOD,True)
    k.beam('Cobertura',(-6.8,7.25,0),(6.7,10.8,0),18.7,.94,'754e42',BOARDS,True)
    if i.snow:
        k.beam('Neve',(-6.8,7.89,0),(6.7,11.44,0),18.9,.53,FROST,SNOW,True)
    for x1,h in ((1,2.24),(3.55,2.24),(2.24,4.25)):
        k.part('Madeira',(x1,h,0),(13,2.46,2.46),BARK,WOOD,True,90,shape=2)
        k.part('Cerne',(x1,h,6.56),(.17,2.1,2.1),ROPE,WOOD,False,90,shape=2)
