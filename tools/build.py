"""Run from repository root with python -m tools.build (Python 3.10+ and zstandard)."""
from .place import Place
from .world.kit import Kit
from .world import rooftop,tropical

def bake(course,place):
    plan=course.plan()
    k=Kit(place,plan)
    for r in plan.decks:k.deck(r)
    for gap in plan.rifts:k.recovery(*gap)
    for event in plan.hazards:k.hazard(*event)
    if hasattr(k,'markers'):k.markers()
    if hasattr(course,'art'):course.art(k)
    print(plan.name,k.parts,'parts',k.solid,'solid')
    return k

if __name__=='__main__':
    place=Place()
    for course in (rooftop,tropical):
        bake(course,place)
    place.save('RushIt_0.2.0.rbxl')
