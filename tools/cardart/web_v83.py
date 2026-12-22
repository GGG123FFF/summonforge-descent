#!/usr/bin/env python3
# v83 of the web card game: new spell, terrain, trap and unit pictures, a working card back, pictures behind the menus and the table.
# Usage: web_v83.py <v82 dir> <art out dir (scenes/ units/ paint/ units.json)> <new card back png> <out dir>
import sys, re, json, io, os, base64, shutil, glob
from PIL import Image
SRC, ART_IN, BACK, OUT = sys.argv[1:5]; os.makedirs(OUT, exist_ok=True)
h = open(SRC+'/index.html').read(); U = json.load(open(ART_IN+'/units.json'))
def sub(a, b, n=1):
    global h
    assert h.count(a) == n, (h.count(a), a[:90]); h = h.replace(a, b)

# ---------- pictures ----------
def uri(im, q=None):
    b = io.BytesIO(); im.save(b, 'WEBP', **(dict(lossless=True, quality=90, method=6) if q is None else dict(quality=q, method=6))); return 'data:image/webp;base64,'+base64.b64encode(b.getvalue()).decode()
new, meta = {}, {}
for f in sorted(glob.glob(ART_IN+'/scenes/*.png')): k = os.path.basename(f)[:-4]; new[k] = uri(Image.open(f).convert('RGB'), 84); meta[k] = {'n': 1, 'paint': 1} if k == 'dh_mimic' else {'n': 1, 'spell': 1}
for f in sorted(glob.glob(ART_IN+'/paint/*.png')): k = os.path.basename(f)[:-4]; new[k] = uri(Image.open(f).convert('RGB'), 86); meta[k] = {'n': 1, 'paint': 1}
for f in sorted(glob.glob(ART_IN+'/units/*.png')):
    k = os.path.basename(f)[:-4]; im = Image.open(f).convert('RGBA'); a = im.getchannel('A').point(lambda v: 255 if v > 127 else 0) if im.height < 1200 else im.getchannel('A'); im.putalpha(a); new[k] = uri(im, None if im.height*im.width < 420000 else 88); meta[k] = U['art'][k]
rule = re.compile(r'((?:\.a-[\w-]+\s*,?\s*)+)\{background-image:url\([^)]*\)[^}]*\}')
gone = 0
for i in range(1, 6):
    t = open(f'{SRC}/art{i}.css').read()
    def f(m):
        global gone
        s = [x.strip() for x in m[1].split(',') if x.strip()]; k = [x for x in s if x[3:] not in new]
        if len(k) == len(s): return m[0]
        gone += len(s)-len(k); return ','.join(k)+m[0][len(m[1]):] if k else ''
    t = rule.sub(f, t)
    if '--cb:url(' in t:
        # the old back held a bare # inside its data link, which ends the link early and left every card back blank
        a = t.index('--cb:url("'); b = t.index('")', a); bk = Image.open(BACK).convert('RGB'); w, H = bk.size; bk = bk.crop((round(w*.055), round(H*.038), round(w*.945), round(H*.962))).resize((220, 314), Image.LANCZOS); t = t[:a]+'--cb:url("'+uri(bk, 84)+t[b:]
    open(f'{OUT}/art{i}.css', 'w').write(t)
for f in sorted(glob.glob(ART_IN+'/bg/*.png')): im = Image.open(f).convert('RGB'); new['bgf-'+os.path.basename(f)[:-4]] = uri(im.resize((im.width*2, im.height*2), Image.NEAREST), 80)
open(OUT+'/art6.css', 'w').write(''.join(f'.a-{k}{{background-image:url({v})}}\n' for k, v in new.items()))
sub('for (let i=1;i<=5;i++){ const lk', 'for (let i=1;i<=6;i++){ const lk')
m = re.search(r'^const ART = (\{.*?\});', h, re.M); A = json.loads(m[1]); miss = [k for k in new if k not in A and not k.startswith('bgf-')]; assert not miss, miss
A.update(meta); h = h[:m.start(1)]+json.dumps(A, separators=(',', ':'))+h[m.end(1):]; print('pictures', len(new), 'old uses removed', gone)

# ---------- names (ids, stats and rules stay, so saves, decks and duels are untouched) ----------
def tribe(n, f, sg):
    if re.search(r'dragon|drake|wyrm', n, re.I): return 'dragon'
    if sg and not re.search(r'tengu|\boni\b|kitsune|crow|lantern|monk|yokai|priestess|yurei|archer|scribe|stoneguard', n, re.I): return 'samurai'
    if f == 'gloom' or re.search(r'yurei|skeleton|zombie|vampire|wraith|lich|ghost|mummy', n, re.I): return 'beast' if re.search(r'panther|steed', n, re.I) else None if re.search(r'gorgon|troll|ooze|imp\b|witch|assassin|slayer|hunter|huntress|kraken|viper|mistress|thief|rogue|sniper|hatchling', n, re.I) else 'undead'
    return 'beast' if f == 'burrow' or re.search(r'wolf|hound|bear\b|boar|fox|lion|panther|bat\b|spider|toad|bull\b|werewolf', n, re.I) else None
names = set(re.findall(r"^  \w+:\{n:'([^']*)'", h, re.M))
for k, n in U['names'].items():
    m = re.search(r"^  "+k+r":\{n:('(?:[^'\\]|\\.)*'|\"[^\"]*\")(,f:'(\w+)')(.*)$", h, re.M); assert m, k
    old = m[1][1:-1]; assert tribe(old, m[3], 'sg:1' in m[4]) == tribe(n, m[3], 'sg:1' in m[4]), (k, old, n, tribe(old, m[3], 0), tribe(n, m[3], 0)); assert n == old or n not in names, n
    h = h[:m.start(1)]+"'"+n+"'"+h[m.end(1):]

# ---------- screens ----------
css = '''/* v83: pictures behind menus and the table */
.bg{position:absolute;inset:0;background-size:cover;background-position:center 40%;pointer-events:none;z-index:0;image-rendering:auto}
.hub-btn{position:relative;overflow:hidden;min-height:84px;align-content:end;isolation:isolate;border-color:color-mix(in oklab,var(--brass) 26%,var(--line))}
.hub-btn>b,.hub-btn>span{position:relative;z-index:2;text-shadow:0 1px 2px #000,0 0 8px #000}
.hub-btn>span{color:color-mix(in oklab,var(--ink) 86%,transparent)}
.hub-btn::after{content:"";position:absolute;inset:0;z-index:1;background:linear-gradient(0deg,rgba(5,18,20,.94) 8%,rgba(5,18,20,.62) 52%,rgba(5,18,20,.16))}
.hub-btn .bg{transition:transform .35s ease}
@media (hover:hover){.hub-btn:hover .bg,.deck:hover .bg{transform:scale(1.05)}}
.hub2 .hub-btn{min-height:112px}.hub-btn .a-sacredtext{background-position:center 96%}.hub-btn .a-hoard{background-position:center 78%}.hub-btn .a-xx_harmony{background-position:center 16%}.hub-btn .a-set_aegis{background-position:center 58%}.hub-btn .a-tb_oath{background-position:center 52%}
.hub3{grid-template-columns:repeat(6,minmax(0,1fr))}.hub3 .hub-btn{grid-column:span 2;min-height:92px}.hub3 .hub-btn:nth-child(-n+2){grid-column:span 3}
.deck{position:relative;overflow:hidden;isolation:isolate}.deck .bg{inset:0 0 0 34%;-webkit-mask-image:linear-gradient(90deg,transparent,#000 78%);mask-image:linear-gradient(90deg,transparent,#000 78%);opacity:.5;z-index:-1}
.deck h3,.deck .tag,.deck p,.deck .hero-name{text-shadow:0 1px 3px #000,0 0 6px #000a}.deck p{color:color-mix(in oklab,var(--ink) 74%,transparent)}
.bt{position:relative;overflow:hidden;isolation:isolate;display:grid;gap:8px;padding:14px;border-radius:12px;border:1px solid color-mix(in oklab,var(--fc) 50%,var(--line));min-height:132px;align-content:end}
.bt::before{content:"";position:absolute;inset:0;z-index:-1;background:linear-gradient(0deg,rgba(5,18,20,.95) 12%,rgba(5,18,20,.66) 58%,rgba(5,18,20,.12))}
.bt .bg{z-index:-2}.bt.done{border-color:color-mix(in oklab,var(--heal) 60%,var(--line))}.bt.next{border-color:var(--brass);box-shadow:0 0 18px -6px var(--brass)}
.bt.lock{min-height:0}.bt.lock .bg{filter:grayscale(1) brightness(.5)}.bt.lock .bt-n,.bt.lock p{opacity:.62}
.bt-h{display:flex;align-items:flex-end;justify-content:space-between;gap:10px}.bt-n{font-family:var(--display);font-size:25px;line-height:1;color:var(--ink);text-shadow:0 2px 4px #000}
.bt p{margin:0;font-size:13.5px;line-height:1.35;text-shadow:0 1px 2px #000;color:color-mix(in oklab,var(--ink) 88%,transparent)}
.bt-r{display:flex;align-items:center;justify-content:space-between;gap:10px;flex-wrap:wrap}.bt-m{display:flex;gap:8px;align-items:center;font-size:12.5px;font-weight:700;color:var(--muted);flex-wrap:wrap}.bt-m .f{color:var(--fc)}
.bt .qg{display:inline-flex;align-items:center;gap:5px;color:var(--brass);font-weight:800;white-space:nowrap;text-shadow:0 1px 2px #000}.bt.done .qg{color:var(--heal)}
.bt .btn{height:40px;min-width:96px;text-align:center}.bt .bg.a-citadel{background-position:center 30%}
.bt.big{min-height:290px;gap:12px}.bt.big::before{background:linear-gradient(0deg,rgba(5,18,20,.96) 14%,rgba(5,18,20,.74) 60%,rgba(5,18,20,.42))}.bt.big .bt-n{font-size:34px}.bt.big .btn{height:46px;padding:0 20px;font-size:15px}
.vs{display:flex;align-items:center;gap:12px}.vs .hero-art{width:58px;height:70px;flex:none;border-radius:9px;background-color:var(--panel);background-size:cover;background-position:center 22%;image-rendering:pixelated;border:2px solid var(--fc);box-shadow:0 4px 12px #000a}.vs b{display:block}.vs i{font-style:normal;font-family:var(--display);font-size:22px;color:var(--brass);text-shadow:0 1px 3px #000}.vs small{color:color-mix(in oklab,var(--ink) 82%,transparent);font-size:12.5px;font-weight:600;text-shadow:0 1px 2px #000,0 0 6px #000}.vs b{text-shadow:0 1px 3px #000}
.dfan{display:flex;justify-content:center;padding:4px 0 2px}.dfan>*{width:86px;height:148px;flex:none;margin:0 -9px;transform:rotate(var(--r)) translateY(var(--y));box-shadow:0 10px 20px -8px #000}
.dfan .card.big{width:86px;height:148px}.dfan>:nth-child(2){z-index:2}
/* pack */
.pack{width:190px;height:270px;border-radius:3px;background:var(--panel);transform:rotate(-2deg);box-shadow:none;filter:drop-shadow(0 18px 18px #000b);overflow:visible}
.pack .foil{position:absolute;inset:0;overflow:hidden;background:#081b1c;clip-path:polygon(0 1.6%,2% 0,4% 1.6%,6% 0,8% 1.6%,10% 0,12% 1.6%,14% 0,16% 1.6%,18% 0,20% 1.6%,22% 0,24% 1.6%,26% 0,28% 1.6%,30% 0,32% 1.6%,34% 0,36% 1.6%,38% 0,40% 1.6%,42% 0,44% 1.6%,46% 0,48% 1.6%,50% 0,52% 1.6%,54% 0,56% 1.6%,58% 0,60% 1.6%,62% 0,64% 1.6%,66% 0,68% 1.6%,70% 0,72% 1.6%,74% 0,76% 1.6%,78% 0,80% 1.6%,82% 0,84% 1.6%,86% 0,88% 1.6%,90% 0,92% 1.6%,94% 0,96% 1.6%,98% 0,100% 1.6%,100% 98.4%,98% 100%,96% 98.4%,94% 100%,92% 98.4%,90% 100%,88% 98.4%,86% 100%,84% 98.4%,82% 100%,80% 98.4%,78% 100%,76% 98.4%,74% 100%,72% 98.4%,70% 100%,68% 98.4%,66% 100%,64% 98.4%,62% 100%,60% 98.4%,58% 100%,56% 98.4%,54% 100%,52% 98.4%,50% 100%,48% 98.4%,46% 100%,44% 98.4%,42% 100%,40% 98.4%,38% 100%,36% 98.4%,34% 100%,32% 98.4%,30% 100%,28% 98.4%,26% 100%,24% 98.4%,22% 100%,20% 98.4%,18% 100%,16% 98.4%,14% 100%,12% 98.4%,10% 100%,8% 98.4%,6% 100%,4% 98.4%,2% 100%,0 98.4%)}
.pack .foil .bg{inset:18px 0;background-position:center 24%}
.pack .foil::before,.pack .foil::after{content:"";position:absolute;left:0;right:0;height:20px;z-index:2;background:repeating-linear-gradient(90deg,#8a6526 0 2px,#e2bb63 2px 4px,#fbe7b0 4px 5px,#c79a44 5px 7px)}.pack .foil::before{top:0}.pack .foil::after{bottom:0}
.pack .shine{position:absolute;inset:0;z-index:3;background:linear-gradient(105deg,transparent 30%,rgba(255,255,255,.34) 44%,rgba(255,255,255,.06) 52%,transparent 62%) 130% 0/260% 100% no-repeat;animation:pkshine 4.2s ease-in-out infinite}
@keyframes pkshine{0%,35%{background-position:130% 0}75%,100%{background-position:-60% 0}}
.pack .plogo{position:absolute;left:10%;right:10%;top:26px;z-index:3;line-height:0;filter:drop-shadow(0 2px 3px #000) drop-shadow(0 0 10px #000)}.pack .plogo svg{width:100%;height:auto}
.pack .foil .fade{position:absolute;inset:18px 0;z-index:1;background:linear-gradient(180deg,rgba(5,18,20,.72),transparent 42%,transparent 70%,rgba(5,18,20,.8))}
.pack .ribbon{z-index:4;bottom:32px;left:-4px;right:-4px}.pack .count{z-index:5}.pack::after{display:none}.pack.empty{filter:grayscale(.85) brightness(.55)}
.packzone .ov-btns{justify-content:center}.packzone .small{text-align:center;max-width:44ch}
@media (prefers-reduced-motion: reduce){.pack .shine{animation:none}}
.flip-back{background:#0a0a0a var(--cb) center/cover;border:1px solid color-mix(in oklab,var(--brass) 70%,#000)}
/* result */
.ov.res{align-items:center;text-align:center;gap:16px;position:relative;isolation:isolate}.resbg{position:absolute;left:50%;top:0;width:100vw;height:min(430px,54vh);transform:translateX(-50%);z-index:-1;-webkit-mask-image:linear-gradient(180deg,#000 30%,transparent);mask-image:linear-gradient(180deg,#000 30%,transparent);opacity:.62;background-size:cover;background-position:center 40%}
.resbg.loss{filter:grayscale(.85) brightness(.6)}
.reshero{width:104px;height:126px;border-radius:14px;background-color:var(--panel);background-size:cover;background-position:center 22%;image-rendering:pixelated;border:3px solid var(--brass);box-shadow:0 0 34px -4px var(--brass),0 12px 24px -8px #000}.reshero.loss{border-color:var(--danger);box-shadow:0 12px 24px -8px #000;filter:grayscale(.5)}
.res .result{text-shadow:0 3px 0 #000,0 0 30px #000}.res .lede{text-shadow:0 1px 3px #000;margin:0}.res .reward{font-size:22px;padding:8px 18px;border-radius:22px;background:color-mix(in oklab,var(--brass) 14%,var(--panel));border:1px solid color-mix(in oklab,var(--brass) 60%,transparent)}
.res .ov-btns,.res .wallet{justify-content:center}.res .recap{text-align:left;width:100%;max-width:420px}
/* a spell's picture, large, for a moment as it is cast */
.castfx{position:absolute;left:50%;top:var(--ty,34%);width:min(62vw,250px);aspect-ratio:9/10;transform:translate(-50%,-50%);border-radius:14px;overflow:hidden;border:2px solid var(--fc);box-shadow:0 0 60px 6px color-mix(in oklab,var(--fc) 60%,transparent),0 16px 34px -8px #000;animation:castin .85s cubic-bezier(.2,.9,.3,1) forwards;z-index:39}
.castfx .bg{background-position:center 35%}.castfx b{position:absolute;left:0;right:0;bottom:0;padding:7px 8px 8px;text-align:center;font-family:var(--display);font-weight:600;font-size:21px;line-height:1;color:var(--brass);background:rgba(5,18,20,.84)}
@keyframes castin{0%{opacity:0;transform:translate(-50%,-50%) scale(.7)}18%{opacity:1;transform:translate(-50%,-50%) scale(1)}62%{opacity:1}100%{opacity:0;transform:translate(-50%,-50%) scale(1.05)}}
/* table */
#tbg{position:fixed;inset:0;z-index:0;background-size:cover;background-position:center 45%;opacity:.6;transition:opacity .5s}
#tbg::after{content:"";position:absolute;inset:0;background:radial-gradient(120% 75% at 50% 48%,rgba(5,18,20,.12),rgba(5,18,20,.82) 78%)}#tbg[hidden]{display:none}#app{position:relative;z-index:1}
.slot{background:color-mix(in oklab,var(--panel) 58%,transparent)}
.unit[class*=" r-"] .u-name{padding-inline:9px}
.hero{background:color-mix(in oklab,var(--panel) 88%,transparent)}
#info{background:color-mix(in oklab,var(--panel) 88%,transparent)}
.chip.go,.chip.hold,.chip.zz,.chip.frz{box-shadow:0 1px 4px #000a}
'''
sub('/* v82 */\n', css+'/* v82 */\n')
sub('  .row{max-height:clamp(92px,24vh,200px)}\n', '  .row{max-height:clamp(92px,24vh,200px)}\n  #info{min-height:72px}\n  .hub2 .hub-btn{min-height:128px}\n')
sub('<div id="app" hidden>', '<div id="tbg" aria-hidden="true" hidden></div>\n<div id="app" hidden>')
# where each faction, battle and trophy hall lives
sub("const wallet = () =>", """const FSCENE = {ember:'tr_rift', grove:'tr_glade', gloom:'tr_boneyard', dawn:'tr_hallow', burrow:'tr_warren', valley:'tr_harvest'};
const PACK_ART = ['dragon','phoenix','lich','griffin','kraken','spiderq','yeti','pharaoh'];
const bg = (id) => `<i class="bg a-${id}" aria-hidden="true"></i>`;
const wallet = () =>""")
sub("""<span class="ribbon">3 cards</span>""", """<span class="foil">${bg(PACK_ART[(SAVE.packs||0) % PACK_ART.length])}<span class="fade"></span><span class="shine"></span><span class="plogo">${LOGO}</span></span><span class="ribbon">3 cards</span>""")
for act, art in (('camp', 'tb_dragonrite'), ('daily', 'tr_dojo'), ('draft', 'sacredtext'), ('duel', 'tb_oath'), ('packs', 'hoard'), ('decks', 'set_seal'), ('heroes', 'xx_harmony'), ('collection', 'tr_clear'), ('trophies', 'set_aegis')):
    m = [x for x in re.finditer(r'(<button class="hub-btn[^\n]*?data-act="'+act+r'">)<b>', h)]; assert len(m) == 1, (act, len(m)); h = h[:m[0].end(1)]+"${bg('"+art+"')}"+h[m[0].end(1):]
sub("""data-act="deck" data-f="${k}"><span class="hero-art""", """data-act="deck" data-f="${k}">${bg(FSCENE[k])}<span class="hero-art""")
# campaign
for i, (rf, a) in enumerate((("{rf:'grove',  n:'The Whispering Glade'", 'tr_glade'), ("{rf:'ember',  n:'Cinder Road'", 'tr_ash'), ("{rf:'dawn',   n:'The Bright Citadel'", 'citadel'), ("{rf:'burrow', n:'Warren Under the Hill'", 'tr_warren'), ("{rf:'ember',  n:'The Spellforge'", 'tr_workshop'), ("{rf:'gloom',  n:'Duskborne Mire'", 'tr_marsh'), ("{rf:'gloom',  n:'Moonlit Gate'", 'tr_dojo'), ("{rf:'valley', n:'The Final Harvest'", 'tr_harvest'))): sub(rf, rf.replace('{', "{a:'"+a+"', ", 1))
a = h.index('return `<div class="quest${st===\'done\'?\' done\':\'\'}"><span><b>${i+1}. ${esc(c.n)}</b>'); b = h.index("}).join('')}</div></div>`;", a)
h = h[:a]+"""return `<div class="bt f-${rf} ${st}">${bg(c.a)}<div class="bt-h"><span class="bt-n">${i+1}. ${esc(c.n)}</span><span class="qg"><i class="coin"></i>+${st==='done'?40:c.g}</span></div>${st==='lock' ? '' : `<p>${esc(c.t)}</p>`}<div class="bt-r"><span class="bt-m"><span class="f">${FACTIONS[rf].n}</span>·<span>${['Easy','Normal','Hard'][c.lvl]} Rival${c.life?`, +${c.life} life`:''}</span></span>${st==='lock' ? '<span class="bt-m">Locked</span>' : `<button class="btn${st==='next'?' primary':''}" data-act="campgo" data-n="${i}">${st==='done'?'Replay':'Fight'}</button>`}</div></div>`; """+h[b:]
# daily
a = h.index('<section class="quest${done?\' done\':\'\'}" style="display:block"><p style="margin:0 0 6px"><b>${esc(t.mod.n)}</b>'); b = h.index('</section></div>`;', a)
h = h[:a]+"""<section class="bt big f-${t.rf}${done?' done':' next'}">${bg(FSCENE[t.rf])}<div class="vs"><span class="hero-art f-${f} a-${heroFor(f)[0]}"></span><i>vs</i><span class="hero-art a-${HERO_OPTS[t.rf][0][0]}"></span><span><b>Rival ${FACTIONS[t.rf].n}</b><small>${FACTIONS[t.rf].tag}</small></span></div><span class="bt-n">${esc(t.mod.n)}</span><p>${esc(t.mod.d)}</p><p class="small">${done ? 'You have already won today’s challenge; play again for fun.' : 'A new twist every day. Win once to be paid.'}${(SAVE.dcWins||0)?` Wins so far: ${SAVE.dcWins}.`:''}</p><div class="bt-r"><span class="qg"><i class="coin"></i>${done ? 'Paid' : '+200'}</span><button class="btn primary" data-act="dailygo">${done?'Play again':'Start the challenge'}</button></div>"""+h[b:]
# draft
sub("""${modeChips(f)}<div class="ov-btns"><button class="btn primary" data-act="drstart">Start the draft</button></div></div>`; }""", """${modeChips(f)}<section class="bt big f-${f} next">${bg(FSCENE[f])}<div class="dfan">${(POOL[f]||[]).filter(id=>CARDS[id].r==='legendary').slice(0,3).map((id,i)=>`<span style="--r:${(i-1)*9}deg;--y:${i===1?-6:4}px">${faceHTML(id)}</span>`).join('')}</div><span class="bt-n">${FACTIONS[f].n} draft</span><p>15 picks, then one game against a Normal Rival.</p><div class="bt-r"><span class="qg"><i class="coin"></i>+120</span><button class="btn primary" data-act="drstart">Start the draft</button></div></section></div>`; }""")
# result screen
sub("""return `<div class="ov"><h1 class="result ${G.over}">${t}</h1><p class="lede">${sub}</p>""", """return `<div class="ov res"><i class="resbg ${G.over} a-bgf-${G.over==='win' ? G.p[0].f : G.p[1].f}" aria-hidden="true"></i><span class="reshero f-${G.p[0].f} ${G.over} a-${heroOf(G.p[0])[0]}" aria-hidden="true"></span><h1 class="result ${G.over}">${t}</h1><p class="lede">${sub}</p>""")
# the table takes the look of the terrain in play, or of the Rival's home
sub("  if (screen==='game' && G){\n    app.hidden = false;", "  const tb = $('#tbg'); tb.hidden = !(screen==='game' && G); if (!tb.hidden) tb.className = 'a-' + (G.terrain ? G.terrain.id : 'bgf-'+G.p[1].f);\n  if (screen==='game' && G){\n    app.hidden = false;")
# cast effect
sub("function banner(text){", """function castFX(id){
  if (REPLAY || !ART[id] || ART[id].sheet || ART[id].item) return;
  const d = document.createElement('div'), a = $('#erow').getBoundingClientRect(), b = $('#prow').getBoundingClientRect();
  d.className = 'castfx f-' + CARDS[id].f; d.style.setProperty('--ty', ((a.top + b.bottom)/2) + 'px'); d.innerHTML = bg(id) + '<b>' + esc(CARDS[id].n) + '</b>';
  $('#fx').appendChild(d); setTimeout(()=>d.remove(), 900);
}
function banner(text){""")
sub("else { if (c.fxk && (tgt.kind==='unit' || tgt.kind==='hero'))", "else { if (!c.set || s===0) castFX(id); if (c.fxk && (tgt.kind==='unit' || tgt.kind==='hero'))")
# credits
sub("<b>Spell art:</b> 3D Card Kit, Fantasy, by Quaternius (CC0).<br>", "<b>Spell, terrain and trap scenes (v83):</b> backdrops and effects by Ansimuz (CC0), Glacial Mountains and Grassy Mountains by Vicente Nitti (CC BY 4.0), Free Pixel Effects by CodeManu (public domain), Magic Slash Effects and Magic Book by CraftPix.net, Raven Fantasy Icons by Clockwork Raven, painted skill scenes by elie automata, Mechanized Magic by Dumivid (CC0); creatures from the cards themselves. <b>Card back:</b> Deckbuilder Card Game UI Kit sampler by SwarmPulse Studios. <b>New characters (v83):</b> freepixel.art, CleanCutGames, CraftPix.net tower defence monsters, and the character collections supplied by Jon.<br>")
sub("; spells from the 3D Card Kit by Quaternius (CC0); gear from Fantasy Items", "; gear from Fantasy Items")
open(OUT+'/index.html', 'w').write(h)
print({f: round(os.path.getsize(OUT+'/'+f)/1e6, 2) for f in sorted(os.listdir(OUT))})
