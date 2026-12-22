#!/usr/bin/env python3
# Web build v82, on top of rebalance.py's output: filters, search and quick decks, missing-card hints, attack read-outs.
# usage: web_v82.py <index.html after rebalance.py> <out>
import json, os, re, sys
here = os.path.dirname(os.path.abspath(__file__))
s = open(sys.argv[1]).read()
def sub(a, b, n=1):
    global s
    assert s.count(a) >= 1, a[:90]
    s = s.replace(a, b, n)

STR = json.load(open(here + '/strength.json'))
CORE = r"""
/* ===== v82: finding cards and building decks (Descent's card book does the same: cardlib.gd) ===== */
/* how strong each card proved over 40,000 simulated games, 1 to 10; Valley, Set and Terrain cards go by rarity */
const STR = __STR__;
const strOf = (id) => STR[id] || ({legendary:8, epic:6, rare:5}[CARDS[id].r] || 5);
const TAG_N = {rush:'Rush',guard:'Guard',flying:'Flying',reach:'Reach',armor:'Armor',shield:'Shield',drain:'Drain',renew:'Renew',kin:'Kin',undertow:'Shadowstep',burn:'Burn',poison:'Poison',freeze:'Freeze',draw:'Draw',heal:'Heal',damage:'Damage',removal:'Removal',team:'Team boost',summon:'Summons',parts:'Spare Parts',heart:'Hearts',seed:'Seeds and crops',set:'Set',terr:'Terrain',dragon:'Dragonkin',samurai:'Samurai',beast:'Beast',undead:'Undead'};
const _tagc = {};
function tagsOf(id){
  if (_tagc[id]) return _tagc[id];
  const c = CARDS[id], x = c.x||'', t = new Set(c.kw||[]), add = (re,k) => { if (re.test(x)) t.add(k); };
  if (c.eq && c.eq.kw) t.add(c.eq.kw);
  if (!/^Arrive: Cure/.test(x)){ add(/Burning/,'burn'); add(/[Pp]oison/,'poison'); }
  add(/[Ff]reeze/,'freeze'); add(/[Dd]raw/,'draw'); add(/[Hh]eal |[Gg]ain \d+ life/,'heal'); add(/[Dd]eal /,'damage');
  add(/Destroy (the|an|each) enemy|owner’s hand|Take control/,'removal'); add(/Your (other )?[A-Za-z]+ (units )?(get|gain)/,'team'); add(/[Ss]ummon/,'summon'); add(/Spare Parts/,'parts');
  add(/Heart|Gift/,'heart'); add(/Seed|Plant/,'seed');
  if (c.set) t.add('set'); if (c.terr) t.add('terr');
  const tr = tribeOf(id); if (tr) t.add(tr);
  return _tagc[id] = [...t];
}
const CF = {show:'all', cost:'', type:'', rar:'', tag:'', sort:'cost', q:''};
const cfOn = () => !!(CF.show!=='all' || CF.cost || CF.type || CF.rar || CF.tag || CF.q);
function cfClear(){ CF.show = 'all'; CF.cost = CF.type = CF.rar = CF.tag = CF.q = ''; }
const kindOf = (c) => c.t==='unit' ? 'unit' : c.t==='gear' ? 'gear' : 'spell';
function cfSearch(id){ const q = CF.q.trim().toLowerCase(); if (!q) return true; const c = CARDS[id]; return (c.n+' '+(c.x||'')+' '+tagsOf(id).map(t=>TAG_N[t]).join(' ')).toLowerCase().includes(q); }
function cfPass(id, inDeck){
  const c = CARDS[id];
  if (CF.show==='own' && !owns(id)) return false;
  if (CF.show==='miss' && owns(id)) return false;
  if (CF.show==='in' && !inDeck(id)) return false;
  if (CF.show==='out' && inDeck(id)) return false;
  if (CF.cost && Math.min(7, Math.max(1, c.c)) !== +CF.cost) return false;
  if (CF.type && kindOf(c)!==CF.type) return false;
  if (CF.rar && c.r!==CF.rar) return false;
  return !CF.tag || tagsOf(id).includes(CF.tag);
}
function cfSort(ids){
  const R = {legendary:0, epic:1, rare:2}, nm = (a,b) => CARDS[a].n.localeCompare(CARDS[b].n), co = (a,b) => CARDS[a].c-CARDS[b].c;
  const by = {cost:(a,b)=>co(a,b)||nm(a,b), best:(a,b)=>strOf(b)-strOf(a)||co(a,b)||nm(a,b), rar:(a,b)=>R[CARDS[a].r]-R[CARDS[b].r]||co(a,b)||nm(a,b), name:nm}[CF.sort];
  return ids.slice().sort(by);
}
function cfBar(ids, shows, shown){
  const sel = (k, lab, opts) => `<select data-cf="${k}" aria-label="${lab}" class="${CF[k] && !(k==='show'&&CF[k]==='all') && k!=='sort' ? 'on' : ''}">${opts.map(([v,n]) => `<option value="${v}"${String(CF[k])===String(v)?' selected':''}>${n}</option>`).join('')}</select>`;
  const have = new Set(ids.flatMap(tagsOf));
  return `<div class="cfbar"><input type="search" data-cf="q" value="${esc(CF.q)}" placeholder="Search name or ability" aria-label="Search cards" autocomplete="off">
    ${sel('show','Show',shows)}${sel('cost','Cost',[['','Any cost'],...[1,2,3,4,5,6,7].map(n=>[n,'Costs '+n+(n===7?'+':'')])])}${sel('type','Type',[['','Any type'],['unit','Units'],['spell','Spells'],['gear','Gear']])}
    ${sel('rar','Rarity',[['','Any rarity'],['rare','Rare'],['epic','Epic'],['legendary','Legendary']])}${sel('tag','Ability',[['','Any ability'],...Object.keys(TAG_N).filter(t=>have.has(t)).map(t=>[t,TAG_N[t]])])}${sel('sort','Sort',[['cost','Sort: cost'],['best','Sort: strongest'],['rar','Sort: rarity'],['name','Sort: name']])}
    <span class="cfn"><b id="cfn">${shown}</b> shown</span>${cfOn() ? '<button class="rchip" data-act="cfclear">Clear filters</button>' : ''}</div>`;
}
document.addEventListener('change', (e) => { const k = e.target && e.target.dataset && e.target.dataset.cf; if (!k || k==='q') return; CF[k] = e.target.value; ovRev++; render(); const el = document.querySelector(`[data-cf="${k}"]`); if (el) el.focus({preventScroll:true}); });
/* typing only hides and shows what's already there, so the box keeps its cursor */
document.addEventListener('input', (e) => { if (!e.target || !e.target.dataset || e.target.dataset.cf!=='q') return; CF.q = e.target.value; let n = 0; document.querySelectorAll('.cgrid .pickc').forEach(b => { const ok = cfSearch(b.dataset.id); b.hidden = !ok; if (ok) n++; }); const c = document.getElementById('cfn'); if (c) c.textContent = n; });

const RITE = (id) => CARDS[id].tribal || null;
function topTribe(ids){ const n = {}; ids.forEach(id => { const t = tribeOf(id); if (t) n[t] = (n[t]||0)+1; }); return Object.entries(n).sort((a,b)=>b[1]-a[1])[0] || ['',0]; }
const BUILD_T = {best:'The strongest fifteen, with room left for cheap ones.', curve:'A bit of everything, spread evenly over the costs.', rush:'Rush, fliers and damage. Win early.', guard:'Guards, shields and healing. Win late.'};
function buildScore(id, kind, tribe){
  const c = CARDS[id], t = tagsOf(id), h = (...k) => k.some(x => t.includes(x)); let v = strOf(id);
  if (kind==='rush'){ v += (h('rush')?3:0)+(h('flying')?2:0)+(h('damage')?1.5:0)+(h('burn')?1:0)+(h('team')?1:0)-Math.max(0,c.c-3)*1.3; if (c.t==='unit') v += c.a-c.c; }
  if (kind==='guard'){ v += (h('guard')?3.5:0)+(h('armor','shield')?2:0)+(h('heal','renew','drain')?1.5:0)+(h('removal','freeze')?1:0); if (c.t==='unit') v += (c.h-c.c)*.6; }
  if (kind==='tribe') v += (h(tribe)?6:0)+(RITE(id)===tribe?4:0);
  return v;
}
function quickBuild(own, kind){
  const tribe = topTribe(own)[0], o = own.slice().sort((a,b) => buildScore(b,kind,tribe)-buildScore(a,kind,tribe) || a.localeCompare(b));
  const room = {best:[3,4,4,4,3,3,3], curve:[2,3,3,3,2,1,1], rush:[4,5,5,3,1,1,0], guard:[2,4,4,4,3,2,2], tribe:[3,5,5,4,3,2,2]}[kind], used = Array(7).fill(0), out = [];
  for (let pass=0; pass<2; pass++) for (const id of o){ if (out.length>=MAX_SPECIAL) break; const b = Math.min(7, Math.max(1, CARDS[id].c))-1; if (out.includes(id) || (!pass && used[b]>=room[b])) continue; out.push(id); used[b]++; }
  return out;
}
/* the thirty cards as numbers, and the one thing most worth knowing about them */
function deckRead(f, sp, auto){
  const n = Math.min(sp.length, MAX_SPECIAL), w = sp.length>MAX_SPECIAL ? MAX_SPECIAL/sp.length : 1, base = [...new Set(DECKS[f])], bw = (DECK_SIZE-n)/base.length;
  const r = {cur:Array(8).fill(0), n, unit:0, spell:0, gear:0, avg:0, tags:{}};
  [[sp,w],[base,bw]].forEach(([ids,q]) => ids.forEach(id => { const c = CARDS[id]; r.cur[Math.min(7,Math.max(1,c.c))] += q; r[kindOf(c)] += q; r.avg += c.c*q/DECK_SIZE; tagsOf(id).forEach(t => r.tags[t] = (r.tags[t]||0)+q); }));
  const T = (t) => Math.round(r.tags[t]||0), lone = auto ? null : sp.find(id => RITE(id) && T(RITE(id))<6);
  r.tip = lone ? `${CARDS[lone].n} wants more ${TRIBE_NAMES[RITE(lone)]}: you have about ${T(RITE(lone))}.`
    : !auto && sp.length < Math.min(MAX_SPECIAL, allowedIn(f).length) ? `Room for ${Math.min(MAX_SPECIAL, allowedIn(f).length)-sp.length} more of your cards.`
    : r.cur[1]+r.cur[2] < 7 ? 'Slow to start: few cards cost 1 or 2.' : r.cur[6]+r.cur[7] > 7 ? 'Top-heavy: a lot of cards cost 6 or more.' : r.unit < 16 ? 'Thin on units: lanes may stand empty.' : r.avg < 2.4 ? 'Cheap and quick. It runs out of steam late on.' : 'Well balanced: something to play on every turn.';
  return r;
}
/* where a missing card comes from, in plain numbers */
function findHint(id){
  const c = CARDS[id], p = (RARITY_ODDS.find(x=>x[0]===c.r)||[0,.1])[1], same = COLLECT.filter(x=>CARDS[x].r===c.r).length, per = Math.max(1, Math.round(same/(3*p)));
  const cost = CRAFT_COST[c.r], short = cost-SAVE.gold, g = LEVELS[rivalLevel].g;
  return `Not found yet. A pack might hold it (about 1 in ${per}), or craft it for ${cost} gold${short>0 ? `: ${short} more, or ${Math.ceil(short/g)} win${Math.ceil(short/g)===1?'':'s'} against ${/^E/.test(LEVELS[rivalLevel].n)?'an':'a'} ${LEVELS[rivalLevel].n} Rival` : ''}.`;
}
/* what attacking now would do, and what's coming back */
function lookAhead(){
  if (!G || G.terrain || setsOf(1).length || G.over) return {win:false, inc:0};
  const A = simBoard(), Z = simBoard(), me = G.p[0].life;
  simAttack(A, 0, l => { const u = G.p[0].lanes[l]; return !!u && u.ready && !u.hold; });
  let inc = 0; [0,1,2,3].forEach(l => { const u = Z.lanes[1][l]; if (u && !u.frozen && u.atk>0 && simTarget(Z,1,l)<0) inc += u.atk; });
  return {win:A.life[1]<=0, inc};
}
"""
sub("let dbF = null, dbMsg = '';", CORE.replace('__STR__', json.dumps(STR, separators=(',', ':'))) + "let dbF = null, dbMsg = '', colF = null;")

# ---- the deck screen
a = s.index("function decksHTML(){"); b = s.index("function dbAct(a, id){")
s = s[:a] + r"""function decksHTML(){
  const f = FACTIONS[dbF] ? dbF : lastFaction, F = FACTIONS[f];
  const own = allowedIn(f), custom = Array.isArray((SAVE.decks||{})[f]), picks = custom ? SAVE.decks[f].filter(id => own.includes(id)) : [];
  const n = custom ? picks.length : Math.min(MAX_SPECIAL, own.length), all = !custom && own.length<=MAX_SPECIAL;
  const inD = (id) => custom ? picks.includes(id) : all, shown = cfSort(own.filter(id => cfPass(id, inD)));
  const R = deckRead(f, custom ? picks : own, !custom), top = Math.max(...R.cur, 1);
  const tabs = Object.entries(FACTIONS).map(([k,X]) => `<button class="rchip f-${k}${k===f?' on':''}" data-act="dbfac" data-f="${k}" aria-pressed="${k===f}">${X.n}</button>`).join('');
  const lead = !own.length ? `You don’t own any ${F.n} special cards yet, so this deck is 30 starter cards. Open packs to find some.`
    : custom ? `<b>${picks.length} of ${MAX_SPECIAL}</b> special cards chosen. ${DECK_SIZE - picks.length} starter cards fill the rest of the 30.`
    : `<b>Auto deck.</b> Each game takes ${n} of your ${own.length} ${F.n} special cards${own.length>MAX_SPECIAL ? ' at random' : ''}, and starter cards fill the rest. Tap cards to choose your own.`;
  const tt = topTribe(own), quick = [['best','Strongest'],['curve','Balanced'],['rush','Fast'],['guard','Wall'],...(tt[1]>=3 ? [['tribe',TRIBE_NAMES[tt[0]]]] : []),...(f==='valley' ? [['hearts','Hearts'],['crops','Crops']] : [])];
  const tagl = Object.entries(R.tags).filter(([t,v]) => v>=1.5 && TAG_N[t]).sort((x,y)=>y[1]-x[1]).slice(0,7).map(([t,v]) => `<span>${TAG_N[t]} <b>${Math.round(v)}</b></span>`).join('');
  return `<div class="ov f-${f}"><div class="ov-top"><h2>Decks</h2><button class="btn" data-act="title">Back</button></div>
    <div class="rpick" role="group" aria-label="Faction">${tabs}</div>
    <section><div class="fac-h"><h3>${F.n}</h3><span>${DECK_SIZE} cards · ${n} special</span></div>
      <p class="small" style="margin:0 0 4px">Energy cost of the deck</p>
      <div class="curve" role="img" aria-label="Cards at each energy cost">${[1,2,3,4,5,6,7].map(c => `<div><u>${Math.round(R.cur[c])}</u><i style="--f:${(R.cur[c]/top).toFixed(3)}"></i>${c===7?'7+':c}</div>`).join('')}</div>
      <p class="dread">${Math.round(R.unit)} units, ${Math.round(R.spell)} spells, ${Math.round(R.gear)} gear. Average cost ${R.avg.toFixed(1)}.</p><div class="dtags">${tagl}</div><p class="dtip">${esc(R.tip)}</p></section>
    ${own.length ? `<div class="rpick" role="group" aria-label="Quick decks"><span>Quick deck</span>${quick.map(([k,l]) => `<button class="rchip" data-act="dbpre" data-id="${k}">${l}</button>`).join('')}</div>${cfBar(own, [['all','All my cards'],['in','In the deck'],['out','Not in the deck']], shown.filter(cfSearch).length)}` : ''}
    <section><div class="cgrid dbgrid${custom||all?'':' auto'}">${shown.map(id => { const on = inD(id); return `<button class="pickc${on?' on':''}" data-act="dbpick" data-id="${id}"${cfSearch(id)?'':' hidden'} aria-pressed="${on}" aria-label="${esc(CARDS[id].n)}${on?', in deck':''}">${on?'<span class="intag">In deck</span>':''}${faceHTML(id)}</button>`; }).join('')}</div>
      ${own.length && !shown.length ? '<p class="small">Nothing matches those filters.</p>' : ''}
      ${ownedIn(f).length < (POOL[f]||[]).length ? `<p class="small" style="margin-top:12px">${(POOL[f]||[]).length - ownedIn(f).length} more ${F.n} cards to find. <button class="lnk" data-act="colmiss" data-f="${f}">See what’s missing</button></p>` : ''}</section>
    <div class="craftbar"><p>${dbMsg ? `<span class="ok">${esc(dbMsg)}</span>` : lead}${bannerOf(f) ? `<br><b>Commander ${esc(heroFor(f)[1])}</b> also carries the <b>${FACTIONS[bannerOf(f)].n}</b> banner: up to ${MAX_SPLASH} of its special cards can join this deck.` : ''}</p>${custom ? `<div class="ov-btns" style="margin:0"><button class="btn" data-act="dbclear" ${picks.length?'':'disabled'}>Clear</button><button class="btn" data-act="dbauto">Back to auto</button></div>` : ''}</div>
  </div>`;
}
""" + s[b:]
# quick decks replace the old preset scoring; Hearts and Crops stay as they were
a = s.index("    const RW = {legendary:3, epic:2, rare:1};"); b = s.index("    const first = (PRE[id]||[])")
s = s[:a] + "    if (BUILD_T[id] || id==='tribe') PRE[id] = quickBuild(own, id);\n" + s[b:]
a = s.index("dbMsg = ({hearts:'Hearts deck"); b = s.index("[id]; sfx('flip', .45);", a)
s = s[:a] + "dbMsg = ({hearts:'Hearts deck: Hearts, Gifts and Seeds first.', crops:'Crops deck: plant early, harvest big.', tribe:`Built round your ${TRIBE_NAMES[topTribe(own)[0]]}.`, ...BUILD_T})" + s[b:]
sub("    const cur = Array.isArray(decks[f]) ? decks[f].filter(x => own.includes(x)) : [];\n    if (cur.includes(id))", "    /* with fifteen or fewer they're all in already, so the first tap takes one out */\n    const cur = Array.isArray(decks[f]) ? decks[f].filter(x => own.includes(x)) : own.length<=MAX_SPECIAL ? own.slice() : [];\n    if (cur.includes(id))")

# ---- the collection
a = s.index("function collectionHTML(){"); b = s.index("function craftBar(){")
s = s[:a] + r"""function collectionHTML(){
  const total = COLLECT.filter(owns).length, f = FACTIONS[colF] ? colF : lastFaction, F = FACTIONS[f], pool = POOL[f]||[];
  const shown = cfSort(pool.filter(id => cfPass(id, () => false)));
  return `<div class="ov f-${f}"><div class="ov-top"><h2>Collection</h2><button class="btn" data-act="title">Back</button></div>
    <p class="small">${UNLOCK_ALL ? `Every card is unlocked for now, for every player.` : `<b>${total} of ${COLLECT.length}</b> found.`} Tap a card to read it, see where it comes from, or craft it. Starter cards are always in your deck and aren’t shown here.</p>
    <div class="rpick coltabs" role="group" aria-label="Faction">${Object.entries(FACTIONS).map(([k,X]) => `<button class="rchip f-${k}${k===f?' on':''}" data-act="colfac" data-f="${k}" aria-pressed="${k===f}">${X.n} <small>${ownedIn(k).length}/${(POOL[k]||[]).length}</small></button>`).join('')}</div>
    <div class="colbar" role="img" aria-label="${ownedIn(f).length} of ${pool.length} ${F.n} cards found"><i style="width:${(100*ownedIn(f).length/Math.max(1,pool.length)).toFixed(1)}%"></i></div>
    ${cfBar(pool, [['all','All cards'],['own','Found'],['miss','Missing']], shown.filter(cfSearch).length)}
    <section><div class="cgrid">${shown.map(id=>`<button class="pickc${craftSel===id?' on':''}" data-act="pick" data-id="${id}"${cfSearch(id)?'':' hidden'} aria-label="${esc(CARDS[id].n)}${owns(id)?'':', missing'}">${faceHTML(id, owns(id) ? '' : 'locked')}</button>`).join('')}</div>${shown.length ? '' : `<p class="small">${CF.show==='miss' && ownedIn(f).length===pool.length ? `You’ve found every ${F.n} card.` : 'Nothing matches those filters.'}</p>`}</section>
    <div class="craftbar">${craftBar()}</div>
  </div>`;
}
""" + s[b:]
a = s.index("  const c = CARDS[craftSel], cost = CRAFT_COST[c.r];"); b = s.index("}", s.index("Craft for ${cost} gold</button>`;") + 30)
s = s[:a] + r"""const c = CARDS[craftSel], cost = CRAFT_COST[c.r], what = `<b>${esc(c.n)}</b> · ${c.r[0].toUpperCase()+c.r.slice(1)}${c.t==='unit'?` ${c.a}/${c.h}`:''} · costs ${c.c}<span class="cfx">${esc([(c.kw||[]).map(k=>KW[k].n).join(', '), c.x].filter(Boolean).join('. ')) || 'No special text.'}</span>`;
  if (owns(craftSel)) return `<p>${what}<span class="cfs">You have this one. Strength ${strOf(craftSel)} of 10.</span></p><button class="btn" data-act="decks">Decks</button>`;
  return `<p>${what}<span class="cfs">${findHint(craftSel)}</span></p><div class="ov-btns" style="margin:0"><button class="btn" data-act="packs">Packs</button><button class="btn primary" data-act="craft" ${SAVE.gold<cost?'disabled':''}>Craft: ${cost} gold</button></div>`;
""" + s[b:]
sub("Tap a card to craft it. <b>Rare", "Tap a card to read it or craft it. <b>Rare")
sub("  if (a==='pick'){ craftSel", "  if (a==='cfclear'){ cfClear(); ovRev++; return render(); }\n  if (a==='colfac'){ colF = b.dataset.f; craftSel = null; craftedMsg = ''; sfx('flip', .4); ovRev++; return render(); }\n  if (a==='colmiss'){ G = null; ov = null; screen = 'collection'; colF = b.dataset.f; cfClear(); CF.show = 'miss'; craftSel = null; craftedMsg = ''; ovRev++; return render(); }\n  if (a==='pick'){ craftSel")
sub("  if (a==='decks'){ G = null;", "  if (a==='decks'){ if (screen==='collection' && colF) dbF = colF; cfClear(); G = null;")
sub("  if (a==='collection'){ G = null;", "  if (a==='collection'){ cfClear(); G = null;")

# ---- in the game
sub("  const showAtk = my && !G.attacked && n>0;", "  const showAtk = my && !G.attacked && n>0, look = my && !G.busy ? lookAhead() : {win:false, inc:0};")
sub('title="Life">${icon(\'heart\')}${p.life}</div>`;', 'title="Life">${icon(\'heart\')}${p.life}</div>`;')
sub("  return `${pwBtn(0)}${life}\n", "  return `${pwBtn(0)}<div class=\"lifebox\">${life}${look.inc ? `<span class=\"inc${look.inc>=p.life?' bad':''}\" title=\"Damage lined up against you next turn\">−${look.inc} next</span>` : ''}</div>\n")
sub("Attack ×${n}</button>` : ''}", "${look.win ? 'Attack to win' : `Attack ×${n}`}</button>` : ''}")
sub("async function onEnd(){\n  if (!canAct()) return;\n", "async function onEnd(){\n  if (!canAct()) return;\n  /* an easy one to regret: ending the turn with an attack still in hand */\n  if (!G.attacked && attackers() && G.endAsk!==G.round && !G.tut){ G.endAsk = G.round; G.msg = 'Your ready units haven’t attacked. Tap End turn again to pass.'; sfx('flip', .4); return render(); }\n")

# ---- odds and ends
sub("  {id:'d1',  n:'Daily Habit'", "  {id:'co1', n:'A Proper Collection', d:'Find 100 special cards.', g:150, p:()=>[COLLECT.filter(owns).length,100]},\n  {id:'co2', n:'The Whole Book', d:'Find every special card.', g:1000, p:()=>[COLLECT.filter(owns).length,COLLECT.length]},\n  {id:'d1',  n:'Daily Habit'")
sub("const DUEL_V = 3,", "const DUEL_V = 4,")
sub(" v:69, res:", " v:82, res:")
i = s.index('</style>', s.index('<style>\n'))
s = s[:i] + r"""/* v82 */
.cfbar{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:6px;margin:0 0 14px;align-items:center}
.cfbar input{grid-column:1/-1;font-size:16px;height:40px;padding:0 12px;border-radius:10px;border:1px solid var(--line);background:var(--panel);color:var(--ink);font-family:inherit;min-width:0}
.cfbar select{height:40px;padding:0 6px;border-radius:10px;border:1px solid var(--line);background:var(--panel);color:var(--ink);font:600 14px/1 inherit;font-family:inherit;min-width:0;width:100%}
.cfbar select.on{border-color:var(--brass);color:var(--brass)}
.cfbar input:focus-visible,.cfbar select:focus-visible{outline:2px solid var(--brass);outline-offset:1px}
.cfn{font-size:13px;color:var(--muted)}.cfbar .rchip{grid-column:3;height:34px}
.pickc[hidden]{display:none}
.coltabs small{font-weight:600;opacity:.8;font-variant-numeric:tabular-nums}
.colbar{height:6px;border-radius:3px;background:color-mix(in oklab,var(--ink) 12%,transparent);overflow:hidden;margin:0 0 12px}.colbar i{display:block;height:100%;background:var(--fc)}
.cfx{display:block;margin-top:2px}.cfs{display:block;margin-top:3px;color:var(--muted)}
.curve{height:74px}.curve u{text-decoration:none;color:var(--ink);font-size:11px}.curve i{height:calc((100% - 32px) * var(--f))}
.dread{margin:8px 0 6px;font-size:14px}.dtags{display:flex;flex-wrap:wrap;gap:4px 12px;font-size:13px;color:var(--muted)}.dtags b{color:var(--ink)}.dtip{margin:6px 0 0;font-size:14px;color:var(--brass);font-weight:600}
.lnk{padding:0;color:var(--brass);font:inherit;font-weight:700;text-decoration:underline;text-underline-offset:2px;background:none;border:0;cursor:pointer}
.lifebox{display:grid;justify-items:start;margin-left:6px}.inc{font-size:11px;font-weight:700;line-height:1;color:var(--muted);white-space:nowrap}.inc.bad{color:var(--ember)}
/* the words on a card sit on their own dark plate, clear of the frame */
.card .c-txt,.card.big .c-txt,#hand .card .c-txt{left:9.5%;right:9.5%;top:66.5%;height:auto;max-height:22.5%;padding:2px 4px 3px;border-radius:4px;background:#070b0ee6;color:#f3ead6;text-align:center;-webkit-line-clamp:3}
.card.big .c-txt,#hand .card .c-txt{font-size:8.2cqw;line-height:1.12}
.card .c-txt:empty{display:none}
/* a computer or a Deck: the whole hand on one row, and room for the board */
@media (min-width:900px) and (min-height:560px){
  #app{max-width:1100px}
  #hand{grid-template-columns:repeat(8,minmax(0,1fr));--hcw:calc((min(100vw,1100px) - 32px - 6px - 42px) / 8)}
  .row{max-height:clamp(92px,24vh,200px)}
  .ov:has(.cgrid){max-width:900px}
  .cfbar{grid-template-columns:repeat(6,minmax(0,1fr))}
}
""" + s[i:]
if 'claude:search' not in s:
    m = re.search(r'</title>', s)
    assert m
    s = s[:m.end()] + '<meta name="claude:search" content="Summonforge, a four-lane fantasy trading card game with pixel art. Pick a faction, build a deck of 30, play units, spells and gear against a rival or a friend online, open packs, craft missing cards and follow a campaign. A collectible card battler like Hearthstone or Magic Arena, with every card earned by playing.">' + s[m.end():]
open(sys.argv[2], 'w').write(s)
print('web v82 written', len(s))
