#!/usr/bin/env python3
# v84 of the web card game: the Valley's own cast, champions, hero levels, The Long Road, moving legendaries.
# Usage: web_v84.py <v83 dir> <art out dir> <art_in dir> <out dir>      readable parts: modes.json, web_v84.js, web_v84.css
import sys, re, json, io, os, base64, glob
from PIL import Image
SRC, ART_IN, RAW, OUT = sys.argv[1:5]; HERE = os.path.dirname(os.path.abspath(__file__)); os.makedirs(OUT, exist_ok=True)
h = open(SRC+'/index.html').read(); V = json.load(open(ART_IN+'/valley.json')); M = json.load(open(HERE+'/modes.json'))
def sub(a, b, n=1):
    global h
    assert h.count(a) == n, (h.count(a), a[:110]); h = h.replace(a, b)
def uri(im, q=None): b = io.BytesIO(); im.save(b, 'WEBP', **(dict(lossless=True, quality=90, method=6) if q is None else dict(quality=q, method=6))); return 'data:image/webp;base64,'+base64.b64encode(b.getvalue()).decode()
RV = Image.open(RAW+'/raven/Free - Raven Fantasy Icons/Full Spritesheet/32x32.png').convert('RGBA'); rav = lambda c, r: RV.crop((c*32, r*32, c*32+32, r*32+32))
# ---------- pictures ----------
new, meta = {}, {}
for k in V['art']: im = Image.open(f'{ART_IN}/vunits/{k}.png').convert('RGBA'); im.putalpha(im.getchannel('A').point(lambda v: 255 if v > 127 else 0)); new[k] = uri(im); meta[k] = V['art'][k]
for k in V['heroes']: new[k] = uri(Image.open(f'{ART_IN}/portraits/{k}.png').convert('RGB'))
for k in ('v_parsnip', 'v_cauli', 'v_melon', 'v_pumpkin', 'v_ancient', 'v_starfruit', 'v_warp', 'v_bouquet', 'v_cherry', 'v_bundle', 'v_stardrop', 'v_flower', 'bs_harvest'): new[k] = uri(Image.open(f'{ART_IN}/scenes/{k}.png').convert('RGB'), 86); meta[k] = {'n': 1, 'spell': 1}
rule = re.compile(r'((?:\.a-[\w-]+\s*,?\s*)+)\{background-image:url\([^)]*\)[^}]*\}'); gone = 0
for i in range(1, 7):
    t = open(f'{SRC}/art{i}.css').read()
    def f(m):
        global gone
        s = [x.strip() for x in m[1].split(',') if x.strip()]; k = [x for x in s if x[3:] not in new and not re.match(r'\.a-vh?_', x)]
        if len(k) == len(s): return m[0]
        gone += len(s)-len(k); return ','.join(k)+m[0][len(m[1]):] if k else ''
    t = rule.sub(f, t); assert not re.search(r'\.a-vh?_', t), re.search(r'\.a-vh?_[^{]*', t); open(f'{OUT}/art{i}.css', 'w').write(t)
icons = {('rl_'+k): v['ic'] for k, v in M['boons'].items()} | {('rn_'+k): v for k, v in M['road']['icons'].items()}
for k, (c, r) in icons.items(): im = rav(c, r); assert im.getbbox(), k; new[k] = uri(im)
live = {}
for f in sorted(glob.glob(ART_IN+'/live/*.png')): live[os.path.basename(f)[:-4]] = uri(Image.open(f).convert('RGB'), 72)
open(OUT+'/art7.css', 'w').write(''.join(f'.a-{k}{{background-image:url({v})}}\n' for k, v in new.items())+''.join(f'.lv-{k}{{background-image:url({v})}}\n' for k, v in live.items()))
sub('for (let i=1;i<=6;i++){ const lk', 'for (let i=1;i<=7;i++){ const lk')
m = re.search(r'^const ART = (\{.*?\});', h, re.M); A = json.loads(m[1]); left = [k for k in A if re.match(r'vh?_', k) and k not in new]
for k in left: del A[k]
A.update(meta)
for k in live: A[k]['live'] = 1
h = h[:m.start(1)]+json.dumps(A, separators=(',', ':'))+h[m.end(1):]; print('new pictures', len(new), 'loops', len(live), 'old ones removed', gone, 'dropped', left)
# ---------- the Valley's people ----------
q = lambda n: "'"+n.replace("'", "\\'")+"'"
for k, n in V['names'].items():
    if k in ('v_junimo', 'v_chicken'): h, c = re.subn(r"(CARDS\."+k+r" = \{n:)'[^']*'", lambda m: m[1]+q(n), h)
    else: h, c = re.subn(r"^(_[UNCS]\('"+k+r"',)('(?:[^'\\]|\\.)*'|\"[^\"]*\")", lambda m: m[1]+q(n), h, flags=re.M)
    assert c == 1, (k, c)
for k, n in V['seeds'].items(): h, c = re.subn(r"^(_seed\('"+k+r"',)'[^']*'", lambda m: m[1]+q(n), h, flags=re.M); assert c == 1, k
for k, n in V['heroes'].items(): h, c = re.subn(r"\['"+k+r"','[^']*'", lambda m: f"['{k}',{q(n)}", h); assert c == 1, (k, c)
sub("Summon a 0/1 Chicken in an empty lane", "Summon a 0/1 Hen in an empty lane")
h = h.replace('Junimos', 'Sprigs').replace('Junimo', 'Sprig')
for w in ('Stardew', 'Abigail', 'Rasmodius', 'Krobus', 'Mr. Qi', 'Junimo', 'Stardrop', 'Pelican', 'Joja', 'Mayor Lewis'): assert w not in h, w
# ---------- engine ----------
js = open(HERE+'/web_v84.js').read(); css = open(HERE+'/web_v84.css').read(); data = json.dumps({k: M[k] for k in ('boons', 'bosses', 'road', 'events')}, ensure_ascii=False, separators=(',', ':')).replace("'", '’')
sub('/* v83: pictures behind menus and the table */', css+'/* v83: pictures behind menus and the table */')
sub('const LEVELS = [', 'const MODES = '+data+';\n'+js+'const LEVELS = [')
sub("  const a = ART[id]; if (!a) return icon(CARDS[id].i);\n", "  const a = ART[id]; if (!a) return icon(CARDS[id].i); id = aid(id);\n  if (a.live) return `<span class=\"spr cover live\" style=\"--d:-${delay||0}s\" aria-hidden=\"true\"><i class=\"lv-${id}\"></i></span>`;\n")
sub("  G.p[s].lanes[l]=u; fresh.add(u.uid); }", "  boonSummon(s,u);\n  G.p[s].lanes[l]=u; fresh.add(u.uid); }")
sub("    if (!p.deck.length){ p.decked = true;", "    if (!p.deck.length && p.loop){ reloop(p); if (!p.deck.length) break; fx(`h-${s}`,'Deck starts again','buff'); }\n    if (!p.deck.length){ p.decked = true;")
sub("  p.turns = (p.turns||0) + 1;\n", "  p.turns = (p.turns||0) + 1; boonTurn(s);\n")
sub("  if (G.over) return true;\n  const a = G.p[0].life<=0", "  if (G.over) return true;\n  boonSave();\n  const a = G.p[0].life<=0")
sub("const c = CARDS[u.cardId]; if (c.fall) c.fall(s,l,u); }\n", "const c = CARDS[u.cardId]; if (c.fall) c.fall(s,l,u); boonFall(s,l,u); }\n")
sub("c.cast(s,tgt); if (!c.set) spellHook(s);", "c.cast(s,tgt); if (!c.set) spellHook(s); if (!c.set && hasB(G.p[s],'forge')) dealHero(1-s,1);")
sub("powerOf(G.p[s])==='pw_overclocked') u.atk += 1;\n", "powerOf(G.p[s])==='pw_overclocked') u.atk += 1;\n  if (hasB(G.p[s],'whet')) u.atk += 1;\n")
sub("  p.energy -= c.c; p.pwUsed = true;", "  p.energy -= pwCost(p); p.pwUsed = true;")
sub("  if (c.pas || p.pwUsed || c.c > p.energy) return null;", "  if (c.pas || p.pwUsed || pwCost(p) > p.energy) return null;")
sub("const affordable = (id) => CARDS[id].c <= G.p[0].energy;", "const affordable = (id) => (CARDS[id].t==='power' ? pwCost(G.p[0]) : CARDS[id].c) <= G.p[0].energy;")
sub("const powerOf = (p) => heroPower(heroOf(p)[0], p.f);", "const powerOf = (p) => p.pw && CARDS[p.pw] ? p.pw : heroPower(heroOf(p)[0], p.f);")
sub("if (c.pas || p.pwUsed || c.c > p.energy) throw", "if (c.pas || p.pwUsed || pwCost(p) > p.energy) throw")
sub("${icon(c.i)}${c.pas ? '' : c.c}</span>`;", "${icon(c.i)}${c.pas ? '' : pwCost(G.p[s])}</span>`, gold = s===0 && !G.tut && heroLv(h[0])>=5 ? ' gold' : '';")
sub("${sel==='P'?' on':''} a-${h[0]}\" data-act=\"power\"", "${sel==='P'?' on':''}${gold} a-${h[0]}\" data-act=\"power\"")
sub("`, costs ${c.c}`}\" title=\"${esc(h[1])}", "`, costs ${pwCost(G.p[0])}`}\" title=\"${esc(h[1])}")
sub("`Hero power · ${c.c} energy · 1 per turn`", "`Hero power · ${G && !aiShow && !pwPeek ? pwCost(G.p[0]) : c.c} energy · 1 per turn`")
# starting a game
sub("deckSpecials(f); if (mod && mod.mine)", "deckSpecials(f); readyCards(o.deck); if (mod && mod.mine)")
sub("  G.p[0].hero = heroFor(f); G.p[1].hero = HERO_OPTS[rf][Math.floor(Math.random()*HERO_OPTS[rf].length)];\n", """  G.p[0].hero = o.hero || heroFor(f); G.p[1].hero = o.rhero || HERO_OPTS[rf][Math.floor(Math.random()*HERO_OPTS[rf].length)];
  G.p[0].pw = o.pw || (o.hero ? null : myPower(f)); G.p[1].pw = o.rpw || null; G.heroic = o.heroic||0;
  if (o.deck){ G.p[0].deck = shuffle(o.deck.slice()); G.p[0].loop = o.deck.slice(); G.deckIds = []; }
  if (o.boons) G.p[0].boons = o.boons.slice(); if (o.rboons) G.p[1].boons = o.rboons.slice();
  if (o.rspec) G.p[1].deck = shuffle(buildDeck(rf, o.rspec)); if (o.plife) G.p[0].life = o.plife; if (o.rlife) G.p[1].life = o.rlife;
""")
sub("  draw(0, first===0 ? 4 : 5); draw(1, first===1 ? 4 : 5);\n  G.mull = {first}; G.busy = true; G.msg = (mod ?", "  draw(0, first===0 ? 4 : 5); draw(1, first===1 ? 4 : 5); boonStart(0); boonStart(1);\n  G.mull = {first}; G.busy = true; G.msg = (G.p[1].boons && G.p[1].boons.length ? heroOf(G.p[1])[1]+' stands in your way. ' : '') + (mod ?")
# rewards
sub("function settleRewards(base){\n", "function settleRewards(base){\n  if (G.mode==='run' && !G.online) return runSettle();\n")
sub("  if (won){\n    (C.wf ||= {})[f] = 1;", "  if (!G.tut) heroGain(won ? [2,3,4][G.online ? 1 : aiLevel()] : 1);\n  if (won){\n    (C.wf ||= {})[f] = 1;")
a = h.index("      const n = G.camp, node = CAMP[n];"); b = h.index("    if (G.mode==='daily' && !dailyDone())"); h = h[:a]+"""      const n = G.camp, node = CAMP[n];
      if (G.heroic){ const H = (SAVE.hc ||= []); if (!H.includes(n)){ H.push(n); SAVE.gold += 150; G.extra.push(`${BOSS[n].n} beaten on Heroic: +150 gold.`); } else { SAVE.gold += 40; G.extra.push('Replay win: +40 gold.'); } }
      else if ((SAVE.camp||0) <= n){ SAVE.camp = n+1; SAVE.gold += node.g; G.extra.push(`${BOSS[n].n} is beaten: +${node.g} gold.`); if (n+1===CAMP.length){ SAVE.packs += 3; G.extra.push('Campaign complete: +3 packs. Heroic battles are open.'); } }
      else { SAVE.gold += 40; G.extra.push('Replay win: +40 gold.'); }
      bossCard(n);
    }
"""+h[b:]
# campaign
a = h.index("const CAMP = ["); b = h.index("const DMODS = ["); txt = ["The road out of the valley runs under her webs. She has all day, and more daughters than you have cards.", "She asks travellers for a duel the way others ask the time. The first strike is always the hot one.", "The Citadel’s best, in armour that has never been dented. He would like to keep it that way.", "He knows every tunnel, and he never comes alone.", "It sleeps on the anvil. Every rune it breathes makes the whole forge ring.", "He has buried better summoners than you, and most of them work for him now.", "One duel, perfect manners. She gives back whatever you lean on most.", "He has watched every season you have played. Cut him down and he only stands up taller."]
C = [("tr_glade", "The Whispering Glade", 0, 0, 100), ("tr_ash", "Cinder Road", 1, -4, 150), ("citadel", "The Bright Citadel", 1, 0, 150), ("tr_warren", "Warren Under the Hill", 1, -6, 200), ("tr_workshop", "The Spellforge", 2, 0, 250), ("tr_marsh", "Duskborne Mire", 2, 0, 300), ("tr_dojo", "Moonlit Gate", 2, 0, 350), ("tr_harvest", "The Final Harvest", 2, 10, 500)]
h = h[:a]+"const CAMP = [\n"+",\n".join(f"  {{a:'{x[0]}', n:'{x[1]}', lvl:{x[2]}, life:{x[3]}, g:{x[4]}, t:'{t}'}}" for x, t in zip(C, txt))+"\n];\nconst campRf = (i) => MODES.bosses[i].f;\nconst campOpts = (i, hard) => bossOpts(i, hard ? HARD_LIFE+10 : campLife(i), hard ? 2 : CAMP[i].lvl, {mode:'camp', camp:i, heroic:hard?1:0});\n"+h[b:]
sub("startGame(modeF||lastFaction, campOpts(+b.dataset.n, modeF||lastFaction))", "startGame(modeF||lastFaction, campOpts(+b.dataset.n, +b.dataset.hard))")
a = h.index("function campHTML(){"); b = h.index("function dailyHTML(){"); h = h[:a]+"""function campHTML(){
  const f = FACTIONS[modeF] ? modeF : lastFaction, done = SAVE.camp||0, H = heroics(), all = done>=CAMP.length;
  return `<div class="ov"><div class="ov-top"><h2>Campaign</h2><button class="btn" data-act="title">Back</button></div>
    <p class="small">${all ? `Every champion is beaten. Heroic battles give them ${HARD_LIFE+10} life and pay 150 gold each, once.` : 'Eight champions, each with a rule of their own. Beat one to unlock the next and win its card. Finish for 3 free packs.'}</p>${modeChips(f)}
    <div class="quests">${CAMP.map((c,i)=>{ const B = BOSS[i], st = i<done ? 'done' : i===done ? 'next' : 'lock', hd = H.includes(i); return `<div class="bt boss f-${B.f} ${st}">${bg(B.id)}<div class="bt-h"><span><span class="bt-n">${i+1}. ${esc(B.n)}</span><br><span class="place">${esc(c.n)} · ${FACTIONS[B.f].n}</span></span><span class="qg"><i class="coin"></i>+${st==='done'?(all&&!hd?150:40):c.g}</span></div>${st==='lock' ? '' : `<p>${esc(c.t)}</p><p class="rule"><i class="rl a-rl_${B.boon}"></i><span>${esc(BOON[B.boon].x)}</span></p>`}<div class="bt-r"><span class="bt-m">${st==='lock' ? 'Locked' : `${['Easy','Normal','Hard'][c.lvl]} · ${campLife(i)} life${hd?' · Heroic won':''}`}</span>${st==='lock' ? '' : `<span class="ov-btns" style="margin:0">${all ? `<button class="btn${hd?'':' primary'}" data-act="campgo" data-n="${i}" data-hard="1">Heroic</button>` : ''}<button class="btn${st==='next'?' primary':''}" data-act="campgo" data-n="${i}" data-hard="0">${st==='done'?'Replay':'Fight'}</button></span>`}</div></div>`; }).join('')}</div></div>`;
}
"""+h[b:]
sub("""data-act="campgo" data-n="${n+1}">Next battle""", """data-act="campgo" data-n="${n+1}" data-hard="0">Next battle""")
sub("G.over==='win' && n+1 < CAMP.length ?", "G.over==='win' && !G.heroic && n+1 < CAMP.length ?")
# result screen
sub("  if (G.mode==='daily') btns =", "  if (G.mode==='run') btns = `<button class=\"btn primary\" data-act=\"road\">${G.roadEnd ? 'Back to the road' : 'Carry on'}</button>`;\n  if (G.mode==='daily') btns =")
sub("${recapHTML()}${btns ?", "${G.hxp && !G.online ? xpBar(G.hxp.id) : ''}${recapHTML()}${btns ?")
sub("""`<button class="btn primary" data-act="rematch">Play ${FACTIONS[lastFaction].n} again</button>`}${SAVE.packs>0""", """(G.mode==='run' ? '' : `<button class="btn${G.mode==='camp' ? '' : ' primary'}" data-act="rematch">Play ${FACTIONS[lastFaction].n} again</button>`)}${G.mode!=='run' && (SAVE.packs>0""")
sub("""SAVE.gold>=PACK_PRICE ? `<button class="btn" data-act="packs">Open packs</button>`""", """SAVE.gold>=PACK_PRICE) ? `<button class="btn" data-act="packs">Open packs</button>`""")
sub("${G.online ? 'Title screen' : 'Change deck'}</button></div></div>`;", "${G.online || G.mode==='run' ? 'Title screen' : 'Change deck'}</button></div></div>`;")
# table: the champion's rule beside its name, and what every relic does in the menu
m = re.search(r"\$\{G\.online \? esc\(NET && NET\.oppName \|\| 'Opponent'\)[^\n]*?\$\{F\.n\}</div></div></div>", h); assert m; h = h[:m.end()-12]+"${boonChip(1)}</div></div>"+h[m.end():]
sub("${rulesHTML()}</div>`;\n  }\n  return '';", "${G&&!G.over ? G.p.map((p,s)=>p.boons&&p.boons.length ? `<section class=\"rules\"><h2>${s?'Your rival’s rule':'Your relics'}</h2><ul class=\"rlmenu\">${p.boons.map(b=>`<li><i class=\"rl a-rl_${b}\"></i><span><b>${esc(BOON[b].n)}.</b> ${esc(s&&BOON[b].x||BOON[b].r)}</span></li>`).join('')}</ul></section>` : '').reverse().join('') : ''}${rulesHTML()}</div>`;\n  }\n  return '';")
sub("  if (a==='campgo')", "  if (a==='boon'){ sel = null; inspect = null; pwPeek = null; boonPeek = boonPeek ? null : b.dataset.b; sfx('flip', .4); return render(); }\n  boonPeek = null;\n  if (a==='heropw'){ (SAVE.hp2 ||= {})[b.dataset.h] = b.dataset.p; persist(); sfx('flip', .6); ovRev++; return render(); }\n  if ((a==='road' || (a[0]==='r' && screen==='road')) && roadAct(a,b)) return;\n  if (a==='campgo')")
sub("  if (screen==='daily') return dailyHTML();", "  if (screen==='daily') return dailyHTML();\n  if (screen==='road') return roadHTML();")
sub("  if (G.mull && sel==null && !inspect && !aiShow && !pwPeek){\n    el.className = 'i-mull';", "  if (boonPeek && !aiShow && !G.mull){ el.className = ''; return `<p class=\"i-hint boonx\"><i class=\"rl big a-rl_${boonPeek}\"></i><span><b>${esc(BOON[boonPeek].n)}.</b> ${esc(boonText(boonPeek))}</span></p>`; }\n  if (G.mull && sel==null && !inspect && !aiShow && !pwPeek){\n    el.className = 'i-mull';\n    const rule = (G.p[1].boons||[])[0]; if (rule) return `<p class=\"i-hint\"><b>${esc(BOON[rule].n)}.</b> ${esc(boonText(rule))} ${G.mull.first===0 ? 'You go first.' : 'You go second, with an extra card.'}</p><div class=\"mbtns\"><button class=\"btn\" data-act=\"mull\">Mulligan</button><button class=\"btn primary\" data-act=\"keep\">Keep</button></div>`;")
# title
sub("""        <button class="hub-btn" data-act="camp">${bg('tb_dragonrite')}<b>Campaign</b><span>${SAVE.camp||0} of ${CAMP.length} battles won</span></button>""", """        <button class="hub-btn wide${SAVE.run?' hot':''}" data-act="road">${bg('tr_clear')}<b>The Long Road</b><span>${SAVE.run ? `${FACTIONS[SAVE.run.f].n} · stop ${SAVE.run.row+1} of ${ROAD.rows} · ${SAVE.run.life} life · tap to carry on` : 'Build a deck as you travel · twelve stops, one life'}</span></button>
        <button class="hub-btn" data-act="camp">${bg('tb_dragonrite')}<b>Campaign</b><span>${SAVE.camp||0} of ${CAMP.length} champions beaten</span></button>""")
sub("""· ${esc(CARDS[heroPower(heroFor(k)[0],k)].n)}</div>""", """· ${esc(CARDS[myPower(k)].n)}</div>""")
sub("""class="hero-art a-${heroFor(k)[0]}" aria-hidden="true"></span><span><h3>""", """class="hero-art${heroLv(heroFor(k)[0])>=5?' gold':''} a-${heroFor(k)[0]}" aria-hidden="true"></span><span><h3>""")
# heroes
sub("""<span class="hp-img a-${id}"></span>""", """${heroLv(id)>1?`<span class="hlv">${heroLv(id)}</span>`:''}<span class="hp-img a-${id}"></span>""")
sub("""<div class="pw-legend">${legend}</div>""", """${heroPanel(f)}<div class="pw-legend">${legend}</div>""")
sub("Powers with a dashed badge are always on.</p>", "Powers with a dashed badge are always on. Heroes gain levels as you play them.</p>")
# trophies
sub("""  {id:'cr',  n:'Green Thumb', d:'Plant 15 crops.', g:100, p:()=>[(SAVE.cnt||{}).crops||0,15]}""", """  {id:'cr',  n:'Green Thumb', d:'Plant 15 crops.', g:100, p:()=>[(SAVE.cnt||{}).crops||0,15]},
  {id:'hv',  n:'Name in Gold', d:'Bring a hero to level 5.', g:200, p:()=>[Math.max(1, ...Object.keys(SAVE.hx||{}).map(heroLv)),5]},
  {id:'hc',  n:'Heroic', d:'Beat all eight champions on Heroic.', g:600, p:()=>[(SAVE.hc||[]).length,8]},
  {id:'lr0', n:'Halfway There', d:'Beat the first champion on The Long Road.', g:100, p:()=>[Math.min(6,(SAVE.rl||{}).best||0),6]},
  {id:'lr1', n:'The Whole Way', d:'Finish The Long Road.', g:300, p:()=>[(SAVE.rl||{}).wins||0,1]},
  {id:'lr3', n:'Old Traveller', d:'Finish The Long Road at rank 3.', g:500, p:()=>[(SAVE.rl||{}).wins||0,3]}""")
# duels carry the chosen power; both pages must know the same rules
sub("const DUEL_V = 4,", "const DUEL_V = 5,"); sub("by:MY_ID, f, hero:heroFor(f)[0],", "by:MY_ID, f, hero:heroFor(f)[0], pw:myPower(f),")
sub("  return {f, life:20, energy:0, maxEnergy:0, deck, hand:[], lanes:[null,null,null,null], grave:0, hero};", "  const pw = typeof st.pw==='string' && (POWERS[f].includes(st.pw) || st.pw===heroPower(hero[0],f)) ? st.pw : null;\n  return {f, life:20, energy:0, maxEnergy:0, deck, hand:[], lanes:[null,null,null,null], grave:0, hero, pw};")
sub("v:82, res:", "v:84, mode:G.mode||'', res:")
# saves: the newer copy wins for single things, the further one for progress
sub("        for (const k of ['decks','q','rec','streak','bestStreak','duelPaid','tutDone']) if (local[k]!==undefined) merged[k] = local[k];\n", """        for (const k of ['decks','q','rec','streak','bestStreak','duelPaid','tutDone','run','hp2','cnt','dc','hxs']) if (local[k]!==undefined) merged[k] = local[k];
        for (const k of ['camp','dcWins','dr']) if (local[k]) merged[k] = Math.max(cloud[k]||0, local[k]);
        for (const k of ['hx','hl','rl']) if (local[k]){ merged[k] = Object.assign({}, cloud[k]||{}); for (const j in local[k]) merged[k][j] = Math.max(merged[k][j]||0, local[k][j]); }
        merged.tr = Object.assign({}, cloud.tr||{}, local.tr||{}); merged.hc = [...new Set([...(cloud.hc||[]), ...(local.hc||[])])];
""")
sub("    resetOnce();\n", "    resetOnce(); hxSeed();\n")
sub("  if (data && data.G && !data.G.over && data.G.turn===0){ G = data.G;", "  hxSeed();\n  if (data && data.G && !data.G.over && data.G.turn===0){ data.G.p.forEach(p=>readyCards([...p.deck, ...p.hand, ...(p.loop||[]), ...p.lanes.filter(Boolean).map(u=>u.cardId)])); G = data.G;")
open(OUT+'/index.html', 'w').write(h); print('page', len(h)//1024, 'KB', {os.path.basename(f): os.path.getsize(f)//1024 for f in sorted(glob.glob(OUT+'/*.css'))})
