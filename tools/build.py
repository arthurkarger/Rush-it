"""Bake the two islands directly into the place. Run python -m tools.build."""
from .place import Place
from .islands import wildwood, frostpeak
from .islands.land import Island

def build():
    place=Place()
    islands=[]
    for snow,plan in [(False,wildwood),(True,frostpeak)]:
        island=Island(place,snow)
        island.ocean()
        plan.build(island)
        islands.append(island)
        print(island.name,island.count,'parts,',island.solid,'solid')
    return place,islands

if __name__=='__main__':
    p,_=build()
    p.save('RushIt_0.2.1.rbxl')
