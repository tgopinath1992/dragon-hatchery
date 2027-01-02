"""The 3D models of Dragon Hatchery.  Blender -b --factory-startup -P tools/build_models.py"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE + "/../addons/bt_engine/tools")
from models_common import *

WOOD, PALE, STRAW, CREAM, HORN = '#9a6a42', '#e2b47a', '#e8c066', '#fff1d6', '#ffe9b8'
bit(); cloud(); slab(); disc(); star(); pine(); pine('snowpine', ('#5f8fa0', '#f4fbff')); bush(flower='#ff9ab8'); rock('rock', ('#6a5f78', '#a89ab0')); rock('snowrock', ('#8fa0b8', '#ffffff'), 6); grass(); flower(); tree(leaf=('#3b8a35', '#9ad05a'))

# ---- dragons: a layer that takes the colour of the dragon, one that keeps its own, and two kinds of marks ----
SKIN, LITE, DARK = '#ffffff', '#ffffff', '#c4bcc8'
def dragon(shape, baby):
    n = ('b_' if baby else '') + shape; H = 1.35 if baby else 1.0       # babies have big heads
    slim = {'drake': 1.0, 'serpent': .8, 'winged': .9, 'horned': 1.18}[shape]
    s = Model(n); hy, hz = (.98, .34) if not baby else (.86, .28)
    if shape == 'serpent' and not baby: hy = 1.16
    hr = .29 * H
    legs_ = ((.2, .26), (.22, -.24))
    for k in (-1, 1):
        for i, (x, z) in enumerate(legs_):
            s.cyl(.1 * slim, .34, (x * k * slim, .02, z), SKIN, top=.12 * slim, n=10, joint=leg(k * (1 if i else -1), .36, z)); s.ball((.12, .07, .15), (x * k * slim, .06, z + .05), SKIN, joint=leg(k * (1 if i else -1), .36, z))
    s.blob([((0, .48, -.14), (.28 * slim, .27 * slim, .32), SKIN), ((0, .55, .14), (.25 * slim, .27, .26), SKIN), ((0, (hy + .6) / 2, (hz + .2) / 2 + .03), (.15, .26, .15), SKIN, (25, 0, 0)), ((0, hy, hz), (hr, hr * .9, hr * .95), SKIN), ((0, hy - hr * .25, hz + hr * .8), (hr * .62, hr * .42, hr * .5), SKIN)], voxel=.045, ratio=.5)
    l = 1.25 if shape == 'serpent' else .8
    p = [(0, .44, -.34), (0, .3, -.34 - l * .35), (0, .24, -.34 - l * .68), (0, .42, -.34 - l)]
    s.tube(p, [.2 * slim, .14 * slim, .085, .03], SKIN, n=12, joint=tail(.5, 0, -.3))
    o = Model(n + '_o', ground=False, ao=.3)
    o.blob([((0, .42, .16), (.18 * slim, .25, .27), CREAM), ((0, .4, -.12), (.18 * slim, .24, .3), CREAM)], voxel=.045, ratio=.5)
    [(o.ball((.068 * H, .08 * H, .05), (hr * .56 * k, hy + hr * .22, hz + hr * .76), '#ffffff', r=(0, 24 * k, 0), mat=SHINY), o.ball((.048 * H, .062 * H, .04), (hr * .55 * k, hy + hr * .2, hz + hr * .76 + .026), '#1c1420', r=(0, 24 * k, 0), mat=SHINY), o.ball(.018 * H, (hr * .5 * k + .012, hy + hr * .32, hz + hr * .76 + .062), '#ffffff', mat=GLOW, n=1)) for k in (-1, 1)]; [o.ball((.018, .014, .012), (.07 * k, hy - hr * .1, hz + hr * 1.27), '#3a2630', n=1) for k in (-1, 1)]; [o.ball((.055, .03, .03), (hr * .72 * k, hy - hr * .18, hz + hr * .62), '#ff9aa8') for k in (-1, 1)]
    for k in (-1, 1):
        for i, (x, z) in enumerate(legs_): [o.ball((.025, .025, .04), (x * k * slim + d, .045, z + .19), HORN, n=1, joint=leg(k * (1 if i else -1), .36, z)) for d in (-.06, 0, .06)]
    # Each kind has its own head-dress, back and wings.
    big = .55 if baby else 1.0
    if shape == 'drake':
        [o.cyl(.05 * H, .2 * big + .05, (.15 * k * H, hy + hr * .72, hz - .06), HORN, top=.01, n=8, r=(-28, 0, -14 * k)) for k in (-1, 1)]
        for i in range(6): z = .12 - i * .17; o.cyl(.06, .15, (0, .74 - max(0, i - 2) * .1, z), '#ffb84a', top=.005, n=6, sx=.5, joint=tail(.5, 0, -.3) if z < -.34 else None)
        wings = (.42, .3)
    elif shape == 'serpent':
        [o.tube([(hr * .4 * k, hy - hr * .2, hz + hr * .95), (hr * 1.2 * k, hy - .02, hz + hr * 1.35), (hr * 1.7 * k, hy + .16, hz + hr * 1.1)], [.02, .014, .004], '#ffd24a', n=6, joint=sway(2, .3)) for k in (-1, 1)]
        [s.ball((.17 * big + .05, .025, .11), (hr * 1.2 * k, hy + .08, hz - .08), LITE, r=(0, 30 * k, 30 * k)) for k in (-1, 1)]
        for i in range(8): z = .1 - i * .19; s.ball((.022, .15 - i * .008, .1), (0, .78 - min(i, 5) * .085, z), LITE, r=(-30, 0, 0), joint=tail(.5, 0, -.3) if z < -.34 else None)
        [s.ball((.02, .16, .14), (0, .46 + .1 * k, -.34 - l - .08), LITE, r=(34 * k, 0, 0), joint=tail(.5, 0, -.3)) for k in (-1, 1)]; wings = None
    elif shape == 'winged':
        [o.tube([(.12 * k * H, hy + hr * .7, hz - .05), (.2 * k * H, hy + hr + .1 * big, hz - .2), (.18 * k * H, hy + hr + .2 * big, hz - .34)], [.045, .035, .008], HORN) for k in (-1, 1)]; s.ball((.02, .12, .2), (0, hy + hr * .8, hz - .08), LITE); wings = (.95, .55)
    else:
        [o.tube([(.15 * k * H, hy + hr * .6, hz), (.36 * k * H, hy + hr * .8, hz + .04), (.44 * k * H, hy + hr * 1.3 + .05 * big, hz + .16 * big)], [.075, .06, .01], HORN) for k in (-1, 1)]; o.cyl(.055 * H, .2 * big + .04, (0, hy + hr * .05, hz + hr * 1.1), HORN, top=.006, n=8, r=(38, 0, 0))
        for i in range(5): z = .14 - i * .16; [o.cyl(.05, .14, (.09 * k, .74 - max(0, i - 2) * .07, z), HORN, top=.004, n=6, r=(0, 0, -22 * k)) for k in (-1, 1)]
        o.ball(.12, (0, .44, -.34 - l), HORN, joint=tail(.5, 0, -.3), lumps=.4); wings = (.4, .28)
    if wings and True:
        w, d = wings[0] * (.55 if baby else 1), wings[1] * (.6 if baby else 1)
        for k in (-1, 1):
            j = wing(k, .14 * k, .72); q = lambda x, y, z: ((.14 + x) * k, .72 + y, -.02 + z)
            s.tube([q(0, 0, 0), q(w * .5, w * .42, .02), q(w, w * .3, -.04)], [.045, .035, .012], DARK, n=7, joint=j)
            m = s; bm = [(0, 0), (.5 * w, .02), (w, -.04), (w * .86, -d * .62), (w * .62, -d * .72), (w * .45, -d), (w * .25, -d * .85), (.02, -d * .9)]
            s.poly([(x * k, z) for x, z in (bm if k > 0 else bm[::-1])], .022, (.14 * k, .72 + w * .17, -.02), LITE, r=(90 - 12, 0, 20 * k), joint=j, bevel=.006)
    st = Model(n + '_s', ground=False, ao=0)
    for z, a in ((.1, .255), (-.1, .27), (-.28, .235)): st.ring(a * slim, .03, (0, .5, z), '#ffffff', n=20, m=6, r=(0, 0, 10), arc=160)
    for i in range(3): f = (i + .6) / 3; st.ring((.17 - f * .09) * slim, .024, (0, .37 - f * .1, -.38 - l * .6 * f), '#ffffff', n=14, m=5, joint=tail(.5, 0, -.3))
    [st.ball((.03, .025, hr * .45), (x, hy + hr * .84 - abs(x) * .25, hz - .02), '#ffffff', r=(8, 0, 0)) for x in (-.1, 0, .1)]
    dt = Model(n + '_d', ground=False, ao=0); pts = [(.245 * slim * k, y, z) for k in (-1, 1) for y, z in ((.62, .12), (.5, -.04), (.64, -.2), (.44, -.3), (.46, .2))] + [(0, .32 + .02, -.34 - l * .36 + .0), (.02, hy + hr * .88, hz - .04), (.13, hy + hr * .74, hz + .06), (-.14, hy + hr * .72, hz)]
    for i, q in enumerate(pts): dt.ball(.034 + .014 * (i % 3), q, '#ffffff', mat=GLOW, n=1)
for shape in ('drake', 'serpent', 'winged', 'horned'):
    for baby in (False, True): dragon(shape, baby)

# ---- eggs and nests ----
EGG = [(0, 0), (.17, .02), (.29, .14), (.33, .32), (.3, .52), (.21, .7), (.1, .8), (0, .83)]
m = Model('egg'); m.lathe(EGG, (0, 0, 0), '#ffffff', n=24, mat=SHINY)
m = Model('egg_s', ground=False, ao=0); [m.ring(r, .028, (0, y, 0), '#ffffff', r=(90, 0, 0), n=24, m=6) for r, y in ((.3, .2), (.325, .4), (.23, .64))]
m = Model('egg_d', ground=False, ao=0); [m.ball(.045 - .012 * (i % 2), ((.31 - abs(y - .34) * .28) * math.cos(a), y, (.31 - abs(y - .34) * .28) * math.sin(a)), '#ffffff', n=1, mat=GLOW) for i, (a, y) in enumerate([(i * 2.4, .15 + .5 * ((i * 5) % 13) / 13) for i in range(14)])]
m = Model('egg_c', ground=False, ao=0)
for a0 in (.6, 2.7, 4.8): m.tube([((.325 - abs(y - .36) * .3) * math.cos(a0 + d), y, (.325 - abs(y - .36) * .3) * math.sin(a0 + d)) for d, y in ((-.3, .32), (-.12, .44), (0, .33), (.16, .48), (.3, .38), (.45, .52))], .014, '#ffcf5a', n=5, mat=GLOW)
m = Model('egg_base', ground=False, ao=0); [m.ball((.07, .05, .02), (.28 * math.cos(a), .08, .28 * math.sin(a)), CREAM, n=1) for a in (0, 1, 2)]
m = Model('nest'); [m.ring(.44 - .03 * abs(i - 1), .09, (.01 * (i % 2), .08 + i * .1, 0), (WOOD, '#b98a52', STRAW)[i % 3], r=(90 + 4 * (-1) ** i, 0, 0), n=22, m=7) for i in range(3)]; m.cyl(.42, .14, (0, 0, 0), STRAW, n=20)
R = random.Random(3)
for i in range(26): a = R.uniform(0, 6.28); r = R.uniform(.36, .52); y = R.uniform(.06, .34); m.tube([(r * math.cos(a), y, r * math.sin(a)), ((r + .06) * math.cos(a + .6), y + R.uniform(-.03, .1), (r + .06) * math.sin(a + .6))], .016, R.choice((WOOD, STRAW, '#c99a5a')), n=4)
m = Model('shell'); m.ball((.2, .18, .2), (0, .03, 0), '#ffffff', cut=-.2)
m = Model('bowl'); m.lathe([(0, 0), (.2, .0), (.3, .18), (.27, .18), (.18, .06), (0, .06)], (0, 0, 0), '#5a9ae0', n=20, mat=SHINY); [m.ball((.1, .07, .08), (.12 * math.cos(i * 2.1), .17, .12 * math.sin(i * 2.1)), '#e8604a') for i in range(3)]; m.ball((.1, .08, .1), (0, .22, 0), '#f08a5a')
m = Model('fish', ground=False, ao=0); m.ball((.07, .1, .2), (0, 0, 0), '#6ac8f0'); m.ball((.02, .1, .08), (0, 0, -.22), '#4aa0d8')
m = Model('brazier'); [m.tube([(.3 * math.cos(a), 0, .3 * math.sin(a)), (.12 * math.cos(a), .5, .12 * math.sin(a))], .035, '#4a4456') for a in (.3, 2.4, 4.5)]; m.lathe([(0, .45), (.2, .47), (.34, .66), (.29, .66), (.17, .55), (0, .54)], (0, 0, 0), '#5a5266', n=18, mat=METAL); [m.ball(.09, (.14 * math.cos(i * 1.6), .63, .14 * math.sin(i * 1.6)), '#ff7a2a', mat=GLOW, lumps=.2) for i in range(4)]
m = Model('flame', ground=False, ao=0); m.ball((.14, .3, .14), (0, .22, 0), '#ff8a1e', mat=GLOW, joint=sway(5)); m.ball((.08, .18, .08), (0, .16, .05), '#ffe06a', mat=GLOW, joint=sway(5)); m.cyl(.1, .3, (0, .3, 0), '#ff8a1e', top=.003, n=8, bevel=0, mat=GLOW, joint=sway(6))
m = Model('puff', ground=False, ao=0); m.ball(.3, (0, 0, 0), '#ffffff', lumps=.15, mat=GLOW)
m = Model('heart', ground=False, ao=0); [m.ball((.17, .17, .1), (.12 * k, .08, 0), '#ff5a7a', mat=SHINY) for k in (-1, 1)]; m.poly([(-.27, .04), (-.2, -.1), (0, -.3), (.2, -.1), (.27, .04), (0, .1)], .14, (0, 0, 0), '#ff5a7a', bevel=.04, mat=SHINY)
# ---- places ----
m = Model('crag', ao=.9); [m.ball((r, h, r * .9), (x, h * .5, z), ('#4a3f5a', '#8a7a9a'), lumps=.28, seed=i) for i, (x, z, r, h) in enumerate(((0, 0, .9, 1.5), (.8, .1, .7, 1.0), (-.8, .15, .7, 1.15), (.2, .4, .6, .7)))]
m = Model('spike'); m.cyl(.24, 1.1, (0, 0, 0), ('#5a4c6c', '#a492b4'), top=.02, n=8); m.cyl(.14, .6, (.3, 0, .1), ('#5a4c6c', '#a492b4'), top=.02, n=7)
def crystal(n, c): m = Model(n); [m.cyl(.1 * k, .55 * k, (x, 0, z), c, top=.07 * k, n=6, bevel=0, r=(rx, 0, rz), mat=SHINY) or m.cyl(.07 * k, .14 * k, (x + math.sin(math.radians(-rz)) * .55 * k, .54 * k, z + math.sin(math.radians(rx)) * .55 * k), c, top=.002, n=6, bevel=0, r=(rx, 0, rz), mat=SHINY) for x, z, k, rx, rz in ((0, 0, 1.3, 0, 0), (.16, .04, .9, 6, -24), (-.17, .05, 1.0, 4, 22), (.03, .16, .7, 26, -4))]
crystal('crystal', '#7ae0ff'); crystal('ruby', '#ff7ac8')
m = Model('hill', ao=.3); m.ball((1, .5, 1), (0, 0, 0), ('#5f9e48', '#a4d86c'), n=3, lumps=.1, cut=0.0)
m = Model('mount', ao=.5); m.cyl(1, 1.5, (0, 0, 0), ('#5f7898', '#a8bccc'), top=.06, n=9, bevel=.02); m.cyl(.4, .6, (0, .93, 0), '#ffffff', top=.05, n=9, bevel=.02)
m = Model('falls', ao=.6); [m.ball((.7, 2.2, .6), (.95 * k, 1.1, 0), ('#5f7860', '#9ab08a'), lumps=.25, seed=3 + k) for k in (-1, 1)]; m.ball((1.3, .5, .6), (0, 3.0, -.15), ('#4f8a3f', '#9ad05a'), lumps=.2); m.box((.95, 3.0, .2), (0, 0, .3), ('#e8fbff', '#6ac8f0'), bevel=.06); [m.ball(.22, (-.4 + i * .2, .05, .5), '#ffffff', n=1, lumps=.1) for i in range(5)]
m = Model('temple', ao=.8); m.cyl(1.3, .2, (0, 0, 0), '#e8e0f4', n=24); [m.cyl(.13, 1.7, (1.0 * math.cos(a), .2, 1.0 * math.sin(a)), '#ffffff', n=12) for a in [i * math.tau / 6 for i in range(6)]]; m.cyl(1.3, .18, (0, 1.9, 0), '#e8e0f4', n=24); m.ball((1.1, .7, 1.1), (0, 2.05, 0), ('#5a9ae0', '#a8d8ff'), cut=0.0, mat=SHINY); m.ball(.14, (0, 2.8, 0), '#ffd24a', mat=GLOW)
m = Model('sign'); m.cyl(.05, .8, (0, 0, 0), WOOD, n=8); m.box((.9, .4, .08), (0, .6, .04), PALE, bevel=.04); m.ball((.12, .15, .04), (0, .8, .09), '#7ae0a0')
m = Model('coinpile'); [m.cyl(.14, .05, (.2 * math.cos(i * 2.4) * (i > 0), .04 * (i // 3), .2 * math.sin(i * 2.4) * (i > 0)), '#ffc62e', n=14, mat=METAL, bevel=.01) for i in range(9)]
def torch(m): m.cyl(.03, .6, (.42, .35, .2), WOOD, n=8, joint=HAND); m.ball((.08, .14, .08), (.42, 1.02, .2), '#ff9a2a', mat=GLOW, joint=HAND)
def tray(m): m.box((.5, .05, .34), (.2, .5, .36), WOOD, bevel=.02, joint=HAND); [m.ball((.07, .05, .1), (.1 + .12 * i, .58, .36), '#6ac8f0', joint=HAND) for i in range(3)]
human('keeper', '#8a5432', '#1c1210', '#5a8a4a', '#4a3f38', 'curly', hat='band', hatc='#ffd24a', hold=tray); human('warden', '#c98a5a', '#dcdcd6', '#a85a3a', '#4a3f50', hold=torch, beard='#dcdcd6', wide=1.12)
human('guest1', '#e8b48a', '#5a3018', '#ffc83a', '#4a5a80', hat='cap', hatc='#e8584a', tall=.82); human('guest2', '#f0c8a4', '#e0a848', '#7ab8e8', '#7ab8e8', 'tail', skirt=True); human('guest3', '#a8683e', '#1c1210', '#e87ab0', '#5a4a80', hat='straw')
save(HERE + '/../assets/models.bin')
