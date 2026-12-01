"""Fast local replay of the delivery tunnel: a Python port of corridor_body.gd +
corridor_bot.gd (lasers/vents/drones simplified) to find where the CI bot gets
stuck without running Godot. Usage: python3 tools/sim_rooms.py [room_index]"""
import math, re, sys, pathlib

T = 40.0; W = 26.0; H = 50.0
RUN, SPRINT, CHARGE = 300.0, 430.0, 0.6
GA, AA, SKID = 2300.0, 1500.0, 2900.0
GH, GF, MAXF, JV, SV = 2400.0, 4300.0, 950.0, 900.0, 1500.0
COY, BUF = 0.10, 0.13

def load_rooms():
    src = pathlib.Path(__file__).with_name("..").joinpath("game/delivery/corridor_rooms.gd").resolve().read_text()
    rooms = []
    for block in src.split('"name": ')[1:]:
        name = block.split('"')[1]
        rows = re.findall(r'^\t\t\t"([^"]*)",$', block, re.M)
        rooms.append((name, rows))
    return rooms

class Room:
    def __init__(self, rows): self.g = rows; self.open = set(); self.t = 0.0
    def ch(self, cx, cy):
        if cy < 0 or cy >= len(self.g): return '.'
        if cx < 0 or cx >= len(self.g[cy]): return '#'
        if (cx, cy) in self.open: return '.'
        return self.g[cy][cx]
    def solid(self, cx, cy): return self.ch(cx, cy) in '#=?B'
    def oneway(self, cx, cy): return self.ch(cx, cy) == '-'
    def floor_(self, cx, cy): return self.solid(cx, cy) or self.oneway(cx, cy)

class Body:
    def __init__(self, x, y):
        self.x, self.y, self.vx, self.vy = x, y, 0.0, 0.0
        self.ground = True; self.coy = 0.0; self.buf = 0.0; self.charge = 0.0; self.jumping = False; self.spring = False
    def step(self, dt, mx, jp, jh, sp, r):
        self.buf = BUF if jp else max(0.0, self.buf - dt)
        self.coy = COY if self.ground else max(0.0, self.coy - dt)
        target = mx * RUN
        if abs(mx) > 0.6 and self.ground and abs(self.vx) >= RUN * 0.95: self.charge += dt
        elif abs(mx) < 0.3: self.charge = 0.0
        if sp and self.charge >= CHARGE: target = math.copysign(SPRINT, mx) if mx else 0.0
        acc = GA if self.ground else AA
        if abs(mx) > 0.1:
            self.vx = mv(self.vx, target, acc * dt)
        elif self.ground: self.vx = mv(self.vx, 0.0, SKID * dt)
        if self.buf > 0 and self.coy > 0:
            self.vy = -JV; self.buf = 0; self.coy = 0; self.jumping = True; self.ground = False
        if self.jumping and (not jh or self.vy >= 0): self.jumping = False
        g = GH if (self.jumping or self.spring) else GF
        if self.vy >= 0: self.spring = False
        self.vy = min(self.vy + g * dt, MAXF)
        self.movex(self.vx * dt, r)
        self.ground = False
        self.movey(self.vy * dt, r)
    def movex(self, dx, r):
        self.x += dx
        top, bot = int((self.y - H + 1) // T), int((self.y - 1) // T)
        if dx > 0:
            col = int((self.x + W / 2) // T)
            if any(r.solid(col, cy) for cy in range(top, bot + 1)): self.x = col * T - W / 2 - 0.01; self.vx = 0
        elif dx < 0:
            col = int((self.x - W / 2) // T)
            if any(r.solid(col, cy) for cy in range(top, bot + 1)): self.x = (col + 1) * T + W / 2 + 0.01; self.vx = 0
    def movey(self, dy, r):
        old = self.y; self.y += dy
        l, rt = int((self.x - W / 2 + 1) // T), int((self.x + W / 2 - 1) // T)
        if dy > 0:
            row = int(self.y // T)
            for cx in range(l, rt + 1):
                if r.solid(cx, row) or (r.oneway(cx, row) and old <= row * T + 0.5):
                    self.y = row * T; self.vy = 0; self.ground = True; return
        elif dy < 0:
            row = int((self.y - H) // T)
            for cx in range(l, rt + 1):
                if r.solid(cx, row): self.y = (row + 1) * T + H; self.vy = 0; self.jumping = False; return

def mv(a, b, d): return b if abs(b - a) <= d else a + math.copysign(d, b - a)

def run_room(name, rows, seconds=60.0, verbose=False):
    r = Room(rows); dt = 1 / 60
    px = py = 0; ex = ey = 0
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            if c == 'P': px, py = x, y
            if c == 'E': ex, ey = x, y
            if c == 'S': pass
    b = Body((px + 0.5) * T, (py + 1) * T)
    stuck = 0.0; lastx = b.x; back = 0.0; t = 0.0
    springs = {(x, y) for y, row in enumerate(rows) for x, c in enumerate(row) if c == 'S'}
    trace = []
    caches = {(x, y) for y, row in enumerate(rows) for x, c in enumerate(row) if c == '$'}
    found = set()
    while t < seconds:
        t += dt
        cx, row = int(b.x // T), int((b.y - 1) // T)
        mx, jp, jh = 1.0, False, not b.ground
        if abs(b.x - lastx) < 1.0 and b.ground: stuck += dt
        else: stuck = 0.0
        lastx = b.x
        if b.x > (ex + 0.5) * T + T:
            mx = -1.0
        elif back > 0:
            back -= dt; mx = -1.0
        elif stuck > 0.6:
            stuck = 0.0; back = 0.35
        elif b.ground:
            wall = r.solid(cx + 1, row) or r.solid(cx + 1, row - 1)
            gap = not r.floor_(cx + 1, row + 1) and not r.floor_(cx + 2, row + 1)
            spikes = r.ch(cx + 1, row) == '^' or r.ch(cx + 2, row) == '^'
            if wall or gap or spikes: jp = jh = True
        b.step(dt, mx, jp, jh, True, r)
        for (sx, sy) in springs:
            if b.vy >= 0 and sx * T <= b.x < (sx + 1) * T and sy * T <= b.y - 4 < (sy + 1) * T:
                b.vy = -SV; b.spring = True; b.jumping = False; b.ground = False
        for cy in range(int((b.y - H) // T), int(b.y // T) + 1):
            for cxx in range(int((b.x - 15) // T), int((b.x + 15) // T) + 1):
                if r.ch(cxx, cy) == 'B': r.open.add((cxx, cy))
        for (qx, qy) in caches:
            if abs((qx + 0.5) * T - b.x) < 20 and b.y - H - 6 < (qy + 0.5) * T < b.y + 6:
                found.add((qx, qy))
        if b.y > 18 * T + 120: b.x, b.y, b.vx, b.vy = (px + 0.5) * T, (py + 1) * T, 0, 0
        if int(t * 4) != int((t - dt) * 4): trace.append((round(t, 2), round(b.x / T, 1), round(b.y / T, 2), b.ground))
        door = (ex * T - 10, (ey - 1) * T, (ex + 1) * T + 10, (ey + 1) * T)
        if b.x + W / 2 > door[0] and b.x - W / 2 < door[2] and b.y > door[1] and b.y - H < door[3]:
            return True, t, trace + [("secrets", len(found), len(caches), "")]
    return False, t, trace

if __name__ == "__main__":
    rooms = load_rooms()
    pick = [int(sys.argv[1])] if len(sys.argv) > 1 else range(len(rooms))
    all_ok = True
    for i in pick:
        name, rows = rooms[i]
        ok, t, trace = run_room(name, rows)
        sec = trace[-1] if ok else None
        print(f"{i + 1}. {name}: {'OK' if ok else 'STUCK'} in {t:.1f}s" + (f"  secrets {sec[1]}/{sec[2]}" if ok else ""))
        if not ok:
            all_ok = False
            for p in trace[-12:]: print("   t=%s col=%s row(feet)=%s ground=%s" % p)
    sys.exit(0 if all_ok else 1)
