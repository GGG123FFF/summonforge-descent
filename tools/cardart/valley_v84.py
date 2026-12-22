#!/usr/bin/env python3
# v84: the Valley faction gets its own people. The old pictures and names belonged to another farming game; these are Descent's
# villagers and folk made up for Summonforge. Ids, stats and rules stay.
# Usage: valley_v84.py <chars dir> <packs dir> <art_in dir> <out dir>   (writes units/, portraits/, valley.json)
import sys, os, glob, json
CH, PK, AI, ROOT = sys.argv[1:5]; sys.argv = [sys.argv[0], CH, PK, ROOT+'/vunits', ROOT+'/valley.json']
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'units_v83.py')).read().split("JOBS = {")[0]; exec(src)
os.makedirs(ROOT+'/portraits', exist_ok=True)
def ch1(p, h=138): return ch(sorted(d for d in os.listdir(CH) if d.startswith(p))[0], h)
def cz(n, h=112): f = glob.glob(f'{AI}/cozy/{n}/**/east.png', recursive=True)[0]; return still(Image.open(f).convert('RGBA'), h)
def slime(c, h=78):
    im = Image.open(glob.glob(f'{AI}/slimes/Slime_Medium_{c}.png')[0]).convert('RGBA'); w = 32; n = im.width//w; fr = [im.crop((i*w, 0, i*w+w, 32)) for i in range(n)]; fr = [f for f in fr if box(f)][:3] or [im]
    k = round(h/(box(fr[0])[3]-box(fr[0])[1])); up = [f.resize((f.width*k, f.height*k), Image.NEAREST) for f in fr]; s = still(up[0], up[0].height); s['idle'] = up if len(up) == 3 else s['idle']; return dict(idle=s['idle'], atk=[shear(up[0], .22)]*3, hit=[red(up[0])], dead=[up[0]], fx=2)
def crab():
    b = glob.glob(f'{AI}/crab/*/Orange') or glob.glob(f'{AI}/crab/*/Red'); g = lambda a: [Image.open(p).convert('RGBA') for p in sorted(glob.glob(f'{b[0]}/{a}/south/*.png'))]; I, A, D = g('Idle') or g('Walk'), g('Attack') or g('Walk'), g('Death') or g('Die')
    p = lambda a, n: [a[round(i*(len(a)-1)/max(1, n-1))] for i in range(n)]; return dict(idle=p(I, 3), atk=p(A, 3), hit=[red(I[0])], dead=p(D, 5) if D else [I[0]], fx=0 if D else 2, h=96)
def legacy(p, h): im = Image.open(p).convert('RGBA'); return still(im, h)
def git(cid):
    import subprocess, io
    r = subprocess.run(['git', '-C', '/home/claude/summonforge-descent', 'show', f'ea17085:project/art/cards/{cid}.png'], capture_output=True).stdout; im = Image.open(io.BytesIO(r)).convert('RGBA'); w, h = im.width//5, im.height//4
    g = lambda r, n: [f for f in (im.crop((c*w, r*h, c*w+w, r*h+h)) for c in range(n)) if box(f)]; D = g(3, 5); return dict(idle=(g(0, 3)*3)[:3], atk=(g(1, 3)*3)[:3], hit=g(2, 1) or [red(g(0, 1)[0])], dead=D or g(0, 1), fx=0 if len(D) > 1 else 2)
CROW = sorted(glob.glob(PK+'/Legacy_Collection/Legacy Collection/Assets/**/*row*idle*.png', recursive=True)+glob.glob(PK+'/Legacy_Collection/Legacy Collection/Assets/**/*row/**/*.png', recursive=True))
JOBS = {
 'v_rasmodius': ('Elder Ashe', lambda: fp('arcane-archmage', 124)), 'v_qi': ('Fenn the Curator', lambda: ch1('the_velvet')), 'v_lewis': ('Guildmaster Pip', lambda: ch1('airship_captain')), 'v_marlon': ('Brann the Smith', lambda: ch1('clockwork_engineer')),
 'v_krobus': ('Miss Parasol', lambda: ch1('the_black_parade')), 'v_morris': ('The Rent Collector', lambda: ch1('the_veteran')), 'v_abigail': ('Nell Hedgerow', lambda: ch1('outlaw_queen')), 'v_alex': ('Jory', lambda: fp('prince', 112, 0)),
 'v_elliott': ('Corin the Fiddler', lambda: ch1('the_rooftop')), 'v_emily': ('Lady Marigold', lambda: ch1('steam_duchess')), 'v_haley': ('Posy', lambda: ch1('the_intelligence')), 'v_harvey': ('Wick the Healer', lambda: fp('alchemist', 112)),
 'v_leah': ('Bree the Stablekeeper', lambda: ch1('clockwork_huntress')), 'v_maru': ('Tamsin Tinker', lambda: ch1('young_apprentice')), 'v_penny': ('Isla', lambda: ch1('tavern_waitress')), 'v_sam': ('Finch', lambda: ch1('scrap_kid')),
 'v_sebastian': ('Rook', lambda: fp('bounty-hunter', 112)), 'v_shane': ('Digger Holt', lambda: ch1('junker_mechanic')), 'v_jas': ('Small Tom', lambda: ch1('dusty_kid')), 'v_vincent': ('Young Ned', lambda: fp('chibi-scholar', 100)),
 'v_caroline': ('Lavender Grey', lambda: ch1('the_gothic_idol')), 'v_george': ('Old Gaffer', lambda: fp('fisherman-old', 112)), 'v_jodi': ('Joan the Net-Mender', lambda: fp('fisherman-female', 112)), 'v_linus': ('Hollow the Hermit', lambda: ch1('bison_hunter')),
 'v_pam': ('Barkeep Moss', lambda: ch1('caf_owner')), 'v_pierre': ('Marta Reed', lambda: ch1('rose_mcgraw')), 'v_clint': ('Miner Gil', lambda: fp('miner', 112, 0)), 'v_demetrius': ('Warden Hale', lambda: ch1('the_longshot')),
 'v_evelyn': ('Sister Thistle', lambda: fp('blue-wizard', 112)), 'v_gunther': ('Archivist Crane', lambda: ch1('the_night_photo')), 'v_gus': ('Woodcutter Bram', lambda: fp('lumberjack', 112)), 'v_marnie': ('Drover Dell', lambda: ch1('prairie_ranger')),
 'v_sandy': ('Star-Reader Lune', lambda: ch1('arc_reactor')), 'v_willy': ('Tolly the Diver', lambda: fp('fisherman', 112, 0)), 'v_kent': ('Constable Rudge', lambda: ch1('sheriff')), 'v_robin': ('Wren the Beekeeper', lambda: fp('amazon', 112)),
 'v_dwarf': ('Grum the Hillman', lambda: fp('barbarian', 112)), 'v_henchman': ('Hired Hand', lambda: ch1('deadshot')), 'v_leo': ('Balloonist Quill', lambda: ch1('sky_navigator')), 'v_birdie': ('Merle the Bird-Caller', lambda: fp('retro-bard', 112)),
 'v_bouncer': ('The Doorkeeper', lambda: fp('blacksmith', 118)), 'v_fizz': ('Blasting Bill', lambda: still(Image.open(glob.glob(CH+'/dynamite_bill/*/rotations/south.png')[0]).convert('RGBA'), 138)), 'v_snail': ('Beachcomber Sal', lambda: ch1('desert_gunner')), 'v_governor': ('Squire Ashcombe', lambda: ch1('texas_king')), 'v_mariner': ('Odo the Harbour Master', lambda: fp('pirate-captain', 116)),
 'v_squirrel': ('Butter the Duck', lambda: cz('butter_the_little_duck', 96)), 'v_gslime': ('Flossy the Sheep', lambda: cz('flossy_the_little_sheep')), 'v_fairy': ('Hedge-Witch Pimm', lambda: fp('chibi-witch', 108)), 'v_crow': ('Hungry Crow', lambda: legacy(CROW[0], 84)),
 'v_rslime': ('Cinder Slime', lambda: slime('Red')), 'v_bslime': ('Daisy the Cow', lambda: cz('daisy_the_cozy_cow')), 'v_crab': ('Rock Crab', crab), 'v_monkey': ('Maple the Goat', lambda: cz('maple_the_farm_goat')), 'v_yslime': ('Chestnut the Horse', lambda: cz('chestnut_the_gentle_horse', 124)),
 'v_mermaid': ('Mermaid', lambda: git('uw_siren')), 'v_raccoon': ('Marmalade the Cat', lambda: fp('bengal-cat', 96, 2, True)), 'v_junimo': ('Sprig', lambda: fp('plant-hatchling', 90, 0)), 'v_chicken': ('Sunny the Hen', lambda: cz('sunny_the_little_chicken', 90)),
}
ITEMS = {'v_parsnip': 'Parsnip', 'v_cauli': 'Cauliflower', 'v_melon': 'Melon', 'v_pumpkin': 'Pumpkin', 'v_ancient': 'Lampfruit', 'v_starfruit': 'Starfruit', 'v_warp': 'Way Stone', 'v_bouquet': 'Bouquet', 'v_cherry': 'Cherry Bomb', 'v_bundle': 'Harvest Basket', 'v_stardrop': 'Wishing Pear', 'v_flower': 'Spring Fair'}
SEEDS = {'sd_'+k: n for k, n in {'rasmodius': 'Ashe', 'abigail': 'Nell', 'alex': 'Jory', 'elliott': 'Corin', 'emily': 'Marigold', 'haley': 'Posy', 'harvey': 'Wick', 'leah': 'Bree', 'maru': 'Tamsin', 'penny': 'Isla', 'sam': 'Finch', 'sebastian': 'Rook', 'shane': 'Holt'}.items()}
HEROES = {'vh_wizard': ('v_rasmodius', 'Elder Ashe'), 'vh_qi': ('v_qi', 'Fenn the Curator'), 'vh_lewis': ('v_lewis', 'Guildmaster Pip'), 'vh_marlon': ('v_marlon', 'Brann the Smith'), 'vh_krobus': ('v_krobus', 'Miss Parasol'), 'vh_evelyn': ('v_evelyn', 'Sister Thistle'), 'vh_leah': ('v_leah', 'Bree the Stablekeeper'), 'vh_abigail': ('v_abigail', 'Nell Hedgerow'), 'vh_penny': ('v_penny', 'Isla'),
 'vh_haley': ('v_haley', 'Posy'), 'vh_harvey': ('v_harvey', 'Wick the Healer'), 'vh_willy': ('v_mariner', 'Odo the Harbour Master'), 'vh_raccoon': ('v_raccoon', 'Marmalade'), 'vh_mermaid': ('v_mermaid', 'The Mermaid'), 'vh_crow': ('v_crow', 'Hungry Crow'), 'vh_fairy': ('v_fairy', 'Hedge-Witch Pimm'), 'vh_yslime': ('v_yslime', 'Chestnut'), 'vh_crab': ('v_crab', 'Rock Crab')}
def portrait(cid, key):
    im = Image.open(f'{ROOT}/vunits/{cid}.png'); w, h = im.width//5, im.height//4; c = im.crop((0, 0, w, h)); c = c.crop(box(c)); W, H = c.size; animal = W > H*.85 or cid in ('v_crow', 'v_mermaid')
    a = np.asarray(c.getchannel('A')); tw = W if animal else min(W, int(H*.5)); th = int(tw*1.2) if not animal else H
    ys = a[:int(H*.35)]; xs = np.where(ys.max(0) > 60)[0]; cx = (xs.min()+xs.max())//2 if len(xs) and not animal else W//2
    box2 = (cx-tw//2, 0, cx-tw//2+tw, min(H, th)); q = c.crop(box2); k = max(1, round(120/q.width)); q = q.resize((q.width*k, q.height*k), Image.NEAREST)
    PW, PH = 132, 158; bgc = np.zeros((PH, PW, 4), np.uint8); yy, xx = np.mgrid[0:PH, 0:PW]; d = np.clip(1-np.sqrt(((xx-PW/2)/(PW*.62))**2+((yy-PH*.42)/(PH*.62))**2), 0, 1)[..., None]; bgc[..., :3] = (np.array((24, 34, 30))+d*np.array((96, 104, 52))).astype(np.uint8); bgc[..., 3] = 255
    o = Image.fromarray(bgc); s = min(1.0 if not animal else 1.0, (PW-4)/q.width, (PH*1.05)/q.height); q = q.resize((max(1, int(q.width*s)), max(1, int(q.height*s))), Image.NEAREST); y = PH-q.height if animal or q.height < PH else 8
    o.alpha_composite(q.crop((0, 0, q.width, min(q.height, PH-y))), ((PW-q.width)//2, y)); o.convert('RGB').save(f'{ROOT}/portraits/{key}.png')
if __name__ == '__main__':
    res = {'names': {k: v[0] for k, v in JOBS.items()} | ITEMS, 'seeds': SEEDS, 'heroes': {k: v[1] for k, v in HEROES.items()}, 'art': {}}
    for k, (n, f) in JOBS.items():
        try: res['art'][k] = build(k, f())
        except Exception as x: print('FAIL', k, repr(x))
    for k, (c, n) in HEROES.items():
        try: portrait(c, k)
        except Exception as x: print('PFAIL', k, repr(x))
    json.dump(res, open(ROOT+'/valley.json', 'w'), indent=0); print(len(res['art']), 'sheets')
