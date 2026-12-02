# Builds game/delivery/corridor_rooms.gd from readable room maps and validates them.
# Legend: # wall  = girder  - one-way catwalk  H ladder  ^ spikes  o chip  $ secret cache
# ? block  B breakable  S spring  % secret (fake) wall  C checkpoint  E exit  P start
# d drone  L laser emitter (beam goes down)  v steam vent  N npc  . empty
import sys, pathlib
ROWS = 18

def room(name, w):
    g = [['.' for _ in range(w)] for _ in range(ROWS)]
    for x in range(w):
        g[0][x] = '#'; g[16][x] = '#'; g[17][x] = '#'
    for y in range(ROWS):
        g[y][0] = '#'; g[y][w-1] = '#'
    return {"name": name, "g": g, "w": w, "npc": "", "powerups": []}

def put(r, x, y, c): r["g"][y][x] = c
def hline(r, x0, x1, y, c):
    for x in range(x0, x1+1): put(r, x, y, c)
def vline(r, x, y0, y1, c):
    for y in range(y0, y1+1): put(r, x, y, c)
def pit(r, x0, x1):
    for x in range(x0, x1+1): put(r, x, 16, '.'); put(r, x, 17, '.')
def block(r, x0, x1, y0, y1, c='#'):
    for y in range(y0, y1+1):
        for x in range(x0, x1+1): put(r, x, y, c)

rooms = []

# 1 — LOADING DOCK 4: teach run, jump, chips, ?-block, a pit, an NPC, a 2-high step.
r = room("LOADING DOCK 4", 52)
put(r, 2, 15, 'P')
hline(r, 5, 9, 14, 'o')
block(r, 12, 13, 15, 15)
hline(r, 12, 13, 13, 'o')
put(r, 17, 12, '?'); r["powerups"].append([17, 12, "hardhat"])
pit(r, 21, 23)
hline(r, 20, 24, 12, 'o')
put(r, 28, 15, 'N'); r["npc"] = "Oi, courier! Mind the floor, I just waxed it. Nova Soma bills for footprints."
hline(r, 31, 35, 12, '='); hline(r, 31, 35, 11, 'o')
block(r, 39, 50, 14, 15)
hline(r, 41, 46, 12, 'o')
put(r, 48, 13, 'E')
rooms.append(r)

# 2 — CONVEYOR GALLERY: spike pit under catwalks, a spring to a high secret.
r = room("CONVEYOR GALLERY", 58)
put(r, 2, 15, 'P')
hline(r, 5, 10, 14, 'o')
hline(r, 14, 21, 15, '^')
hline(r, 13, 22, 12, '-'); hline(r, 14, 21, 11, 'o')
put(r, 27, 15, 'S')
hline(r, 24, 31, 6, '-'); hline(r, 25, 30, 5, 'o'); put(r, 31, 5, '$')
block(r, 36, 37, 14, 15)
hline(r, 40, 45, 13, 'o')
pit(r, 46, 48)
hline(r, 46, 48, 12, 'o')
block(r, 51, 56, 14, 15)
put(r, 54, 13, 'E')
rooms.append(r)

# 3 — SERVER STACKS: lasers on a timer, a patrolling drone, ladder to a secret ledge.
r = room("SERVER STACKS", 58)
put(r, 2, 15, 'P')
hline(r, 4, 8, 14, 'o')
put(r, 12, 1, 'L')
put(r, 18, 15, 'd')
hline(r, 16, 20, 12, 'o')
block(r, 23, 24, 14, 15)
vline(r, 25, 6, 15, 'H')
hline(r, 26, 33, 7, '='); hline(r, 29, 32, 6, 'o'); put(r, 33, 6, '$')
put(r, 31, 1, 'L')
put(r, 36, 15, 'd')
hline(r, 34, 40, 13, 'o')
put(r, 44, 12, '?'); r["powerups"].append([44, 12, "magboots"])
block(r, 48, 56, 14, 15)
hline(r, 49, 53, 12, 'o')
put(r, 54, 13, 'E')
rooms.append(r)

# 4 — COMPLIANCE CHECKPOINT: checkpoint, two drones, spikes, a pit, Stim Soles.
r = room("COMPLIANCE CHECKPOINT", 62)
put(r, 2, 15, 'P')
hline(r, 5, 9, 14, 'o')
put(r, 13, 15, 'd')
hline(r, 17, 19, 15, '^')
hline(r, 16, 20, 12, 'o')
put(r, 24, 12, '?'); r["powerups"].append([24, 12, "stimsoles"])
put(r, 29, 15, 'C')
pit(r, 33, 35)
hline(r, 32, 36, 12, 'o')
put(r, 40, 15, 'd')
put(r, 44, 1, 'L')
block(r, 48, 49, 14, 15)
hline(r, 52, 55, 15, '^')
hline(r, 51, 56, 12, '-'); hline(r, 52, 55, 11, 'o')
put(r, 59, 15, 'E')
put(r, 46, 15, 'N')
r["npc"] = "COMPLIANCE CHECKPOINT. Please smile for the drone. The drone does not smile back."
rooms.append(r)

# 5 — STEAM WORKS: steam vents on a cycle, a breakable crate wall, a secret behind a fake wall.
r = room("STEAM WORKS", 58)
put(r, 2, 15, 'P')
hline(r, 4, 9, 14, 'o')
put(r, 13, 15, 'v')
hline(r, 12, 14, 12, 'o')
put(r, 21, 15, 'v')
hline(r, 20, 22, 12, 'o')
block(r, 26, 27, 14, 15, 'B')
put(r, 31, 15, 'v')
hline(r, 30, 32, 12, 'o')
block(r, 36, 38, 13, 15)
put(r, 36, 14, '%'); put(r, 36, 15, '%')
put(r, 37, 15, '$'); put(r, 37, 14, '.'); put(r, 38, 14, '.'); put(r, 38, 15, '.')
hline(r, 36, 38, 12, 'o')
pit(r, 41, 43)
hline(r, 40, 44, 12, 'o')
block(r, 48, 56, 14, 15)
put(r, 53, 13, 'E')
rooms.append(r)

# 6 — DELIVERY HALL: victory lap with chip arcs, Mag-Boots, the reception desk.
r = room("DELIVERY HALL", 54)
put(r, 2, 15, 'P')
for i, x in enumerate(range(5, 16)):
    put(r, x, 14 - min(i, 10 - i) // 2, 'o')
put(r, 19, 12, '?'); r["powerups"].append([19, 12, "magboots"])
put(r, 24, 15, 'S')
hline(r, 22, 28, 7, 'o')
pit(r, 31, 33)
hline(r, 30, 34, 12, 'o')
put(r, 38, 15, 'd')
hline(r, 41, 46, 13, '='); hline(r, 41, 46, 12, 'o')
put(r, 48, 15, 'N')
r["npc"] = "Delivery desk! Sign here, here, here, and... here. Congratulations. Your debt is slightly smaller."
put(r, 51, 15, 'E')
rooms.append(r)

# --- validate
for i, r in enumerate(rooms):
    g = r["g"]; w = r["w"]
    assert all(len(row) == w for row in g), r["name"]
    flat = "".join("".join(row) for row in g)
    assert flat.count('P') == 1 and flat.count('E') == 1, r["name"]
    for y, row in enumerate(g):
        for x, c in enumerate(row):
            if c in 'PENCd':
                assert g[y+1][x] in '#=B', f"{r['name']}: {c} at {x},{y} has no floor"
    assert g[16][1] == '#' and g[16][w-2] == '#', f"{r['name']}: edges need floor"

out = ['extends RefCounted', '## Delivery-tunnel rooms (generated by tools/rooms.py; edit there, not here).',
       '## Legend: # wall  = girder  - one-way catwalk  H ladder  ^ spikes  o chip  $ secret cache',
       '## ? block  B breakable crate  S spring  % secret (fake) wall  C checkpoint  E exit  P start',
       '## d drone  L laser emitter  v steam vent  N npc  . empty', '', 'const ROOMS := [']
for r in rooms:
    out.append('\t{')
    out.append(f'\t\t"name": "{r["name"]}",')
    out.append(f'\t\t"npc": "{r["npc"]}",')
    out.append('\t\t"powerups": [' + ", ".join(f'[{a}, {b}, "{c}"]' for a, b, c in r["powerups"]) + '],')
    out.append('\t\t"map": [')
    for row in r["g"]:
        out.append(f'\t\t\t"{"".join(row)}",')
    out.append('\t\t],')
    out.append('\t},')
out.append(']')
pathlib.Path(sys.argv[1]).write_text("\n".join(out) + "\n")
print("ok", [r["name"] for r in rooms])
