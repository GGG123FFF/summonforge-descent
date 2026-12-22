# One function per card. Run through scenes.py (shares its helpers).
def cellbox(sheet, c, r):
    if sheet == 'ax': return (132+348*c+14, (216, 636)[r]+12, 437+348*c-14, (540, 919)[r]-12)
    if sheet == 'hu': return ((115, 430, 753)[c]+12, (140, 482, 787, 1108)[r]+10, (412, 724, 1052)[c]-12, (372, 704, 1020, 1337)[r]-10)
    return ((118, 468, 816, 1164)[c]+14, (180, 583)[r]+12, (437, 782, 1133, 1495)[c]-14, (482, 859)[r]-12)
def rain(s, n, col, dx=-6, ln=18, a=90):
    lay = Image.new('RGBA', (W//2, H//2)); d = ImageDraw.Draw(lay)
    for _ in range(n): x, y = s.r.randrange(W//2), s.r.randrange(H//2); d.line([x, y, x+dx/2, y+ln/2], fill=col+(a,))
    s.im.alpha_composite(up(lay, 2)); return s
def meteor(s, x, y, k=1.0, rot=0, tail=(255, 120, 40)):
    im = slash('Fire Slash', 4); s.glow(x, y, int(70*k), tail, .8)
    return s.fx(load(FXD+'Grotto-escape-2-FX/sprites/fire-ball/_0001_Layer-2.png'), x, y, 3*k, rot, add=False)
def gf(name, i): return load(sorted(glob.glob(FXD+f'Grotto-escape-2-FX/sprites/{name}/*.png'))[i-1])
def expl(n, i): return load(glob.glob(FXD+f'Explosions pack/explosion-1-{n}/Sprites/*{n}{i}.png')[0] if n != 'g' else FXD+f'Explosions pack/explosion-1-g/Sprites/frame{i}.png')
def swirl(s, x, y):
    lay = Image.new('RGBA', (W//2, H//2)); d = ImageDraw.Draw(lay)
    for i in range(11):
        t = i/10; cy = y/2+66-t*128; rx = 10+t*56; ry = 4+t*12; a0 = s.r.randrange(360)
        for g in range(3): d.arc([x/2-rx+g*2+math.sin(i)*5, cy-ry+g, x/2+rx-g*2+math.sin(i)*5, cy+ry-g], a0+g*70, a0+g*70+s.r.randrange(80, 200), fill=((240, 242, 255), (190, 198, 236), (140, 146, 200))[g]+(225,), width=3-g if g < 2 else 1)
    s.glow(x, y, 120, (170, 180, 255), .5); s.im.alpha_composite(up(lay, 2)); return s
def forest_gold(): p = LEG+'/TinyRPG/Environments/parallax_forest_pack web/v1/layers/parallax-forest-'; s = Scene(11); [s.layer(p+f+'.png', 0, k=2) for f in ('back-trees', 'lights', 'middle-trees', 'front-trees')]; return s
def haunt(x=0):
    s = Scene(12).grad([(0, (28, 14, 60)), (.5, (96, 44, 120)), (.75, (190, 88, 120)), (1, (20, 10, 30))]); d = GE+'HauntedForest/Layers/'
    s.layer(d+'back.png', x, k=1.35, bottom=H); s.layer(d+'middle.png', x-60, k=1.35, bottom=H+6); return s
def marsh(): return crop(GE+'Junk Wastelands Files/preview.png', (130, 0, 346, 240))
def modular(): return crop(GE+'Modular-tileset/modular-tileset-PREVIEW-HD.png', (170, 0, 396, 251))
def under(): return crop(GE+'Day-Platformer/preview-day-platformer.png', (20, 90, 242, 336))
def hoardbg(): return crop(GE+'treasure-hoard-platform/PNG/treasure-hoard-background-preview.png', (110, 30, 299, 240))

# ---------- Ember ----------
@scene
def firebrand():
    s = lava(0).shade((30, 6, 24), .45); s.rays(150, 130, (255, 140, 50), 11, .3); s.fx(slash('Fire Slash', 5), 150, 150, 1.25, 0); meteor(s, 176, 150, 1.5, -20)
    s.unit('w_flamesorc', 78, 300, 150, row=1, col=1, rim=(255, 150, 60)); return s.motes(50, FIRE).vig()
@scene
def arcbolt(): return panel(M1, cellbox('mg', 3, 0)).vig(.3)
@scene
def drums():
    s = town(30, True).shade((60, 24, 10), .28); s.glow(144, 130, 190, (255, 150, 60), .75); s.rays(144, 130, (255, 200, 110), 14, .28)
    for r in (150, 118): s.circle(144, 140, r, (255, 214, 130), a=.35, marks=0, w=1)
    return s.bell(144, 66, 128).motes(24, GOLD).vig()
@scene
def flashfire():
    s = town(0).shade((90, 20, 10), .35); s.glow(190, 90, 230, (255, 90, 30), .95); s.rays(210, -20, (255, 150, 60), 12, .3)
    for x, y, k in ((206, 60, .8), (60, 96, .7), (262, 150, .6)): meteor(s, x, y, k, 235)
    s.glow(136, 226, 130, (255, 170, 70), .95); s.fx(load(FXD+'Ground Explosion/sprites/explosion-animation4.png'), 140, 196, 1.9); return s.motes(70, FIRE).vig()
@scene
def overload(): return art(GA+'warlock spell.webp')
@scene
def tb_dragonrite():
    s = canyon(20).shade((70, 14, 20), .25); s.glow(144, 210, 190, (255, 110, 40), .8); s.circle(144, 268, 128, (255, 200, 90), ry=36, marks=16)
    s.unit('fm_dragon', 144, 196, 176, rim=(255, 170, 80), shadow=False); s.unit('w_dragonpriest', 146, 286, 108, rim=(255, 220, 130)); return s.motes(46, FIRE).vig()
@scene
def tb_oath(): return panel(HU, cellbox('hu', 0, 3), hue=(255, 70, 46)).vig(.3)
@scene
def tr_dojo():
    s = modular(); s.grade(.75, 1.05, .8); s.shade((14, 16, 62), .52); s.glow(238, 54, 110, (200, 214, 255), .9); d = ImageDraw.Draw(s.im); d.ellipse([206, 22, 270, 86], fill=(236, 240, 255, 255)); d.ellipse([222, 38, 236, 50], fill=(206, 214, 240, 255)); d.ellipse([242, 56, 252, 64], fill=(206, 214, 240, 255))
    s.glow(66, 118, 46, (255, 170, 80), .8); s.glow(132, 118, 46, (255, 170, 80), .8); s.mist(292, 60, (150, 160, 220), .55); return s.motes(26, [(255, 180, 210), (255, 214, 230)], size=(2, 4)).vig()
@scene
def tr_ash():
    s = canyon(-60).grade(.45, 1.35, .85).shade((60, 20, 16), .12); s.glow(150, 130, 190, (255, 90, 30), .8); s.mist(60, 90, (60, 46, 50), .7); s.mist(290, 70, (90, 80, 84), .7); return s.motes(130, [(200, 190, 186), (150, 140, 140), (255, 150, 80)], a=(.3, .9)).vig()
@scene
def tr_rift(): return lava(0).motes(46, FIRE).vig(.4)
@scene
def tr_storm():
    s = town(80, False).shade((20, 30, 80), .35).ground((14, 18, 34), 276); s.glow(150, 40, 200, (120, 150, 255), .6); s.bolt(150, 0, 128, 280, w=5); s.bolt(236, 0, 262, 250, w=3, forks=2); s.bolt(36, 0, 52, 262, w=3, forks=1); s.glow(128, 278, 60, (170, 210, 255), .9); return rain(s, 60, (170, 200, 255)).vig()
@scene
def set_ambush():
    s = road(0).shade((10, 14, 30), .35); d = ImageDraw.Draw(s.im)
    for y in (206, 236): d.line([0, y, 96, y+12, 190, y+10, W, y-4], fill=(214, 220, 232, 255), width=2)
    for i in range(0, W, 22):
        for y in (206, 236): yy = int(np.interp(i, [0, 96, 190, W], [y, y+12, y+10, y-4])); d.line([i-4, yy-4, i+4, yy+4], fill=(240, 244, 250, 255), width=2); d.line([i-4, yy+4, i+4, yy-4], fill=(150, 160, 180, 255), width=2)
    s.unit('em_orcwar', 196, 262, 150, row=2, flip=True); d = ImageDraw.Draw(s.im); d.line([110, 214, 190, 226, 286, 204], fill=(226, 232, 244, 255), width=2); [d.line([x-4, y-4, x+4, y+4], fill=(255, 255, 255, 255), width=2) for x, y in ((130, 217), (154, 221), (178, 224), (202, 223), (226, 218), (250, 212), (272, 207))]; s.glow(190, 224, 60, (255, 90, 60), .7)
    s.unit('gl_robber', 66, 308, 116); return s.vig()
@scene
def set_mine():
    s = canyon(60).shade((14, 18, 56), .5); s.ground((30, 20, 40), 256); s.glow(144, 236, 130, (120, 190, 255), .95); s.circle(144, 262, 92, (150, 214, 255), ry=26); s.fx(gf('electro-shock', 5), 144, 200, 2.2)
    s.fx(pfx('nebula', 9), 144, 244, 1.0); s.bolt(144, 236, 40, 150, w=3, forks=1); s.bolt(144, 236, 250, 146, w=3, forks=1); return s.motes(26, [(200, 230, 255)]).vig()
@scene
def set_coil(): return panel(M1, cellbox('mg', 2, 1)).vig(.3)

# ---------- Grove ----------
@scene
def bloom(): return art(GA+'rogue landmark.webp')
@scene
def overgrow():
    s = road(30).shade((10, 50, 20), .2); s.glow(144, 176, 170, (120, 255, 110), .65); s.rays(144, 180, (170, 255, 130), 12, .22); s.unit('gv_oakwarden', 144, 304, 230, rim=(170, 255, 120)); return s.motes(70, GREEN).vig()
@scene
def wildgrowth():
    s = forest_gold(); s.glow(144, 120, 200, (150, 255, 110), .5); tr = load(GE+'HauntedForest/Layers/tree-2.png'); s.glow(144, 250, 120, (190, 255, 120), .6); s.fx(tr, 150, 196, 1.45)
    lay = random.Random(5); d = ImageDraw.Draw(s.im)
    for x0, y0 in ((60, 84), (100, 60), (150, 50), (196, 76), (232, 60), (258, 84), (32, 104), (170, 96), (120, 100)):
        for _ in range(30): x, y = x0+int(lay.gauss(0, 17))//2*2, y0+int(lay.gauss(0, 11))//2*2; c = lay.choice([(96, 190, 70), (70, 150, 60), (150, 226, 96), (200, 250, 130)]); q = lay.choice((4, 6)); d.rectangle([x, y, x+q, y+q-2], fill=c+(255,))
    return s.motes(40, GREEN).vig()
@scene
def tr_glade(): s = road(0).grade(1.25, 1.1, 1.5); s.glow(170, 60, 200, (200, 255, 130), .5); s.rays(190, -40, (230, 255, 170), 6, .3, a0=1.2, a1=2.2, w=.05); s.unit('fp_hart', 150, 288, 120); return s.motes(40, GREEN).vig(.35)
@scene
def tr_harvest():
    s = country(0); s.rays(40, -20, (255, 240, 180), 7, .2, a0=.4, a1=1.4, w=.05); items = [rav(c, r) for c, r in ((13, 27), (8, 27), (3, 36), (6, 36), (1, 27), (12, 27))]
    r = random.Random(3)
    for i, (x, y, k) in enumerate(((34, 268, 1.75), (82, 282, 1.75), (134, 272, 1.75), (188, 284, 1.75), (240, 270, 1.75), (110, 300, 1.75), (212, 304, 1.75), (54, 304, 1.75), (160, 302, 1.75))): s.fx(items[i % len(items)], x, y, k)
    return s.motes(16, GOLD).vig(.3)
@scene
def set_thorn():
    s = mistwood(40).shade((14, 40, 20), .35); r = random.Random(8); d = ImageDraw.Draw(s.im)
    for i in range(9):
        x, y, t = r.randrange(-10, W), H+6, -math.pi/2+r.uniform(-.5, .5); w = r.choice((8, 10, 12)); c = r.choice([(58, 40, 30), (74, 50, 34), (44, 60, 34)])
        for j in range(48):
            nx, ny = x+math.cos(t)*7, y+math.sin(t)*7; t += r.uniform(-.24, .24)+(.05 if x < W/2 else -.05); d.rectangle([nx-w/2, ny-w/2, nx+w/2, ny+w/2], fill=c+(255,)); d.rectangle([nx-w/2, ny-w/2, nx-w/2+2, ny], fill=tuple(min(255, q+36) for q in c)+(255,))
            if j % 4 == 0: q = r.choice((-1, 1)); d.polygon([(nx+q*w/2, ny-4), (nx+q*(w/2+12), ny-8), (nx+q*w/2, ny+4)], fill=(206, 214, 170, 255))
            x, y = nx, ny; w = max(4, w-.13)
    s.unit('em_orcwar', 146, 292, 128, row=2, shadow=False); r2 = random.Random(2); d = ImageDraw.Draw(s.im)
    for y in (206, 236, 266): d.line([72, y+14, 120, y, 170, y+8, 222, y-10], fill=(74, 50, 34, 255), width=8); d.line([72, y+11, 120, y-3, 170, y+5, 222, y-13], fill=(110, 80, 52, 255), width=2); [d.polygon([(x, y-2), (x+4, y-14), (x+8, y)], fill=(214, 220, 180, 255)) for x in range(84, 214, 26)]
    return s.vig()

# ---------- Dawn ----------
@scene
def sacredtext():
    s = castle(-60).shade((30, 20, 10), .2); s.glow(144, 170, 180, (255, 220, 130), .9); s.rays(144, 214, (255, 236, 160), 9, .4, a0=math.pi*1.1, a1=math.pi*1.9, w=.08); im = load(glob.glob('/tmp/claude-0/sfpacks/craftpix-net-809047*/PNG/Open_book.png')[0]); s.fx(BOOK(im), 144, 240, 1); return s.motes(50, GOLD).vig()
def BOOK(im): w, h = im.width//4, im.height//3; q = im.crop((w*3, h*2, w*4, h*3)); q = q.crop(q.getbbox()); k = 184/q.width; return inked(q.resize((184, round(q.height*k)), Image.NEAREST))
def inked(im):
    d = ImageDraw.Draw(im); w, h = im.size
    for x0 in (.1, .57):
        for i in range(8): d.rectangle([int(w*x0), int(h*(.16+i*.085)), int(w*(x0+(.33 if i % 3 != 2 else .2))), int(h*(.16+i*.085))+2], fill=(150, 104, 58, 255))
    d.rectangle([int(w*.1), int(h*.15), int(w*.1)+13, int(h*.15)+13], fill=(196, 60, 44, 255)); return im
@scene
def tr_hallow():
    s = castle(0); s.grade(1, 1.05, 1.25); s.glow(170, 130, 180, (255, 236, 180), .7); s.rays(168, 90, (255, 244, 200), 8, .3, a0=.9, a1=2.4, w=.09); return s.motes(46, GOLD).vig(.4)
@scene
def tr_lantern():
    s = town(200).shade((30, 20, 50), .15)
    r = random.Random(4)
    for x, y, k in ((60, 74, 1.5), (144, 40, 2), (226, 86, 1.5), (100, 140, 1), (190, 150, 1), (34, 158, 1), (258, 176, 1)):
        s.glow(x, y, int(44*k), (255, 176, 80), .95); d = ImageDraw.Draw(s.im); w, h = int(12*k), int(16*k); d.rectangle([x-w+4, y-h, x+w-4, y+h], fill=(226, 92, 44, 255)); d.rectangle([x-w, y-h+6, x+w, y+h-6], fill=(244, 128, 56, 255)); d.rectangle([x-w//2, y-h+6, x+w//2, y+h-6], fill=(255, 214, 120, 255)); d.rectangle([x-w//2, y-h-4, x+w//2, y-h], fill=(80, 40, 30, 255)); d.rectangle([x-w//2, y+h, x+w//2, y+h+3], fill=(80, 40, 30, 255)); d.line([x, y+h+3, x, y+h+12], fill=(255, 200, 90, 255), width=2)
    return s.motes(20, GOLD).vig()
@scene
def tr_clear():
    s = grassy(0); s.glow(66, 54, 150, (255, 246, 200), .95); d = ImageDraw.Draw(s.im); d.ellipse([40, 28, 92, 80], fill=(255, 250, 214, 255)); return s.rays(66, 54, (255, 250, 210), 12, .22).vig(.25)
@scene
def tr_workshop():
    s = castle(-220).shade((40, 20, 10), .35); s.glow(214, 180, 150, (255, 130, 40), .95); d = ImageDraw.Draw(s.im); d.rectangle([164, 120, 276, 262], fill=(66, 56, 60, 255)); d.rectangle([164, 120, 276, 126], fill=(104, 92, 94, 255))
    for y in range(136, 262, 16):
        for x in range(164+(8 if (y//16) % 2 else 0), 276, 24): d.rectangle([x, y, x+1, y+15], fill=(46, 38, 42, 255))
        d.rectangle([164, y, 276, y+1], fill=(46, 38, 42, 255))
    d.rectangle([188, 176, 252, 262], fill=(20, 8, 8, 255)); s.glow(220, 236, 70, (255, 160, 60), 1); s.fx(pfx('brightfire', 12), 220, 214, 1.5); s.fx(pfx('fire', 12), 204, 224, 1.2); s.fx(pfx('fire', 20), 238, 224, 1.2)
    s.ground((34, 26, 28), 268, 2); s.unit('fp_smith', 92, 300, 150, row=1, col=1, rim=(255, 160, 80)); s.fx(rav(12, 7), 156, 278, 2.4); return s.motes(40, FIRE, y0=100).vig()
@scene
def set_ward():
    s = castle(-20).shade((14, 30, 60), .35); s.glow(120, 190, 150, (120, 214, 255), .8); s.unit('dawn_oracle' if False else 'dw_archmage', 112, 292, 150, rim=(200, 240, 255)); s.circle(196, 190, 70, (170, 232, 255), ry=108, marks=16, w=3)
    m = Image.new('RGBA', (W, H)); ImageDraw.Draw(m).ellipse([132, 88, 260, 292], fill=(150, 220, 255, 70)); s.im.alpha_composite(m); s.fx(slash('Poisonous Slashes', 10), 246, 130, .5, 40); s.bolt(286, 40, 226, 150, (200, 130, 255), 3, forks=1); s.bolt(226, 150, 286, 236, (150, 220, 255), 3, forks=1); return s.motes(26, SNOW).vig()
@scene
def set_aegis():
    s = castle(10).grade(1, 1, 1.1).shade((60, 40, 10), .2); s.glow(144, 190, 180, (255, 220, 120), .95); s.rays(144, 170, (255, 240, 180), 16, .3); s.unit('w_halo', 144, 296, 180, rim=(255, 240, 170)); m = Image.new('RGBA', (W//2, H//2)); d = ImageDraw.Draw(m); d.ellipse([20, 34, 124, 154], fill=(255, 226, 130, 46), outline=(255, 244, 190, 230), width=2); d.arc([26, 40, 118, 148], 190, 250, fill=(255, 255, 255, 230), width=2); s.im.alpha_composite(up(m, 2)); return s.motes(34, GOLD).vig()

# ---------- Gloom ----------
@scene
def miasma(): return art(GA+'rogue spell.webp')
@scene
def rites(): return panel(SK, cellbox('ax', 0, 1)).vig(.3)
@scene
def sg_mist(): return panel(HU, cellbox('hu', 2, 3)).vig(.3)
@scene
def tb_riptide(): return panel(HU, cellbox('hu', 2, 2), dx=-34).vig(.3)
@scene
def siphon(): return panel(HU, cellbox('hu', 1, 1), hue=(255, 60, 70)).vig(.3)
@scene
def snare():
    s = haunt(0).shade((20, 6, 50), .4); s.glow(144, 150, 160, (170, 110, 255), .85); s.unit('fm_ghost', 144, 214, 140, rim=(220, 190, 255), shadow=False); s.circle(144, 262, 110, VIO[0], ry=32, marks=16)
    lay = Image.new('RGBA', (W//2, H//2)); d = ImageDraw.Draw(lay)
    for a, b in (((8, 24), (62, 70)), ((136, 24), (82, 70)), ((8, 128), (62, 92)), ((136, 128), (82, 92))):
        n = 9
        for i in range(n): x, y = a[0]+(b[0]-a[0])*i/n, a[1]+(b[1]-a[1])*i/n; d.ellipse([x-4, y-3, x+4, y+3] if i % 2 else [x-3, y-4, x+3, y+4], outline=(206, 190, 236, 255), width=1)
    s.im.alpha_composite(up(lay, 2)); return s.motes(40, VIO).vig()
@scene
def tb_blizzard():
    s = glacial(0).shade((40, 70, 140), .3); s.fx(slash('Water Slash', 5), 176, 150, 1.4, 200, hue=(170, 220, 255), a=.7); s.fx(slash('Water Slash', 4), 100, 190, 1.2, 20, hue=(200, 235, 255), a=.75); s.mist(250, 110, (226, 240, 255), .9)
    s.unit('tb_enchantress', 144, 292, 158, rim=(220, 244, 255)); return rain(s, 90, (255, 255, 255), -22, 10, 190).motes(120, SNOW).vig()
@scene
def tb_maelstrom():
    s = dusk_blue(0).shade((30, 20, 60), .35); s.glow(144, 170, 150, (200, 190, 255), .6)
    for x, y, r, u in ((58, 90, 40, 'em_orcwar'), (236, 78, -50, 'dawn_blade'), (222, 214, 120, 'sk_duelist'), (70, 230, -110, 'fm_goblin')): s.unit(u, x, y+44, 84, row=2, rot=r)
    swirl(s, 144, 170)
    return s.motes(50, [(226, 226, 255), (170, 170, 220)]).vig()
@scene
def tb_rallydead():
    s = graveyard(); s.glow(144, 250, 210, (90, 255, 150), .6); [s.grave(*g) for g in ((40, 268, 1.2), (246, 270, 1.3), (104, 256, .9, True), (190, 258, .9, True))]; s.mist(270, 70, (110, 220, 150), .5)
    for u, x, h in (('c_bonewar', 72, 128), ('c_bonespear', 220, 132), ('ud_king', 146, 164)): s.unit(u, x, 302, h, rim=(120, 255, 170))
    s.mist(306, 40, (120, 230, 160), .7); return s.motes(40, GREEN).vig()
@scene
def tb_tides():
    s = dusk_blue(40).shade((16, 18, 66), .4); s.glow(144, 110, 150, (220, 230, 255), .85); d = ImageDraw.Draw(s.im); d.ellipse([98, 62, 190, 154], fill=(238, 242, 255, 255)); d.ellipse([118, 84, 134, 98], fill=(212, 220, 244, 255)); d.ellipse([150, 112, 172, 130], fill=(212, 220, 244, 255))
    s.ground((16, 18, 40), 270, 3); s.unit('c_monk', 144, 286, 142, rim=(190, 206, 255)); s.circle(144, 286, 92, (170, 190, 255), ry=20, a=.6); return s.motes(30, [(220, 230, 255), (255, 200, 226)]).vig()
@scene
def tr_frozen():
    s = glacial(30); s.mist(280, 90, (240, 248, 255), .9); return s.motes(90, SNOW).vig(.3)
@scene
def tr_boneyard():
    s = haunt(-120).shade((14, 10, 34), .25); s.ground((18, 14, 30), 262); [s.grave(*g) for g in ((52, 290, 1.5), (144, 276, 1.2, True), (232, 294, 1.6), (104, 264, .9), (190, 262, .9))]
    for x, y in ((92, 302), (178, 304)): s.fx(rav(1, 14), x, y, 1.5)
    s.mist(296, 50, (170, 150, 220), .6); return s.vig()
@scene
def tr_marsh():
    s = marsh(); s.mist(250, 110, (140, 230, 90), .55); return s.motes(44, GREEN).vig(.45)
@scene
def set_grave():
    s = graveyard(); s.glow(144, 270, 150, (120, 255, 120), .7); [s.grave(*g) for g in ((52, 272, 1.4), (236, 274, 1.4), (144, 260, 1.7, True))]
    s.unit('fm_zombie', 144, 352, 150, row=1, rim=(130, 240, 120), shadow=False); s.ground((14, 20, 22), 296); s.mist(300, 50, (120, 230, 120), .7); return s.motes(30, GREEN).vig()
@scene
def set_vanish():
    s = road(60).shade((26, 14, 60), .5); s.glow(144, 200, 150, (190, 160, 255), .7); s.unit('sg_smokewalker', 144, 290, 150, sil=(24, 14, 44), a=.75); r = random.Random(6); lay = Image.new('RGBA', (W//4, H//4)); d = ImageDraw.Draw(lay)
    for i in range(46): t = r.uniform(0, 6.3); q = r.uniform(12, 26); x, y = 36+math.cos(t)*q, 52+math.sin(t)*q*.95; z = r.uniform(4, 9); c = r.choice([(216, 206, 240), (180, 166, 216), (146, 130, 190)]); d.ellipse([x-z, y-z, x+z, y+z], fill=c+(255,))
    lay.putalpha(lay.getchannel('A').point(lambda v: v*225//255)); s.im.alpha_composite(up(lay, 4)); s.unit('sg_smokewalker', 144, 286, 128, sil=(30, 18, 54), a=.55, shadow=False); return s.motes(26, VIO).vig()
@scene
def set_seal(): return panel(M1, cellbox('mg', 0, 1), hue=(176, 110, 255)).vig(.3)

# ---------- Burrowkin ----------
@scene
def acornvolley():
    s = road(90); s.rays(280, 20, (255, 230, 150), 8, .25, a0=2.2, a1=3.4)
    for x, y, k, r in ((222, 60, 4, 20), (150, 92, 5, -30), (232, 146, 5, 60), (84, 60, 4, 100), (118, 172, 6, 10), (196, 214, 6, -50), (50, 130, 4, 40)):
        t = Image.new('RGBA', (W, H)); ImageDraw.Draw(t).line([x+60, y-44, x+8, y-6], fill=(255, 240, 190, 110), width=k+2); s.im.alpha_composite(t); s.fx(acorn(k, r), x, y)
    s.unit('an_rabbit', 60, 306, 112); return s.vig()
@scene
def callwarren():
    s = under(); s.glow(150, 230, 120, (255, 200, 120), .4)
    for x, y, h, f in ((66, 262, 78, 0), (128, 268, 88, 0), (196, 264, 80, 1), (244, 268, 72, 1)): s.unit('critter', x, y, h, flip=bool(f))
    return s.motes(14, GOLD).vig(.4)
@scene
def forage():
    s = mistwood(0).grade(1.2, 1, 1.05); s.ground((40, 66, 34), 250, 4); s.unit('an_raccoon' if False else 'rt_white', 70, 296, 120)
    for (c, r), x, y in (((0, 27), 150, 274), ((8, 15), 190, 256), ((9, 27), 226, 278), ((4, 27), 262, 260), ((10, 15), 180, 300), ((12, 27), 246, 304), ((7, 15), 134, 302)): s.fx(rav(c, r), x, y, 1.6)
    s.rays(40, -30, (240, 255, 200), 6, .25, a0=.6, a1=1.6, w=.05); return s.motes(20, GREEN).vig(.35)
@scene
def hoard():
    s = hoardbg(); s.glow(144, 210, 170, (255, 210, 90), .6); s.unit('critter', 210, 222, 96, rim=(255, 230, 130)); s.fx(rav(5, 0), 92, 228, 3.4); r = random.Random(9)
    for i in range(16): s.fx(rav(r.choice((0, 2, 6)), 8), r.randrange(20, 270), r.randrange(252, 310), 1.2)
    return s.motes(46, GOLD).vig()
@scene
def stickyfingers():
    s = town(120).shade((20, 20, 60), .2); s.glow(150, 210, 130, (255, 206, 110), .5); s.unit('an_raccoon', 144, 304, 176, row=1, col=1, rim=(255, 220, 140))
    for x, y in ((232, 120), (60, 128), (250, 190), (40, 200), (214, 70), (92, 74)): s.fx(rav(2, 8), x, y, 1.5)
    return s.motes(24, GOLD).vig()
@scene
def tb_callwild():
    s = dusk_red(0); s.ground((26, 14, 34), 262); s.unit('fp_alpha', 98, 250, 92, flip=True, rim=(255, 190, 130)); s.unit('fp_bear', 224, 284, 118, flip=True, rim=(255, 190, 130)); s.unit('dw_lion', 142, 304, 116, rim=(255, 214, 150)); return s.motes(24, FIRE).vig()
@scene
def tr_warren():
    s = under(); s.unit('critter', 60, 262, 74); s.unit('rt_white', 132, 264, 82); s.unit('critter', 214, 262, 74, flip=True)
    for x in (96, 176): s.glow(x, 196, 44, (255, 190, 90), .8)
    return s.vig(.35)
@scene
def set_pit():
    s = road(20).shade((16, 20, 20), .15); s.ground((52, 40, 30), 214, 4); d = ImageDraw.Draw(s.im)
    d.polygon([(52, 226), (236, 226), (214, H), (74, H)], fill=(10, 8, 12, 255)); [d.polygon([(x, H), (x+8, 276+(x % 3)*6), (x+16, H)], fill=(170, 160, 140, 255)) for x in range(78, 206, 20)]
    for x, r in ((44, 14), (250, -16), (100, -30), (196, 28)): d.line([x-34, 220+r//2, x+34, 224-r//2], fill=(116, 80, 48, 255), width=6); d.line([x-34, 218+r//2, x+34, 222-r//2], fill=(160, 116, 70, 255), width=2)
    s.unit('em_orcwar', 146, 276, 112, row=2, rot=24); return s.vig()

# ---------- full-art unit ----------
@scene
def dh_mimic():
    s = hoardbg().shade((20, 6, 30), .4); s.glow(144, 190, 180, (255, 190, 80), .8); d = ImageDraw.Draw(s.im); W1, W2, W3, G1, G2, DK = (92, 52, 28), (138, 82, 42), (66, 36, 22), (214, 160, 62), (255, 220, 128), (24, 10, 16)
    d.ellipse([44, 262, 246, 296], fill=(10, 4, 10, 255))
    d.rectangle([56, 196, 232, 280], fill=W1); [d.rectangle([56, y, 232, y+3], fill=W3) for y in (216, 238, 260)]; d.rectangle([56, 196, 232, 200], fill=W2)          # box
    for x in (56, 136, 218): d.rectangle([x, 196, x+14, 280], fill=G1); d.rectangle([x, 196, x+3, 280], fill=G2)
    d.polygon([(60, 196), (44, 96), (244, 96), (228, 196)], fill=DK)                                                                                                 # mouth
    d.polygon([(72, 196), (84, 150), (204, 150), (216, 196)], fill=(74, 14, 30))
    for i, x in enumerate(range(62, 226, 18)): h = 26 if i % 2 else 36; d.polygon([(x, 198), (x+9, 198-h), (x+18, 198)], fill=(244, 236, 206)); d.polygon([(x+11, 198), (x+9, 198-h), (x+18, 198)], fill=(196, 178, 140))
    d.polygon([(44, 100), (52, 44), (96, 24), (192, 24), (236, 44), (244, 100)], fill=W2); d.polygon([(44, 100), (244, 100), (241, 84), (47, 84)], fill=W1); [d.line([52, y, 236, y], fill=W3, width=2) for y in (48, 66)]                # lid
    for x in (52, 136, 220): d.rectangle([x, 26 if x == 136 else 44, x+14, 100], fill=G1); d.rectangle([x, 26 if x == 136 else 44, x+3, 100], fill=G2)
    for i, x in enumerate(range(54, 234, 20)): h = 34 if i % 2 else 24; d.polygon([(x, 98), (x+10, 98+h), (x+20, 98)], fill=(250, 242, 214)); d.polygon([(x+12, 98), (x+10, 98+h), (x+20, 98)], fill=(200, 184, 146))
    d.polygon([(118, 190), (132, 168), (166, 168), (176, 192), (188, 232), (176, 262), (156, 256), (160, 228), (146, 204)], fill=(206, 62, 86)); d.line([150, 176, 170, 222, 168, 252], fill=(150, 34, 60), width=3)       # tongue
    for x in (98, 176): s.glow(x+8, 72, 30, (255, 80, 60), 1); d = ImageDraw.Draw(s.im); d.ellipse([x-6, 56, x+24, 86], fill=(255, 226, 120)); d.ellipse([x+4, 60, x+14, 82], fill=(130, 14, 20)); d.rectangle([x+7, 64, x+10, 78], fill=(20, 4, 8))
    r = random.Random(4)
    for i in range(12): s.fx(rav(r.choice((0, 2)), 8), r.choice((r.randrange(14, 60), r.randrange(232, 276))), r.randrange(262, 304), 1.3)
    return s.motes(36, GOLD).vig()

# ---------- The Valley (v84): crops, spells and the Harvest King ----------
def field(icon, big=6.2, seed=3, sky=0):
    s = country(sky); s.glow(144, 130, 170, (255, 244, 190), .55); s.ground((92, 58, 36), 232, 3); d = ImageDraw.Draw(s.im)
    for y, h in ((244, 12), (268, 14), (296, 18)): d.rectangle([0, y, W, y+h], fill=(70, 42, 28, 255)); d.rectangle([0, y, W, y+2], fill=(116, 76, 46, 255))
    for y, k, n, o in ((238, 1.1, 8, 0), (262, 1.35, 7, 14), (290, 1.7, 6, 4)):
        for i in range(n): s.fx(icon, int((i+.5)*W/n)+o-6, y, k)
    s.glow(144, 126, 110, (255, 236, 170), .8); s.fx(solid(up(icon, big), (40, 26, 20)), 144, 130, 1.0); return s.fx(icon, 144, 124, big*.96)
def stalk(cells):   # a few icons as one bunch
    im = Image.new('RGBA', (64, 64)); [im.alpha_composite(rav(c, r), (x, y)) for (c, r), x, y in cells]; return im.crop(im.getbbox())
@scene
def v_parsnip(): return field(rav(10, 35)).motes(14, GOLD).vig(.3)
@scene
def v_cauli():
    im = Image.new('RGBA', (32, 32)); d = ImageDraw.Draw(im); g, gl, w1, w2, w3, k = (58, 120, 58), (104, 176, 82), (250, 244, 220), (222, 208, 170), (184, 164, 124), (38, 48, 34)
    d.ellipse([3, 9, 28, 29], fill=k); d.ellipse([4, 10, 27, 28], fill=g); [d.ellipse(b, fill=gl) for b in ((4, 13, 11, 26), (20, 13, 27, 26), (9, 20, 22, 28))]; d.ellipse([7, 4, 24, 21], fill=k)
    for x, y, r, c in ((12, 9, 4, w1), (18, 9, 4, w1), (10, 14, 4, w2), (15, 13, 5, w1), (20, 14, 4, w2), (13, 17, 3, w3), (18, 17, 3, w3)): d.ellipse([x-r, y-r, x+r, y+r], fill=c)
    return field(im, sky=-20).motes(14, GOLD).vig(.3)
@scene
def v_melon(): return field(rav(12, 27), sky=12).motes(14, GOLD).vig(.3)
@scene
def v_pumpkin(): return field(rav(13, 27), sky=-30).grade(1.05, 1, .98).motes(14, GOLD).vig(.3)
@scene
def v_ancient():
    s = haunt(20).shade((20, 14, 50), .3); s.ground((40, 28, 44), 240, 3); im = rav(4, 35); f = rav(5, 35)
    for x, y, k in ((40, 262, 1.6), (100, 282, 1.8), (190, 280, 1.8), (250, 262, 1.6)): s.glow(x, y, 34, (110, 255, 214), .7); s.fx(f, x, y, k)
    s.glow(144, 140, 150, (110, 255, 214), .95); s.rays(144, 140, (170, 255, 230), 12, .28); return s.fx(f, 144, 136, 6).motes(36, [(170, 255, 230)]).vig()
@scene
def v_starfruit():
    s = dusk_red(10); s.ground((60, 32, 44), 246, 3); st = rav(11, 0)
    for x, y, k in ((38, 268, 1.3), (92, 286, 1.5), (196, 284, 1.5), (250, 268, 1.3)): s.fx(st, x, y, k)
    s.glow(144, 134, 150, (255, 220, 110), 1); s.rays(144, 134, (255, 240, 160), 14, .3); return s.fx(st, 144, 134, 5.6).motes(40, GOLD).vig()
@scene
def v_warp():
    s = mistwood(-40).shade((20, 40, 80), .3); s.ground((30, 50, 40), 262, 4); s.glow(144, 180, 150, (130, 220, 255), .85); d = ImageDraw.Draw(s.im); c1, c2, c3 = (88, 96, 112), (122, 132, 150), (56, 62, 76)
    d.polygon([(100, 276), (106, 120), (124, 88), (166, 84), (184, 116), (190, 276)], fill=c1); d.polygon([(100, 276), (106, 120), (124, 88), (132, 88), (116, 124), (112, 276)], fill=c2); d.polygon([(176, 112), (184, 116), (190, 276), (174, 276)], fill=c3)
    s.circle(144, 170, 58, (150, 236, 255), a=1, marks=12, w=2); s.circle(144, 284, 110, (150, 236, 255), ry=24, a=.7); return s.motes(40, [(190, 240, 255)]).vig()
@scene
def v_bouquet():
    s = country(-40); s.glow(144, 150, 180, (255, 214, 230), .7); r = random.Random(4); d = ImageDraw.Draw(s.im)
    for i in range(13): x = 144+int(r.gauss(0, 34)); d.line([144, 268, x, 130+r.randrange(60)], fill=(58, 128, 60), width=5)
    for x, y, q, c in [(144+int(r.gauss(0, 52)), 130+int(r.gauss(0, 30)), r.choice((14, 17, 20)), r.choice([(236, 86, 110), (250, 190, 90), (190, 120, 230), (250, 246, 240), (255, 140, 170)])) for _ in range(24)]:
        for t in range(6): a = t*math.pi/3; px, py = x+math.cos(a)*q*.62, y+math.sin(a)*q*.62; d.ellipse([px-q*.46, py-q*.46, px+q*.46, py+q*.46], fill=c, outline=tuple(v*6//10 for v in c))
        d.ellipse([x-q*.34, y-q*.34, x+q*.34, y+q*.34], fill=(255, 226, 120), outline=(150, 100, 30))
    d.polygon([(92, 206), (196, 206), (162, 306), (126, 306)], fill=(222, 196, 150)); d.polygon([(92, 206), (128, 206), (140, 306), (126, 306)], fill=(246, 226, 186)); d.rectangle([116, 238, 172, 252], fill=(214, 66, 84)); d.polygon([(144, 244), (112, 226), (112, 264)], fill=(236, 92, 108)); d.polygon([(144, 244), (176, 226), (176, 264)], fill=(190, 48, 70))
    return s.motes(24, [(255, 214, 230), (255, 255, 255)]).vig(.3)
@scene
def v_cherry():
    s = canyon(30).shade((60, 10, 10), .25); s.glow(150, 170, 170, (255, 140, 60), .95); s.rays(150, 170, (255, 200, 110), 13, .3); s.fx(load(FXD+'Ground Explosion/sprites/explosion-animation4.png'), 200, 210, 1.3, a=.85); s.fx(rav(11, 47), 130, 170, 6); return s.motes(60, FIRE).vig()
@scene
def v_bundle():
    s = under(); s = country(-10); s.glow(144, 200, 160, (255, 230, 150), .7); d = ImageDraw.Draw(s.im); items = [(13, 27), (8, 27), (15, 27), (10, 27), (0, 27), (12, 27), (6, 35), (10, 35)]
    for (c, r0), x, y, k in zip([*items], (74, 112, 150, 188, 214, 96, 168, 136), (186, 164, 154, 164, 188, 190, 190, 182), (2.3,)*8): s.fx(rav(c, r0), x, y, k)
    d = ImageDraw.Draw(s.im); d.polygon([(44, 204), (244, 204), (222, 292), (66, 292)], fill=(150, 100, 54))
    for y in range(204, 292, 12):
        t = (y-204)/88; x0, x1 = 44+22*t, 244-22*t
        for i, x in enumerate(np.arange(x0, x1-6, 16)): d.rectangle([x, y, min(x+13, x1), y+9], fill=((188, 134, 76) if (i+y//12) % 2 else (124, 80, 42)))
    d.rectangle([38, 198, 250, 210], fill=(206, 152, 90)); d.rectangle([38, 198, 250, 201], fill=(236, 190, 122)); return s.motes(26, GOLD).vig(.3)
@scene
def v_stardrop():
    s = dusk_blue(60).shade((30, 14, 70), .35); s.glow(144, 160, 170, (255, 190, 240), 1); s.rays(144, 160, (255, 224, 250), 16, .3); d = ImageDraw.Draw(s.im)
    k, c1, c2, c3 = (74, 30, 70), (236, 130, 200), (255, 190, 226), (180, 80, 160); d.ellipse([84, 140, 204, 252], fill=k); d.ellipse([104, 76, 184, 190], fill=k); d.ellipse([90, 146, 198, 246], fill=c1); d.ellipse([110, 82, 178, 186], fill=c1); d.ellipse([150, 170, 196, 240], fill=c3); d.ellipse([112, 96, 146, 170], fill=c2); d.ellipse([102, 164, 140, 214], fill=c2)
    d.rectangle([140, 56, 148, 88], fill=(96, 62, 36)); d.polygon([(148, 70), (190, 52), (176, 84)], fill=(96, 190, 96)); s.fx(rav(11, 0), 150, 176, 2); return s.motes(60, [(255, 230, 250), (255, 240, 170)]).vig()
@scene
def v_flower():
    s = country(6).shade((40, 20, 60), .12); d = ImageDraw.Draw(s.im); r = random.Random(2)
    for y in (52, 92):
        pts = [(x, y+int(18*math.sin(math.pi*x/W))) for x in range(0, W+1, 12)]; d.line(pts, fill=(90, 60, 40), width=2)
        for i, (x, yy) in enumerate(pts[1::2]): c = [(236, 86, 110), (250, 200, 90), (120, 190, 240), (150, 210, 110)][i % 4]; d.polygon([(x-8, yy), (x+8, yy), (x, yy+18)], fill=c)
    s.ground((90, 150, 70), 246, 3); d = ImageDraw.Draw(s.im)
    for _ in range(70): x, y = r.randrange(W), r.randrange(256, H); d.rectangle([x, y, x+3, y+3], fill=r.choice([(255, 220, 230), (255, 230, 120), (250, 250, 250), (230, 120, 160)]))
    for u, x, h, f in (('v_emily', 92, 128, 0), ('v_alex', 150, 122, 1), ('v_haley', 214, 122, 1), ('v_pam', 40, 116, 0)): s.unit(u, x, 296 if h > 120 else 284, h, flip=bool(f))
    return s.motes(50, [(255, 210, 226), (255, 240, 200)]).vig(.25)
@scene
def bs_harvest():
    s = dusk_red(-30); s.ground((74, 44, 30), 250, 3); d = ImageDraw.Draw(s.im); r = random.Random(7); s.glow(144, 120, 170, (255, 170, 80), .9); d = ImageDraw.Draw(s.im)
    for x in range(-4, W, 9): h = r.randrange(50, 96); c = r.choice([(206, 150, 60), (180, 120, 44), (230, 180, 84)]); d.line([x, H, x+r.randrange(-6, 7), H-h], fill=c, width=3); d.ellipse([x-3, H-h-12, x+5, H-h+4], fill=c)
    d.rectangle([138, 120, 150, 310], fill=(80, 50, 30)); d.rectangle([40, 156, 248, 166], fill=(80, 50, 30))
    d.polygon([(76, 150), (212, 150), (226, 290), (62, 290)], fill=(84, 40, 34)); d.polygon([(76, 150), (112, 150), (100, 290), (62, 290)], fill=(120, 60, 46)); d.polygon([(40, 146), (84, 146), (84, 182), (30, 190)], fill=(110, 52, 40)); d.polygon([(248, 146), (204, 146), (204, 182), (258, 190)], fill=(70, 32, 30)); d.rectangle([118, 226, 172, 236], fill=(214, 160, 62))
    for x0, q in ((28, -1), (260, 1)): [d.line([x0, 180, x0+q*r.randrange(4, 22), 180+r.randrange(-24, 26)], fill=(226, 184, 92), width=3) for _ in range(9)]
    k = (60, 26, 12); d.ellipse([78, 44, 210, 156], fill=k)
    for b, c in (((82, 48, 206, 152), (214, 100, 28)), ((96, 48, 192, 152), (238, 130, 40)), ((118, 48, 170, 152), (252, 160, 62))): d.ellipse(b, fill=c)
    for q in ((104, 86, 132, 78, 136, 104, 110, 108), (184, 86, 156, 78, 152, 104, 178, 108)): d.polygon(list(q), fill=k); 
    d.polygon([(100, 122), (118, 116), (126, 126), (138, 116), (150, 126), (162, 116), (170, 124), (188, 122), (172, 142), (144, 148), (116, 142)], fill=k)
    for x in (120, 168): s.glow(x, 96, 26, (255, 210, 90), 1)
    d = ImageDraw.Draw(s.im); d.polygon([(114, 100), (128, 88), (130, 102)], fill=(255, 230, 120)); d.polygon([(174, 100), (160, 88), (158, 102)], fill=(255, 230, 120)); d.polygon([(116, 126), (144, 142), (172, 126), (144, 134)], fill=(255, 200, 80))
    g, gl = (214, 160, 62), (255, 222, 130); d.polygon([(94, 58), (86, 14), (112, 36), (128, 6), (144, 32), (160, 6), (176, 36), (202, 14), (194, 58)], fill=k); d.polygon([(98, 54), (92, 24), (114, 42), (128, 16), (144, 40), (160, 16), (174, 42), (196, 24), (190, 54)], fill=g); d.rectangle([98, 46, 190, 56], fill=gl)
    for x, c in ((112, (210, 50, 70)), (144, (80, 170, 230)), (176, (90, 200, 110))): d.ellipse([x-5, 46, x+5, 56], fill=c)
    return s.motes(50, GOLD).vig()
