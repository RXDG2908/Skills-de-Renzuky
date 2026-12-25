"""Effect presets. The preview (build_vfx.py) and the Roblox script (VoxelVFX.client.luau) read the same numbers.

colors   hot, main, deep (0..255)
rise     studs/s^2 pull on body particles: > 0 floats up, < 0 falls
speed    studs/s at which particles leave the body
life     seconds each particle lives
rate     particles per second over the whole body (split between its bones)
size     particle size in cubes of the model (1 = one cube of the creature)
drag     air resistance
shards   studded cubes orbiting the creature
spin     turns per second of the orbit;  bob = how far they move up and down, as a part of the height
ring     cubes rising from the ground circle
breath   speed, spread (degrees), drop (pull while flying)
flicker  how nervous the light is, 0..1
motif    shape of the soft particles: shard flame bolt drop leaf wisp star (star is a Roblox picture, the rest are ours)
shake    camera shake for nearby players, 0 = none
"""
PRESETS = {
    'fire': dict(motif='flame', shake=1, colors=[(255, 226, 120), (255, 120, 24), (190, 34, 16)], rise=9, speed=3, life=1.1, rate=180, size=1.3, drag=1,
                 shards=8, spin=0.16, bob=0.10, ring=14, breath=dict(speed=48, spread=11, drop=6), flicker=0.5),
    'ice': dict(motif='shard', shake=1, colors=[(236, 254, 255), (120, 226, 255), (58, 130, 232)], rise=-3, speed=2.5, life=1.9, rate=140, size=1.1, drag=1.5,
                shards=12, spin=0.07, bob=0.06, ring=18, breath=dict(speed=44, spread=13, drop=-5), flicker=0.1),
    'void': dict(motif='wisp', shake=1, colors=[(238, 176, 255), (150, 60, 255), (58, 20, 120)], rise=2, speed=2, life=2.2, rate=150, size=1.3, drag=2,
                 shards=14, spin=0.10, bob=0.16, ring=16, breath=dict(speed=40, spread=8, drop=0), flicker=0.2),
    'lightning': dict(motif='bolt', shake=1, colors=[(255, 255, 236), (255, 226, 70), (84, 150, 255)], rise=0, speed=10, life=0.35, rate=220, size=0.8, drag=3,
                      shards=8, spin=0.45, bob=0.12, ring=10, breath=dict(speed=95, spread=4, drop=0), flicker=1.0),
    'poison': dict(motif='drop', shake=1, colors=[(214, 255, 120), (110, 214, 44), (36, 104, 44)], rise=3, speed=2, life=1.8, rate=140, size=1.5, drag=2,
                   shards=7, spin=0.08, bob=0.12, ring=18, breath=dict(speed=34, spread=18, drop=-8), flicker=0.15),
    'holy': dict(motif='star', shake=1, colors=[(255, 255, 240), (255, 218, 110), (240, 160, 50)], rise=5, speed=2, life=1.8, rate=120, size=0.9, drag=1.5,
                 shards=12, spin=0.09, bob=0.04, ring=20, breath=dict(speed=52, spread=6, drop=0), flicker=0.05),
    'water': dict(motif='drop', shake=1, colors=[(224, 250, 255), (64, 170, 255), (24, 84, 200)], rise=-16, speed=6, life=1.0, rate=160, size=1.0, drag=0.5,
                  shards=10, spin=0.14, bob=0.10, ring=18, breath=dict(speed=50, spread=9, drop=-22), flicker=0.05),
    'nature': dict(motif='leaf', shake=1, colors=[(236, 255, 170), (104, 204, 72), (240, 150, 196)], rise=-2, speed=3, life=2.4, rate=90, size=1.0, drag=2,
                   shards=10, spin=0.06, bob=0.14, ring=12, breath=dict(speed=34, spread=16, drop=-4), flicker=0.05),
    'blood': dict(motif='drop', shake=1, colors=[(255, 120, 110), (214, 22, 40), (90, 6, 24)], rise=-9, speed=3, life=1.3, rate=140, size=1.1, drag=1,
                  shards=10, spin=0.12, bob=0.08, ring=14, breath=dict(speed=42, spread=10, drop=-14), flicker=0.3),
}
ALIASES = {'fuego': 'fire', 'lava': 'fire', 'hielo': 'ice', 'vacio': 'void', 'vacío': 'void', 'oscuridad': 'void', 'rayo': 'lightning',
           'electrico': 'lightning', 'eléctrico': 'lightning', 'veneno': 'poison', 'sagrado': 'holy', 'luz': 'holy', 'agua': 'water',
           'naturaleza': 'nature', 'sangre': 'blood'}

STYLES = {'cubes': 'cubes', 'cubos': 'cubes', 'soft': 'soft', 'suave': 'soft', 'mix': 'mix', 'mezcla': 'mix', 'ambos': 'mix'}
