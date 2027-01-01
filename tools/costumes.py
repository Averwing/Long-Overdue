# Draws the holiday costumes onto the mascots: python3 tools/costumes.py
# Needs: pip install resvg-py pillow numpy. Reads Textures/Mascots.tga, writes one Textures/Holiday*.tga per holiday.
import io, math, os
import numpy as np, resvg_py
from PIL import Image, ImageFilter
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + '/'
CELL, BIG, SCALE = 146, 4, 0.86   # mascots shrink a little so the hats fit in their cell
INK, CREAM = '#1f1524', (252, 241, 214)
R, W, G, K, P, O, Y = '#d8322f', '#fdf6e6', '#2f9a4f', '#2a2030', '#8a4fc0', '#f08a24', '#f7c843'
PINK, LEAF, BROWN = '#f58cb0', '#5cb85c', '#8a5a33'

def p(d, f='none', w=3, s=INK): return f'<path d="{d}" fill="{f}" stroke="{s}" stroke-width="{w}"/>'
def e(x, y, rx, ry, f, w=3, s=INK): return f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" fill="{f}" stroke="{s}" stroke-width="{w}"/>'
def c(x, y, r, f, w=3, s=INK): return e(x, y, r, r, f, w, s)
def b(x, y, w, h, f, r=2, sw=3): return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{f}" stroke="{INK}" stroke-width="{sw}"/>'
def g(x, y, art, s=1, r=0): return f'<g transform="translate({x} {y}) rotate({r}) scale({s})">{art}</g>'

# small shapes, centred on 0,0
def star(r, f=Y):
    pts = [(math.sin(i * math.pi / 5) * (r if i % 2 == 0 else r * .48), -math.cos(i * math.pi / 5) * (r if i % 2 == 0 else r * .48)) for i in range(10)]
    return p('M' + 'L'.join(f'{x:.1f} {y:.1f}' for x, y in pts) + 'Z', f, 2.5)
HEART = p('M0 9 C-16 -2 -10 -13 0 -5 C10 -13 16 -2 0 9Z', '#ef476f', 2.5) + e(-5, -4, 2, 1.5, '#ffd0dc', 0)
SHAM = p('M0 2 Q3 9 1 14', w=3.5) + ''.join(g(0, 0, p('M0 0 C-9 -5 -7 -13 0 -9 C7 -13 9 -5 0 0Z', '#3fb05a', 2.5), 1, a) for a in (0, 120, 240))
GHOST = p('M-8 9 V-3 Q-8 -12 0 -12 Q8 -12 8 -3 V9 L4 6 L0 9 L-4 6Z', W, 2.5) + c(-3, -3, 1.4, INK, 0) + c(3, -3, 1.4, INK, 0)
def flower(f, mid=Y, r=4.6): return ''.join(c(5 * math.sin(a * 1.2566), -5 * math.cos(a * 1.2566), r, f, 2) for a in range(5)) + c(0, 0, 3.4, mid, 1.5)
def leaf(f): return p('M0 9 L-2 4 L-9 5 L-6 0 L-10 -5 L-4 -5 L0 -12 L4 -5 L10 -5 L6 0 L9 5 L2 4Z', f, 2.2)
def egg(f, band): return p('M0 -15 C9 -15 13 0 11 6 C9 13 -9 13 -11 6 C-13 0 -9 -15 0 -15Z', f) + p('M-11 2 L-6 -2 L-1 2 L4 -2 L9 2', w=3, s=band) + c(-4, -8, 1.6, band, 0) + c(4, -8, 1.6, band, 0)

# hats: 0,0 is the middle of the head's top edge
BAND = lambda f: p('M-33 6 Q-33 -5 0 -6 Q33 -5 33 6 Q0 -1 -33 6Z', f)
fluff = lambda f, n=7, r=6.5, w=27: p(f'M{-w} 0 H{w}', w=17) + ''.join(c(-w + i * 2 * w / (n - 1), 0, r, f, 2.2) for i in range(n)) + p(f'M{-w} 0 H{w}', w=8, s=f)
def party(a, z): return p('M-24 1 L0 -44 L24 1Z', a) + p('M-15.5 -15 L-12 -21.5 L16 -5 L19.5 -8 L24 1 L14 1Z', z, 0) + p('M-24 1 L0 -44 L24 1Z') + fluff(W, 7, 6, 25) + c(0, -43, 6.5, z)
def topper(f, band, badge=''): return p('M-23 0 L-25 -36 Q0 -41 25 -36 L23 0Z', f) + p('M-23.6 -5 L-24.2 -15 Q0 -19 24.2 -15 L23.6 -5Z', band, 2) + e(0, 1, 38, 6.5, f) + g(0, -11, badge)
def boppers(shape, f): return ''.join(p(f'M{s * 14} -3 Q{s * 10} -14 {s * 20} -22') + g(s * 21, -29, shape, 1.05, s * 14) for s in (-1, 1)) + BAND(f)
def crown(items, f): return p('M-34 2 Q0 -8 34 2', w=8) + p('M-34 2 Q0 -8 34 2', w=4, s=f) + ''.join(g(x, y, items[i % len(items)], sc) for i, (x, y, sc) in enumerate([(-31, 0, .9), (31, 0, .9), (-17, -5, 1), (17, -5, 1), (0, -8, 1.25)]))
LION = (c(-33, -20, 7, Y) + c(33, -20, 7, Y) + p('M-33 2 Q-36 -36 0 -38 Q36 -36 33 2Z', R) + p('M-30 -14 Q-16 -30 0 -20 Q16 -30 30 -14', w=6, s=Y)
    + c(-14, -13, 8, W) + c(14, -13, 8, W) + c(-12, -12, 3.6, INK, 0) + c(14 - 2, -12, 3.6, INK, 0) + p('M-5 -33 Q0 -52 5 -33Z', Y) + c(0, -25, 4.5, '#9be0f0', 2.2) + fluff(W, 8, 6, 31))
KNOT = (BAND(R) + p('M-3 -8 C-34 -32 -36 2 -3 -6Z', R) + p('M3 -8 C34 -32 36 2 3 -6Z', R) + p('M0 -12 L10 -22 L0 -32 L-10 -22Z', Y) + p('M0 -16 L5 -22 L0 -27 L-5 -22Z', R, 2) + c(0, -7, 7, Y))
EARS = ''.join(g(s * 15, -4, p('M-8 2 Q-13 -38 0 -42 Q13 -38 8 2Z', W) + p('M-4 0 Q-6 -29 0 -33 Q6 -29 4 0Z', PINK, 0), 1, s * 11) for s in (-1, 1)) + BAND(PINK)
CHICK = (p('M-22 -12 Q-22 -38 0 -38 Q22 -38 22 -12 V0 H-22Z', Y) + p('M-3 -38 Q-5 -46 1 -45 M1 -38 Q5 -45 8 -42') + c(-8, -24, 2.6, INK, 0) + c(8, -24, 2.6, INK, 0) + p('M-4 -21 L4 -21 L0 -16Z', O, 2)
    + p('M-28 4 Q-30 -6 -27 -12 L-19 -6 L-12 -14 L-4 -6 L4 -14 L12 -6 L19 -14 L27 -10 Q30 -4 28 4 Q0 9 -28 4Z', '#bfe3f2'))
BONNET = e(0, 1, 39, 8, '#f3d58a') + p('M-25 0 Q-25 -32 0 -32 Q25 -32 25 0 Q0 6 -25 0Z', '#f3d58a') + p('M-25 -2 Q0 5 25 -2 L24.5 -10 Q0 -3 -24.5 -10Z', '#7cc6ea', 2) + g(-13, -7, flower(PINK)) + g(2, -4, flower(W)) + g(15, -8, flower('#c79bf0'))
WITCH = p('M-24 0 Q-12 -28 -2 -40 Q8 -50 22 -40 Q12 -38 13 -30 Q16 -12 24 0Z', '#4b2d73') + p('M-24 0 Q-20 -7 -18 -11 Q0 -5 19 -11 L24 0Z', O, 2) + b(-6, -10, 12, 10, Y, 1, 2.5) + e(0, 2, 41, 7, '#4b2d73') + b(-6, -10, 12, 9, Y, 1, 2.5) + b(-2.5, -7, 5, 4, '#4b2d73', 0, 0)
PUMPKIN = p('M-2 -30 Q-3 -42 7 -43 L9 -36 Q4 -36 5 -29Z', G) + e(-19, -13, 15, 17, O) + e(19, -13, 15, 17, O) + e(0, -14, 15, 19, '#f79a35') + p('M8 -33 Q22 -42 26 -30 Q16 -26 8 -33Z', LEAF, 2.2) + p('M-34 1 Q0 9 34 1', w=5)
ACORN = p('M-4 -30 Q-6 -42 3 -44 L7 -40 Q3 -38 4 -30Z', BROWN) + p('M-34 4 Q-34 -32 0 -33 Q34 -32 34 4 Q0 11 -34 4Z', '#a5713f') + p('M-28 -12 Q0 -4 28 -12 M-20 -23 Q0 -16 20 -23 M-14 -29 Q-18 -12 -14 4 M14 -29 Q18 -12 14 4', w=2)
SANTA = p('M-27 0 Q-20 -40 8 -38 Q32 -34 37 -10 Q26 -20 18 -18 Q24 -8 26 0Z', R) + p('M10 -27 Q16 -24 18 -18', w=2.5) + c(37, -7, 7, W) + fluff(W)
ELF = p('M-26 0 Q-16 -30 -4 -46 Q14 -30 26 0Z', G) + p('M-14 -23 Q0 -16 13 -23 L18 -15 Q0 -7 -18 -15Z', Y, 2) + c(-4, -45, 6, Y) + p('M-31 4 L-29 -7 H29 L31 4 L22 -1 L14 7 L7 0 L0 8 L-7 0 L-14 7 L-22 -1Z', R)
ANTLERS = ''.join(f'<g transform="scale({s} 1)">' + p('M12 -2 Q12 -18 22 -26 M15 -13 Q26 -12 30 -19 M19 -23 Q16 -32 20 -38 M22 -26 Q30 -28 33 -35', w=9) + p('M12 -2 Q12 -18 22 -26 M15 -13 Q26 -12 30 -19 M19 -23 Q16 -32 20 -38 M22 -26 Q30 -28 33 -35', w=4.5, s='#b98050') + '</g>' for s in (-1, 1)) + BAND(R) + p('M0 -5 Q-9 -17 -15 -6 Q-8 -1 0 -5Z', G, 2) + p('M0 -5 Q9 -17 15 -6 Q8 -1 0 -5Z', G, 2) + c(0, -5, 4, R, 2)

# around the neck: 0,0 is the middle of the chest
def bow(f, mid): return p('M0 0 L-17 -9 Q-20 0 -17 9Z', f) + p('M0 0 L17 -9 Q20 0 17 9Z', f) + c(0, 0, 4.8, mid, 2.5)
def scarf(f, z): return p('M14 3 L26 20 L15 24 L6 5Z', f) + p('M18.5 11 L10.5 15 M23 17 L13 21', w=3, s=z) + p('M-37 -6 Q0 6 37 -6 L38 4 Q0 16 -38 4Z', f) + ''.join(p(f'M{x} {y - 4} L{x - 1} {y + 5}', w=3.5, s=z) for x, y in ((-28, 0), (-15, 3), (0, 5), (28, 0)))

# in the hand: 0,0 is where it stands on the floor beside the feet, drawn upwards
SPARK = p('M0 0 L0 -26', w=5) + p('M0 0 L0 -26', w=2, s='#b9b9c4') + g(0, -34, star(13)) + c(0, -34, 3.5, W, 0)
BALLOON = lambda f: p('M0 0 Q6 -12 0 -24', w=2.5) + f
BALL = BALLOON(e(0, -38, 11, 14, '#4aa3e0') + e(-4, -43, 2.5, 4, W, 0))
HBALL = BALLOON(g(0, -36, HEART, 1.5))
LANTERN = p('M0 -50 V-38', w=3) + p('M0 -12 V0 M-4 -11 V-3 M4 -11 V-3', w=2.5, s=Y) + e(0, -26, 15, 12.5, R) + p('M-6 -38 Q-10 -26 -6 -14 M6 -38 Q10 -26 6 -14', w=2, s=Y) + b(-8, -41, 16, 5, Y, 1, 2.5) + b(-8, -16, 16, 5, Y, 1, 2.5)
ENVELOPE = g(0, -17, b(-11, -16, 22, 31, R) + p('M-11 -14 L0 -4 L11 -14', w=2.5, s=Y) + c(0, 4, 5, Y, 2), 1, -8)
CRACKERS = p('M0 -46 V-4', w=3) + ''.join(g(s * 6, -36 + i * 9, b(-4, -5, 8, 10, R, 2, 2.2) + p('M-3 -2 H3', w=2, s=Y), 1, s * 28) for i in range(4) for s in (-1, 1)) + g(0, 0, star(6))
LETTER = g(0, -12, b(-16, -11, 32, 22, W) + p('M-16 -10 L0 3 L16 -10', w=2.5) + g(0, 2, HEART, .65), 1, -7)
POT = ''.join(c(x, y, 4.6, Y, 2) for x, y in ((-8, -24), (8, -24), (0, -28), (-3, -23), (4, -22))) + p('M-14 -20 Q-20 -2 -8 0 H8 Q20 -2 14 -20Z', K) + b(-16, -23, 32, 6, '#443650', 3)
CLOVER = g(0, -20, SHAM, 1.45)
EGG = g(0, -12, egg('#8fd3f0', W))
BASKET = p('M-13 -14 Q0 -46 13 -14', w=7) + p('M-13 -14 Q0 -46 13 -14', w=3, s='#d9a35f') + g(-6, -18, egg(PINK, W), .65) + g(6, -18, egg('#a7e08a', Y), .65) + p('M-16 -15 H16 L12 0 H-12Z', '#d9a35f') + p('M-14 -8 H14', w=2)
BUCKET = p('M-12 -18 Q0 -40 12 -18') + c(-5, -21, 4, PINK, 2) + c(5, -22, 4, '#7cc6ea', 2) + p('M-15 -19 Q-18 0 -8 0 H8 Q18 0 15 -19Z', O) + p('M-8 -12 L-3 -12 L-5.5 -8Z M8 -12 L3 -12 L5.5 -8Z', INK, 0) + p('M-7 -5 Q0 0 7 -5', w=2.5)
LOLLY = p('M0 0 V-22', w=5) + p('M0 0 V-22', w=2, s=W) + c(0, -32, 11, P) + p('M0 -32 Q5 -36 5 -31 Q3 -25 -3 -27 Q-9 -32 -3 -38', w=2.5, s=O)
PIE = p('M-16 -10 L-11 0 H11 L16 -10Z', '#c9ccd6') + p('M-18 -10 Q0 -28 18 -10Z', '#e0a35a') + p('M-5 -14 L-7 -17 M0 -15 V-19 M5 -14 L7 -17', w=2.2) + p('M-4 -24 Q-8 -30 -3 -35 M5 -24 Q1 -30 6 -35', w=2, s=W)
CORN = p('M0 -42 Q10 -36 9 -14 Q0 -4 -9 -14 Q-10 -36 0 -42Z', Y) + p('M-3 -38 V-14 M3 -38 V-14 M-8 -30 H8 M-9 -22 H9', w=1.6, s='#c98f1c') + p('M0 0 Q-18 -10 -13 -28 Q-2 -18 0 0Z', LEAF) + p('M0 0 Q18 -10 13 -28 Q2 -18 0 0Z', LEAF)
CANE = p('M-4 0 V-28 Q-4 -38 4 -38 Q12 -38 12 -28', w=11) + p('M-4 0 V-28 Q-4 -38 4 -38 Q12 -38 12 -28', w=6, s=W) + f'<path d="M-4 0 V-28 Q-4 -38 4 -38 Q12 -38 12 -28" fill="none" stroke="{R}" stroke-width="6" stroke-dasharray="5 6" stroke-linecap="butt"/>'
GIFT = b(-14, -22, 28, 22, G) + p('M0 -22 V0 M-14 -12 H14', w=5, s=R) + p('M0 -22 C-16 -38 -16 -18 0 -22Z', R, 2.5) + p('M0 -22 C16 -38 16 -18 0 -22Z', R, 2.5)
# behind the back: 0,0 is the middle of the body
WINGS = ''.join(f'<g transform="scale({s} 1)">' + p('M30 4 Q44 -34 66 -26 Q70 -16 62 -10 Q68 -4 58 4 Q60 12 48 14 Q38 18 30 10Z', W) + p('M40 2 Q50 -4 60 -10 M42 8 Q50 6 57 4', w=2) + '</g>' for s in (-1, 1))
BATS = ''.join(f'<g transform="scale({s} 1)">' + p('M30 -8 Q42 -36 66 -30 L64 12 Q57 2 51 12 Q46 4 40 14 Q36 6 30 12Z', '#4b2d73') + p('M36 -8 Q50 -22 65 -29 M38 -4 L51 11', w=2) + '</g>' for s in (-1, 1))
TAIL = ''.join(g(0, 22, p('M-9 -40 Q-13 -78 0 -82 Q13 -78 9 -40Z', f) + p('M-6 -68 Q0 -73 6 -68', w=3.5, s=W), 1, a) for a, f in ((-86, R), (86, R), (-62, O), (62, O), (-38, Y), (38, Y)))

# what the cast can wear: hat, neck, floor, back
SETS = {
    'NewYear': [(party('#4aa3e0', Y), bow(Y, R), SPARK, ''), (topper(K, Y, star(7, W)), bow(K, Y), BALL, ''), (boppers(star(9), P), bow(P, Y), SPARK, ''), (party('#e0559a', '#8fe0d0'), scarf('#3d57b8', Y), BALL, '')],
    'Lunar': [(LION, '', LANTERN, ''), (crown([flower('#ff9dbb')], BROWN), scarf(R, Y), ENVELOPE, ''), (KNOT, bow(R, Y), CRACKERS, ''), (LION, scarf(Y, R), ENVELOPE, ''), (crown([flower('#f2545b'), flower(Y, R)], BROWN), bow(Y, R), LANTERN, '')],
    'Hearts': [(boppers(HEART, R), bow(PINK, R), LETTER, ''), (crown([flower('#e23d5a', '#a01f3c')], G), '', HBALL, WINGS), (topper('#a8264a', PINK, g(0, 0, HEART, .7)), bow(R, W), LETTER, ''), (crown([flower(PINK), flower(W)], G), scarf(PINK, W), HBALL, '')],
    'Lucky': [(topper('#2c8a47', K, b(-7, -6, 14, 12, Y) + b(-3, -2.5, 6, 5, K, 0, 0)), bow(O, G), POT, ''), (boppers(SHAM, Y), scarf('#2c8a47', W), CLOVER, ''), (topper('#3fb05a', O, g(0, -1, SHAM, .6)), bow('#2c8a47', Y), CLOVER, ''), (crown([SHAM], Y), bow(O, W), POT, '')],
    'Spring': [(EARS, bow('#7cc6ea', Y), EGG, ''), (BONNET, '', BASKET, ''), (CHICK, scarf('#c79bf0', W), EGG, ''), (crown([flower(PINK), flower(W), flower('#c79bf0')], LEAF), bow(Y, PINK), BASKET, '')],
    'Spooky': [(WITCH, '', BUCKET, ''), (PUMPKIN, bow(P, O), LOLLY, BATS), (boppers(GHOST, K), scarf(O, K), BUCKET, ''), (WITCH, bow(O, K), LOLLY, BATS), (PUMPKIN, scarf(K, O), BUCKET, '')],
    'Harvest': [(crown([leaf(O), leaf(R), leaf(Y)], BROWN), scarf('#a8452a', Y), PIE, ''), (ACORN, bow(O, BROWN), CORN, TAIL), (topper(BROWN, Y, leaf(R)), bow(R, Y), PIE, ''), (ACORN, scarf(O, BROWN), CORN, '')],
    'Winter': [(SANTA, scarf(G, W), GIFT, ''), (ANTLERS, bow(R, G), CANE, ''), (ELF, scarf(R, W), CANE, ''), (SANTA, bow(G, R), GIFT, ''), (ELF, '', GIFT, '')],
}

# Where a hat goes: y of the head's top, then how much of the mascot's own headgear to take off (everything above that y).
HEAD = {i: (38, 32) for i in range(1, 42)}
HEAD.update({4: (27, 0), 7: (36, 26), 9: (37, 29), 16: (37, 28), 17: (37, 28), 22: (37, 29), 11: (30, 21), 12: (38, 31), 13: (30, 0), 14: (37, 0), 18: (26, 15), 19: (37, 0), 20: (38, 0), 21: (34, 24), 24: (21, 0),
    27: (24, 0), 28: (37, 30), 32: (37, 30), 35: (25, 0), 36: (31, 23), 39: (26, 15), 41: (30, 21)})
BARE = {2, 24, 33, 41, 13}         # beards, a cage and a lamp: nothing round the neck
NOBACK = {25, 37, 41, 12, 23, 19}  # these have wings, rays or legs of their own there

def draw(art):
    if not art: return np.zeros((CELL * BIG, CELL * BIG, 4), np.float32)
    svg = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {CELL} {CELL}" width="{CELL * BIG}" height="{CELL * BIG}"><g stroke-linejoin="round" stroke-linecap="round" fill="none">{art}</g></svg>'
    im = Image.open(io.BytesIO(bytes(resvg_py.svg_to_bytes(svg_string=svg)))).convert('RGBA')
    a = np.asarray(im, np.float32) / 255
    return np.dstack([a[..., :3] * a[..., 3:], a[..., 3]])
def halo(layer, r=2.0):
    n = int(r * BIG); m = Image.fromarray((layer[..., 3] * 255).astype('uint8'))
    pad = np.pad(np.asarray(m) > 100, n); out = np.zeros_like(pad)
    for y in range(-n, n + 1):
        x = int(math.sqrt(n * n - y * y)); row = np.roll(pad, y, 0); cs = np.cumsum(np.pad(row.astype(np.int32), ((0, 0), (x + 1, x))), 1)
        out |= (cs[:, 2 * x + 1:] - cs[:, :-2 * x - 1]) > 0
    a = out[n:-n, n:-n].astype(np.float32)
    return np.dstack([a * v / 255 for v in CREAM] + [a])
def over(top, under): return top + under * (1 - top[..., 3:])

def dress(cell, i, outfit):
    hat, neck, floor, back = outfit
    y, cut = HEAD[i]
    a = np.asarray(cell, np.float32).copy() / 255
    if cut: a[:cut, 0 if i == 40 else 22:146 if i in (36, 40) else 128] = 0
    if i == 40: a[:42, 106:] = 0 # sparks of its fuse
    left, right = a[95:130, :30, 3].sum(), a[95:130, 118:, 3].sum()
    a[..., :3] *= a[..., 3:]
    im = np.dstack([np.asarray(Image.fromarray(a[..., k]).transform((CELL * BIG,) * 2, Image.AFFINE,
        (1 / SCALE / BIG, 0, CELL / 2 - CELL / 2 / SCALE, 0, 1 / SCALE / BIG, 136 - 136 / SCALE), Image.BICUBIC)) for k in range(4)]).clip(0, 1)
    at = lambda x, yy, art, s=1, r=0: g(CELL / 2 + (x - CELL / 2) * SCALE, 136 + (yy - 136) * SCALE, art, s * SCALE, r)
    size = 1 if y > 32 else .9
    front = at(73, y, hat, size, 0 if i % 3 else (-5 if i % 2 else 5))
    if neck and i not in BARE: front += at(73, 108, neck, .95)
    front += at(17 if left <= right else 129, 134, floor, .95)
    behind = draw(at(73, 76, back, .93) if back and i not in NOBACK else '')
    front = draw(front)
    out = over(front, over(im, over(halo(front), over(behind, halo(behind)))))
    small = out.reshape(CELL, BIG, CELL, BIG, 4).mean((1, 3))
    al = small[..., 3:]
    return np.dstack([np.where(al > 0, small[..., :3] / np.maximum(al, 1e-4), 0), al]).clip(0, 1)

def main():
    raw = open(ROOT + 'Textures/Mascots.tga', 'rb').read()
    sheet = Image.open(ROOT + 'Textures/Mascots.tga').convert('RGBA')
    flip = not raw[17] & 0x20
    for name, outfits in SETS.items():
        page = np.zeros((1024, 1024, 4), np.float32)
        for i in range(1, 42):
            x, y = (i - 1) % 7 * CELL, (i - 1) // 7 * CELL
            page[y:y + CELL, x:x + CELL] = dress(sheet.crop((x, y, x + CELL, y + CELL)), i, outfits[(i - 1) % len(outfits)])
        px = (page * 255 + .5).astype('uint8')
        if os.environ.get('PREVIEW'):
            bg = Image.new('RGBA', (1024, 1024), (60, 60, 70, 255)); bg.alpha_composite(Image.fromarray(px)); bg.crop((0, 0, 1024, 876)).save(f"{os.environ['PREVIEW']}/{name}.png")
        px = px[..., [2, 1, 0, 3]]
        open(ROOT + f'Textures/Holiday{name}.tga', 'wb').write(raw[:18] + (px[::-1] if flip else px).tobytes())
main()
