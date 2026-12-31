"""Grundrisse der Heckenlabyrinthe hinter den Schlössern: gemeinsam für Modell (blender/plaene_s.py) und Hindernisse (burgen.py).
   Mitte = Ursprung, Eingang vorn (+z). waende(k) -> [(x0, z0, x1, z1)] Mittellinien; sack(k) -> Enden der Sackgassen"""
import random
NX, NZ, Z = 11, 9, 4.2; DICK = 1.0; HOCH = 2.5; MITTE = (range(4, 7), range(3, 6))
def plan(k):
    r = random.Random('irr' + k); zu = {(x, z, d) for x in range(NX) for z in range(NZ) for d in 'xz'}      # x: Wand rechts, z: Wand vorn (+z) der Zelle
    def auf(a, b): (x, z), (u, w) = sorted((a, b)); zu.discard((x, z, 'x' if u > x else 'z'))
    mi = {(x, z) for x in MITTE[0] for z in MITTE[1]}; [auf((x, z), n) for x, z in mi for n in ((x + 1, z), (x, z + 1)) if n in mi]; da = {(5, NZ - 1)}; st = [(5, NZ - 1)]; ende = []; frisch = True
    while st:
        x, z = st[-1]; n = [q for q in ((x + 1, z), (x - 1, z), (x, z + 1), (x, z - 1)) if 0 <= q[0] < NX and 0 <= q[1] < NZ and q not in da and q not in mi]
        if not n:
            if frisch: ende.append(st[-1])
            frisch = False; st.pop(); continue
        q = r.choice(n); auf((x, z), q); da.add(q); st.append(q); frisch = True
    auf((5, 3), (5, 2)); auf((4, 5), (3, 5)) if k in 'bs' else auf((6, 4), (7, 4))       # zwei Zugänge zur Mitte, keiner vorn
    for _ in range(9): x, z = r.randrange(NX - 1), r.randrange(NZ - 1); d = r.choice('xz'); q = (x + 1, z) if d == 'x' else (x, z + 1); (x, z) not in mi and q not in mi and auf((x, z), q)
    zu.discard((5, NZ - 1, 'z')); return zu, ende
ort = lambda x, z: ((x - NX / 2) * Z, (z - NZ / 2) * Z)
def waende(k):
    zu, _ = plan(k); o = []
    for x in range(-1, NX):          # Wände längs z
        a = None
        for z in range(NZ + 1):
            w = z < NZ and (x < 0 or (x, z, 'x') in zu)
            if w and a is None: a = z
            if not w and a is not None: o.append((*ort(x + 1, a), *ort(x + 1, z))); a = None
    for z in range(-1, NZ):
        a = None
        for x in range(NX + 1):
            w = x < NX and (z < 0 or (x, z, 'z') in zu)
            if w and a is None: a = x
            if not w and a is not None: o.append((*ort(a, z + 1), *ort(x, z + 1))); a = None
    return o
def sack(k): return [ort(x + .5, z + .5) for x, z in plan(k)[1]]
if __name__ == '__main__':
    for k in 'ebdsf': print(k, len(waende(k)), 'Wände,', len(sack(k)), 'Sackgassen')
