from .land import BARK, DARK, OAK, WOOD, FROST, SNOW, GRASS, SMOOTH, GLOW, spin

def tree(i,x,y,z,h,kind='broad',angle=None):
    r=i.r
    k=i.local('Bosque/'+('Coníferas' if kind=='fir' else 'Copa'),x,y,z,
              r.randrange(180) if angle is None else angle)
    big=kind=='oak'
    radius=h*(.079 if big else .044)
    trunk=DARK if kind=='fir' else ('beafa0' if kind=='birch' else BARK)
    height=h*(.86 if kind=='fir' else .72)
    k.part('Tronco',(0,height*.5-.4,0),(2*radius,height+.9,2*radius),trunk,WOOD,True)
    if kind=='fir':
        green=r.choice(['28544a','325f54','376955','3d7061','224b45'])
        # The skirts turn independently. Snow sits on top of the dark eaves.
        levels=4 if h>=37 else 3
        for j in range(levels):
            t=j/levels
            w=h*(.43-.29*t)
            a=17*j+r.randrange(16)
            center=h*(.36+.62*t)
            k.part('Ramos',(0,center,0),(w,h*.175,w*.94),green,GRASS,False,a,shadow=True)
            if i.snow:
                k.part('Capa',(-.02*w,center+h*.101,0),(w*.96,h*.055,w*.9),
                       r.choice([FROST,'c1d9e3','d5e9ed']),SNOW,False,a)
        k.part('Ponteiro',(0,h*.94,0),(h*.083,h*.14,h*.09),FROST if i.snow else green,
               SNOW if i.snow else GRASS,False,22)
        return
    palette={'maple':('9d4f30','cf6c39','e59952'),'birch':('658d41','99b654','b7cd69'),
             'oak':('3d7047','528c44','719d4b')}.get(kind,r.choice([
                ('417b4a','5b994d','82b558'),('396851','4c8853','71a756'),('557d38','78a545','a0bf5e')]))
    if big:
        for j in range(5):
            dx,dz=spin(12+j,0,j*72)
            k.beam('Raiz',(0,4.1,0),(dx,-.4,dz),3.45,2.7,BARK,WOOD,True)
        for j,(length,level) in enumerate([(16,8),(19,13),(16,18),(14,23)]):
            dx,dz=spin(length,0,j*102)
            k.beam('Galho',(0,level-1.5,0),(dx,level,dz),4.4,2.55,BARK,WOOD,True)
            k.beam('Forquilha',(dx*.48,level-1, dz*.48),(dx,level+9,dz),1.5,1.65,BARK)
            k.part('Folhagem',(dx,level+11,dz),(10,6,9),palette[j%3],GRASS,False,j*23)
    else:
        k.beam('Forquilha',(0,h*.38,0),(h*.15,h*.65,0),radius*1.24,radius*1.28,trunk)
    w=h*(.42 if kind=='birch' else .63)
    for j,(u,v,b,s) in enumerate([(0,.71,0,1),(.34,.74,.13,.7),(-.19,.86,-.08,.75)]):
        k.part('Copa',(u*w,h*v,b*w),(s*w,h*(.34 if j==0 else .285),s*w*.92),
               palette[j],GRASS,False,r.randint(0,33),r.randint(-7,7),shadow=True)

def stand(i,trees):
    for x,y,z,h,*args in trees:
        tree(i,x,y,z,h,*(args or (['fir'] if i.snow else [])))

def meadow(i,points):
    """Hand-set groups of ground cover, never part of a wall or ray target."""
    r=i.r
    for x,y,z in points:
        k=i.local('Bosque/Sub-bosque',x,y,z,r.randint(0,359))
        for n in range(3):
            size=r.uniform(1.9,4.6)
            k.part('Arbusto',(n*2.5,size*.25,n%2),(size,size*.72,size*.89),
                   r.choice(['376457','4d7772',FROST] if i.snow else ['548444','669549','88b749']),
                   GRASS,False,r.randrange(55),r.randint(-13,13),shadow=False)
        if not i.snow:
            tone=r.choice(['ffc363','ffdc8b','fff1ce','f3957a'])
            for j in range(4):
                u,v=j*1.6-1,r.uniform(2,4)
                k.part('Caule',(u,.63,v),(.14,1.35,.14),'517849')
                k.part('Flor',(u,1.46,v),(.81,.53,.79),tone,SMOOTH,False,j*17)

def log(i,start,end,width=4):
    i.beam('Bosque/Quedas','Cedro',start,end,width,width,BARK,WOOD,True,2)
    for p,q in ((start,end),(end,start)):
        inset=tuple(a+(a-b)*.007 for a,b in zip(p,q))
        i.beam('Bosque/Quedas','Cerne',p,inset,width*.83,width*.83,OAK,WOOD,False,2)

def cavern(i,lights,edges,ceiling):
    for x,y,z in lights:
        i.put('Cavernas/Luzes','Quartzo' if i.snow else 'Âmbar',(x,y,z),(1.74,3.8,1.61),
              '99ebff' if i.snow else 'ffd581',GLOW,False,25,11)
    for x,z in edges:
        if i.snow:
            for j in range(3):
                d=i.r.uniform(3.6,8.2)
                # Broad, flat end is flush to the ceiling, tapered edge points down.
                i.put('Cavernas/Gelo','Pingente',(x+2.1*j,ceiling-d/2+.11,z+j%2),
                      (2.3,d,2.2),'9edbea',SMOOTH,False,35*j,180,shape=3)
        else:
            for j in range(2):
                i.beam('Cavernas/Raízes','Raiz',(x+j*3,ceiling+.2,z),(x+j*4-1,ceiling-4-j,z+2),.73,.85,BARK)
