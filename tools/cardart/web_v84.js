/* ===== v84: boons, campaign champions, hero levels, The Long Road ===== */
const BOSS = MODES.bosses, BOON = MODES.boons, ROAD = MODES.road, REVENTS = MODES.events;
const hasB = (p,b) => !!(p && p.boons && p.boons.includes(b));
const pwCost = (p) => Math.max(0, CARDS[powerOf(p)].c - (hasB(p,'thrift') ? 1 : 0));
const bestUnit = (s,ok) => { let b=-1, bv=-1; eachUnit(s,(u,l)=>{ if ((!ok || ok(u)) && val(u)>bv){ bv = val(u); b = l; } }); return b; };
const freeLane = (s) => { const l = [1,2,0,3].find(x=>!G.p[s].lanes[x]); return l==null ? -1 : l; };
let boonPeek = null;
const boonText = (b) => BOON[b].x || BOON[b].r.replace(/^Your /,'The Rival’s ').replace(/\byour\b/g,'its');
const boonFX = (s,b) => fx(`h-${s}`, BOON[b].n, 'buff');
/* always-on effects a player carries into a game: a champion's own rule, or relics from the road */
function boonStart(s){
  const p = G.p[s]; p.bs ||= {}; if (!p.boons) return;
  if (hasB(p,'spark')) p.maxEnergy += 1;
  if (hasB(p,'scout')) draw(s,1);
  if (hasB(p,'litter')) for (let i=0;i<2;i++){ const l = freeLane(s); if (l>=0) summon(s,l,'critter'); }
}
function boonTurn(s){
  const p = G.p[s]; if (!p.boons) return; const bs = (p.bs ||= {}), t = p.turns||0;
  bs.first = false; bs.fell = false;
  if (hasB(p,'web') && t%3===0){ const l = freeLane(s); if (l>=0){ summon(s,l,'spiderling'); boonFX(s,'web'); } }
  if (hasB(p,'bulwark') && t%2===0){ const l = bestUnit(s, u=>!u.shield); if (l>=0){ const u = p.lanes[l]; u.shield = true; if (!u.kw.includes('shield')) u.kw.push('shield'); fx(uk(s,l),'Shield','buff'); } }
  if (hasB(p,'gale') && t%4===0){ const l = bestUnit(1-s); if (l>=0){ slashFX(uk(1-s,l),'water'); bounce(1-s,l,s); boonFX(s,'gale'); } }
  if (hasB(p,'harvest') && !bs.harv && p.life<=15 && p.lanes.some(u=>u&&u.hp>0)){ bs.harv = true; boonFX(s,'harvest'); eachUnit(s,(u,l)=>{ u.atk+=2; u.hp+=2; u.maxHp+=2; fx(uk(s,l),'+2/+2','buff'); }); }
  if (hasB(p,'leech') && p.lanes.filter(u=>u&&u.hp>0).length>=3) heal(s,1);
}
function boonSummon(s,u){
  const p = G.p[s]; if (!p.boons) return; const bs = (p.bs ||= {});
  if (hasB(p,'kindled') && !bs.first){ bs.first = true; u.atk += 1; }
  if (hasB(p,'vanguard') && !bs.van){ bs.van = true; u.shield = true; if (!u.kw.includes('shield')) u.kw.push('shield'); }
  if (hasB(p,'padded') && CARDS[u.cardId].c<=2){ u.hp += 1; u.maxHp += 1; }
}
function boonFall(s,l,u){
  const p = G.p[s]; if (!hasB(p,'risen') || p.lanes[l] || u.cardId==='thrall') return; const bs = (p.bs ||= {});
  if (!bs.fell){ bs.fell = true; summon(s,l,'thrall'); fx(uk(s,l),'Rises again','buff'); }
}
function boonSave(){ G.p.forEach((p,s)=>{ if (p.life<=0 && hasB(p,'feather') && !p.bs.feather){ p.bs.feather = true; p.life = 10; fx(`h-${s}`,'Phoenix Feather!','heal'); G.msg = 'The Phoenix Feather burns bright'; } }); }
/* a road deck starts again when it runs out: everything not in hand or on the table */
function reloop(p){ const out = p.loop.slice(); [...p.hand, ...p.lanes.filter(Boolean).map(u=>u.cardId)].forEach(id=>{ const i = out.indexOf(id); if (i>=0) out.splice(i,1); }); p.deck = shuffle(out); }
/* a trained card: the same card, a little better */
const aid = (id) => id.endsWith('_p') ? id.slice(0,-2) : id;
const canTrain = (id) => !id.endsWith('_p') && (CARDS[id].t==='unit' || CARDS[id].t==='gear' || CARDS[id].c>0);
function plus(id){
  const b = aid(id), k = b+'_p'; if (CARDS[k] || !CARDS[b]) return k;
  const c = CARDS[b], n = Object.assign({}, c, {n:c.n+' +'}); delete n._tr;
  if (c.t==='unit'){ n.a = c.a+1; n.h = c.h+1; } else if (c.c>0) n.c = c.c-1; else if (c.eq) n.eq = Object.assign({}, c.eq, {a:c.eq.a+1});
  CARDS[k] = n; ART[k] = ART[b]; ID_OF = null; return k;
}
const readyCards = (ids) => (ids||[]).forEach(id => { if (typeof id==='string' && id.endsWith('_p')) plus(id); });

/* ---------- champions ---------- */
const bossOpts = (i, life, lvl, more) => { const b = BOSS[i]; return Object.assign({rf:b.f, lvl, rlife:life, rhero:[b.id,b.n], rboons:[b.boon], rpw:b.pw, rspec:b.sp}, more||{}); };
const campLife = (i) => (CAMP[i].lvl===2 ? HARD_LIFE : 20) + CAMP[i].life;
const heroics = () => SAVE.hc||[];
function bossCard(i){ const id = BOSS[i].card; if (!id || owns(id)) return; SAVE.owned[id] = (SAVE.owned[id]||0) + 1; G.extra.push(`${CARDS[id].n} joins your collection.`); }
const boonChip = (s) => { const p = G.p[s]; return !p.boons || !p.boons.length ? '' : s===1 ? p.boons.map(b=>`<button class="boon" data-act="boon" data-b="${b}"><i class="rl a-rl_${b}"></i>${esc(BOON[b].n)}</button>`).join('') : ''; };

/* ---------- hero levels ---------- */
const HLV = [0,5,15,30,50], HLT = ['', '+50 gold', 'a second hero power', 'a free pack', 'a gold frame, and every power in the deck'];
const heroXp = (id) => (SAVE.hx||{})[id]||0;
const lvAt = (x) => HLV.filter(n=>x>=n).length;
const heroLv = (id) => lvAt(heroXp(id));
function pwChoices(id,f){
  const own = heroPower(id,f), all = POWERS[f], lv = heroLv(id); if (lv<3) return [own];
  if (lv>=5) return [own, ...all.filter(x=>x!==own)];
  const rest = all.filter(x=>x!==own), h = [...id].reduce((a,c)=>(a*31+c.charCodeAt(0))>>>0, 7); return [own, rest[h%rest.length]];
}
const myPower = (f) => { const id = heroFor(f)[0], p = (SAVE.hp2||{})[id]; return p && pwChoices(id,f).includes(p) ? p : heroPower(id,f); };
function heroGain(n){
  const h = G.p[0].hero; if (!h || !n) return; const id = h[0], hx = (SAVE.hx ||= {}), hl = (SAVE.hl ||= {}), was = heroLv(id); hx[id] = (hx[id]||0) + n; G.hxp = {id, n, was};
  for (let L=(hl[id]||1)+1; L<=heroLv(id); L++){ hl[id] = L; if (L===2) SAVE.gold += 50; if (L===4) SAVE.packs += 1; (G.extra ||= []).push(`${h[1]} is level ${L}: ${HLT[L-1]}.`); }
}
function hxSeed(){ if (SAVE.hxs) return; SAVE.hxs = 1; const n = Math.min(12, Math.floor((SAVE.wins||0)/3)); if (n) Object.keys(FACTIONS).forEach(f=>{ const id = (SAVE.heroes||{})[f]; if (id) (SAVE.hx ||= {})[id] = Math.max(heroXp(id), n); }); }
const xpBar = (id) => { const x = heroXp(id), L = lvAt(x), a = HLV[L-1], b = HLV[L]; return `<div class="hxp"><b>Level ${L}</b><div class="qbar"><i style="--w:${b ? Math.round(100*(x-a)/(b-a)) : 100}%"></i></div><small>${b ? `${b-x} more for ${HLT[L]}` : 'Top level'}</small></div>`; };
const heroPanel = (f) => { const [id,n] = heroFor(f), lv = heroLv(id), on = myPower(f), ch = pwChoices(id,f); return `<div class="hpan"><span class="hero-art f-${f} a-${id}${lv>=5?' gold':''}"></span><div><b class="hpan-n">${esc(n)}</b>${xpBar(id)}<div class="pwc" role="group" aria-label="Hero power">${ch.map(p=>`<button class="rchip f-${f}${p===on?' on':''}" data-act="heropw" data-h="${id}" data-p="${p}" aria-pressed="${p===on}">${icon(CARDS[p].i)}${esc(CARDS[p].n)}</button>`).join('')}${lv<3?'<small>Second power at level 3</small>':''}</div></div></div>`; };

/* ---------- The Long Road ---------- */
let RV8 = {deck:false, quit:false};
const R = () => SAVE.run;
const pick1 = (a) => a[Math.floor(Math.random()*a.length)];
const roadMax = () => Math.min(ROAD.ranks, ((SAVE.rl||{}).wins||0) + 1);
function roadMap(){
  const m = []; let camps = 0;
  for (let r=0;r<ROAD.rows;r++){
    if (r===ROAD.rows-1){ m.push([{l:1,t:'boss',b:4+Math.floor(Math.random()*4)}]); continue; }
    if (r===ROAD.mid){ m.push([{l:1,t:'boss',b:Math.floor(Math.random()*4)}]); continue; }
    if (r===ROAD.camp){ m.push([{l:1,t:'camp'}]); continue; }
    const lanes = r===0 || Math.random()<.55 ? [0,1,2] : pick1([[0,1],[0,2],[1,2]]);
    const used = [];
    m.push(lanes.map(l=>{
      let t = 'fight';
      if (r>0){ const w = {fight:42, event:22, elite:r>=3?17:0, camp:r>=3 && r!==ROAD.camp-1 && camps<3?13:0, chest:r>=2?9:0}; used.forEach(u=>{ if (u!=='fight') w[u] = 0; else w.fight = 18; }); let q = Math.random()*Object.values(w).reduce((a,b)=>a+b,0); for (const k in w){ q -= w[k]; if (q<0){ t = k; break; } } }
      used.push(t); if (t==='camp') camps++;
      return t==='event' ? {l,t,e:pick1(REVENTS).id} : {l,t};
    }));
  }
  if (!m[1].some(n=>n.t==='fight')) m[1][0] = {l:m[1][0].l, t:'fight'};
  return m;
}
function roadDeck(f){
  const st = [...new Set(DECKS[f])], out = [], take = (ok,n) => { const a = shuffle(st.filter(id=>ok(CARDS[id]) && !out.includes(id))); for (let i=0;i<n && a.length;i++) out.push(a.pop()); };
  take(c=>c.t==='unit'&&c.c<=2,4); take(c=>c.t==='unit'&&c.c===3,2); take(c=>c.t==='unit'&&c.c>=4&&c.c<=5,1); take(c=>c.t!=='unit',2);
  take(c=>c.t==='unit'&&c.c<=4,10-out.length);
  const rare = shuffle((POOL[f]||[]).filter(id=>CARDS[id].t==='unit'&&CARDS[id].r==='rare'&&CARDS[id].c<=3)); return out.concat(rare.slice(0, 12-out.length));
}
function roadNew(f, rank){
  SAVE.run = {v:1, f, hero:heroFor(f)[0], pw:myPower(f), rank, life:ROAD.start, max:ROAD.start, row:-1, lane:1, path:[], map:roadMap(), deck:roadDeck(f), relics:[], st:'map', wins:0};
}
const roadNode = (r) => r.row<0 ? null : r.map[r.row].find(n=>n.l===r.lane);
const roadOpen = (r) => { const nx = r.map[r.row+1]; if (r.st!=='map' || !nx) return []; if (r.row<0 || nx.length===1 || r.map[r.row].length===1) return nx.map(n=>n.l); return nx.filter(n=>Math.abs(n.l-r.lane)<=1).map(n=>n.l); };
const RAR = ['rare','epic','legendary'];
function roadCard(f, tier, not){
  const q = Math.random(), r = tier>=2 ? (q<.8?1:2) : tier===1 ? (q<.5?0:q<.9?1:2) : (q<.7?0:q<.95?1:2);
  const ok = (POOL[f]||[]).filter(id=>CARDS[id].r===RAR[r] && !(not||[]).includes(id)); return pick1(ok.length ? ok : POOL[f]);
}
const roadOffer = (r, tier) => { const o = []; for (let i=0;i<(r.relics.includes('atlas')?4:3);i++) o.push(roadCard(r.f, tier, o)); return o; };
const RELICS = Object.keys(BOON);
const roadRelics = (r, n) => shuffle(RELICS.filter(b=>!r.relics.includes(b))).slice(0,n);
const roadHeal = (r,n) => { r.life = Math.max(1, Math.min(r.max, r.life+n)); };
function takeRelic(r,b){ r.relics.push(b); if (b==='heart'){ r.max += 5; r.life += 5; } }
/* what is still owed at this stop: cards, relics, training. When the list is empty the road opens again. */
function roadStep(r){
  r.pick = null; r.offer = null; r.roff = null;
  const q = (r.todo ||= []).shift();
  if (!q){ r.st = 'map'; return; }
  const [k,n] = q;
  if (k==='life') roadHeal(r,n); else if (k==='max'){ r.max += n; r.life += n; } else if (k==='gold') SAVE.gold += n;
  else if (k==='rand'){ const c = roadCard(r.f, n); r.deck.push(c); r.got = c; }
  else if (k==='card'){ r.st = 'card'; r.offer = roadOffer(r,n); return; }
  else if (k==='relic'){ r.roff = roadRelics(r, n||2); if (r.roff.length){ r.st = 'relic'; return; } }
  else if (k==='train'||k==='cut'||k==='copy'){ const left = r.deck.some(id=>k!=='train'||canTrain(id)); if (left && !(k==='cut' && r.deck.length<=8)){ if (n>1) r.todo.unshift([k,n-1]); r.st = 'pick'; r.pick = k; return; } }
  roadStep(r);
}
function roadGo(l){
  const r = R(); if (!r || !roadOpen(r).includes(l)) return;
  r.row++; r.lane = l; r.path.push(l); r.got = null; const n = roadNode(r); RV8.deck = false;
  if (n.t==='fight'||n.t==='elite'||n.t==='boss'){ n.f ||= pick1(Object.keys(FACTIONS).filter(f=>f!==r.f)); if (n.t==='elite') n.b2 ||= pick1(['web','kindled','bulwark','litter','risen','thrift','padded','vanguard']); n.h ??= Math.floor(Math.random()*99); r.st = 'fight'; persist(); return roadFight(); }
  if (n.t==='camp') r.st = 'camp';
  if (n.t==='chest'){ r.todo = [['relic',2]]; roadStep(r); }
  if (n.t==='event') r.st = 'event';
  sfx('move'); persist(); ovRev++; render(); roadView();
}
function roadFight(){
  const r = R(), n = roadNode(r); if (!r || !n) return; readyCards(r.deck);
  const lifeUp = ROAD.ranklife*(r.rank-1), last = r.row===ROAD.rows-1;
  const me = {mode:'run', deck:r.deck, plife:r.life, hero:HERO_OPTS[r.f].find(h=>h[0]===r.hero), pw:r.pw, boons:r.relics.filter(b=>!(b==='feather'&&r.feather))};
  if (n.t==='boss') return startGame(r.f, bossOpts(n.b, (last?ROAD.endlife:ROAD.midlife)+lifeUp, last||r.rank>=3?2:1, me));
  const el = n.t==='elite', sp = shuffle([...(POOL[n.f]||[])]).slice(0, Math.min(15, 2+r.row+(el?3:0)+r.rank-1)), H = HERO_OPTS[n.f];
  startGame(r.f, Object.assign(me, {rf:n.f, lvl:r.rank>=4||(r.row>=8&&el)?2:r.row<3&&r.rank<3?0:1, rlife:Math.round(ROAD.base+ROAD.step*r.row)-(r.row<2?2:0)+lifeUp+(el?ROAD.elite[0]:0), rspec:sp, rhero:H[n.h%H.length], rboons:el?[n.b2]:null}));
}
function runSettle(){
  const r = R(), won = G.over==='win'; G.extra = []; G.reward = won ? ROAD.gold : 0; SAVE.gold += G.reward;
  questBump('games',1); if (won){ questBump('win',1); questBump('winf',1,G.p[0].f); }
  if (r){
    const n = roadNode(r), rl = (SAVE.rl ||= {wins:0,best:0,runs:0});
    if (won){
      r.wins++; r.life = Math.max(1, Math.min(r.max, G.p[0].life)); if (G.p[0].bs && G.p[0].bs.feather) r.feather = 1;
      roadHeal(r, ROAD.winheal + (r.relics.includes('herbs') ? 3 : 0));
      rl.best = Math.max(rl.best, r.row+1);
      if (r.row===ROAD.rows-1){
        const g = ROAD.finish + ROAD.rank*(r.rank-1); SAVE.gold += g; SAVE.packs++; rl.runs++; rl.wins = Math.max(rl.wins, r.rank); G.extra.push(`You walked the whole Long Road at rank ${r.rank}: +${g} gold and a pack.`); if (r.rank<ROAD.ranks && rl.wins===r.rank) G.extra.push(`Rank ${r.rank+1} is open.`); SAVE.run = null; G.roadEnd = 1; heroGain(6);
      } else { r.todo = n.t==='boss' ? [['life',10],['relic',3],['card',2]] : n.t==='elite' ? [['relic',2],['card',1]] : [['card',0]]; roadStep(r); heroGain(1); }
    } else { rl.runs++; rl.best = Math.max(rl.best, r.row); G.extra.push(`Your road ends at stop ${r.row+1} of ${ROAD.rows}, after ${r.wins} win${r.wins===1?'':'s'}.`); SAVE.run = null; G.roadEnd = 1; }
  }
  checkTrophies(); ovRev++; persist();
}
const relicRow = (r) => r.relics.length ? `<div class="rrel">${r.relics.map(b=>`<button class="rlb${b==='feather'&&r.feather?' spent':''}${RV8.rl===b?' on':''}" data-act="rrel" data-b="${b}" aria-label="${esc(BOON[b].n)}"><i class="rl a-rl_${b}"></i></button>`).join('')}</div>${RV8.rl && r.relics.includes(RV8.rl) ? `<p class="small rlt"><b>${esc(BOON[RV8.rl].n)}.</b> ${esc(BOON[RV8.rl].r)}${RV8.rl==='feather'&&r.feather?' Already used.':''}</p>` : ''}` : '';
const roadBar = (r) => { const h = HERO_OPTS[r.f].find(x=>x[0]===r.hero)||HERO_OPTS[r.f][0]; return `<div class="rbar f-${r.f}"><span class="hero-art f-${r.f} a-${h[0]}"></span><div class="rbar-t"><b>${esc(h[1])}</b><small>${FACTIONS[r.f].n} · Rank ${r.rank}</small></div><span class="life${r.life<=7?' low':''}">${icon('heart')}${r.life}<small>/${r.max}</small></span><button class="btn" data-act="rdeck" aria-pressed="${RV8.deck}">${RV8.deck?'Close':`Deck ${r.deck.length}`}</button></div>${relicRow(r)}`; };
const rCard = (id, act, i) => { readyCards([id]); return `<button class="rpk" data-act="${act}" data-i="${i}" aria-label="${esc(CARDS[id].n)}">${faceHTML(id)}</button>`; };
const deckSorted = (r) => r.deck.map((id,i)=>[id,i]).sort((a,b)=>{ readyCards([a[0],b[0]]); return CARDS[a[0]].c-CARDS[b[0]].c || CARDS[a[0]].n.localeCompare(CARDS[b[0]].n); });
function roadMapHTML(r){
  const RH = 84, X = [16.67,50,83.33], open = roadOpen(r); let ln = '';
  for (let i=0;i<r.map.length-1;i++) for (const a of r.map[i]) for (const b of r.map[i+1]){
    if (r.map[i].length>1 && r.map[i+1].length>1 && Math.abs(a.l-b.l)>1) continue;
    const walked = i<r.row && r.path[i]===a.l && r.path[i+1]===b.l, nxt = i===r.row && a.l===r.lane && open.includes(b.l);
    ln += `<line x1="${X[a.l]*3}" y1="${i*RH+RH/2}" x2="${X[b.l]*3}" y2="${(i+1)*RH+RH/2}" class="${walked?'w':nxt?'n':''}"/>`;
  }
  return `<div class="rmap" style="--rows:${r.map.length};--rh:${RH}px"><svg viewBox="0 0 300 ${r.map.length*RH}" preserveAspectRatio="none" aria-hidden="true">${ln}</svg>${r.map.map((row,i)=>row.map(n=>{
    const past = i<=r.row, here = i===r.row && n.l===r.lane, go = i===r.row+1 && open.includes(n.l), was = i<r.row && r.path[i]===n.l;
    const nm = n.t==='boss' ? BOSS[n.b].n : ROAD.names[n.t];
    return `<${go?'button':'span'} class="rn t-${n.t}${go?' go':''}${here?' here':''}${was?' was':''}${past&&!here&&!was?' miss':''}" style="grid-row:${i+1};grid-column:${n.l+1}" ${go?`data-act="rgo" data-l="${n.l}"`:''}><i class="${n.t==='boss'?`rb a-${BOSS[n.b].id}`:`ri a-rn_${n.t}`}"></i><b>${esc(nm)}</b></${go?'button':'span'}>`; }).join('')).join('')}</div>`;
}
function roadHTML(){
  const r = R(), top = `<div class="ov-top"><h2>The Long Road</h2><button class="btn" data-act="title">Back</button></div>`;
  if (!r){
    const f = FACTIONS[modeF] ? modeF : lastFaction, rl = SAVE.rl||{wins:0,best:0,runs:0}, mx = roadMax(), rk = Math.min(RV8.rank||mx, mx), h = heroFor(f);
    return `<div class="ov">${top}<section class="bt big f-${f} next">${bg('tr_clear')}<div class="vs"><span class="hero-art f-${f} a-${h[0]}"></span><span><b>${esc(h[1])}</b><small>${esc(CARDS[myPower(f)].n)}</small></span></div><span class="bt-n">Twelve stops, one life</span><p>Start with a small deck and pick up cards and relics as you go. Your wounds carry over from fight to fight. Two champions stand in the way.</p>
      <div class="bt-r"><span class="qg"><i class="coin"></i>+${ROAD.finish+ROAD.rank*(rk-1)} and a pack</span><button class="btn primary" data-act="rnew">Set out</button></div></section>${modeChips(f)}
      ${mx>1 ? `<div class="rpick" role="group" aria-label="Rank"><span>Rank</span>${Array.from({length:mx},(_,i)=>`<button class="rchip${rk===i+1?' on':''}" data-act="rrank" data-n="${i+1}" aria-pressed="${rk===i+1}">${i+1}</button>`).join('')}</div><p class="small" style="margin:0">Each rank gives every rival 2 more life and better cards.</p>` : ''}
      <p class="small" style="margin:0">Every card in the deck’s faction can turn up, whether you own it or not. Each win heals ${ROAD.winheal} and pays ${ROAD.gold} gold.${rl.runs?` Your best so far: stop ${rl.best} of ${ROAD.rows}.`:''}</p></div>`;
  }
  let b = '';
  if (RV8.deck && r.st!=='pick') b = `<p class="small" style="margin:0">Your deck starts again from the top when it runs out.</p><div class="rgrid">${deckSorted(r).map(([id])=>{ readyCards([id]); return faceHTML(id); }).join('')}</div>`;
  else if (r.st==='card') b = `<h3 class="rh">Choose a card</h3><div class="rgrid c3${r.offer.length>3?' c4':''}">${r.offer.map((id,i)=>rCard(id,'rcard',i)).join('')}</div><div class="ov-btns"><button class="btn" data-act="rcard" data-i="-1">Take none</button></div>`;
  else if (r.st==='relic') b = `<h3 class="rh">Choose a relic</h3><div class="rlist">${r.roff.map((k,i)=>`<button class="rrow" data-act="rrelic" data-i="${i}"><i class="rl big a-rl_${k}"></i><span><b>${esc(BOON[k].n)}</b><small>${esc(BOON[k].r)}</small></span></button>`).join('')}</div>`;
  else if (r.st==='camp') b = `<section class="bt big next">${bg('tb_callwild')}<span class="bt-n">Camp</span><p>The fire is lit and nobody is following you, for once.</p></section><div class="rlist"><button class="rrow" data-act="rcamp" data-i="0"><i class="rl big a-rn_camp"></i><span><b>Rest</b><small>Heal ${ROAD.rest}. You are on ${r.life} of ${r.max}.</small></span></button><button class="rrow" data-act="rcamp" data-i="1"><i class="rl big a-rl_whet"></i><span><b>Train a card</b><small>A unit gets +1/+1 for good. A spell or gear costs 1 less.</small></span></button></div>`;
  else if (r.st==='event'){ const e = REVENTS.find(x=>x.id===roadNode(r).e); b = `<section class="bt big next">${bg(e.a)}<span class="bt-n">${esc(e.n)}</span><p>${esc(e.t)}</p></section><div class="rlist">${e.o.map((o,i)=>`<button class="rrow" data-act="revent" data-i="${i}"><span><b>${esc(o.n)}</b><small>${esc(o.d)}</small></span></button>`).join('')}</div>`; }
  else if (r.st==='pick'){ const T = {train:['Train a card','A unit gets +1/+1 for good. A spell or gear costs 1 less.'],cut:['Remove a card','It leaves your deck for the rest of this road.'],copy:['Copy a card','You get a second one.']}[r.pick]; b = `<h3 class="rh">${T[0]}</h3><p class="small" style="margin:0">${T[1]}</p><div class="rgrid">${deckSorted(r).filter(([id])=>r.pick!=='train'||canTrain(id)).map(([id,i])=>rCard(id,'rpick1',i)).join('')}</div>`; }
  else if (r.st==='fight'){ const n = roadNode(r); b = `<section class="bt big next f-${n.t==='boss'?BOSS[n.b].f:n.f}">${bg(n.t==='boss'?BOSS[n.b].id:FSCENE[n.f])}<span class="bt-n">${n.t==='boss'?esc(BOSS[n.b].n):`${FACTIONS[n.f].n} ${n.t==='elite'?'champion':'rival'}`}</span>${n.t==='boss'?`<p>${esc(BOON[BOSS[n.b].boon].x)}</p>`:''}<div class="bt-r"><span class="bt-m">This fight starts over from the beginning.</span><button class="btn primary" data-act="rfight">Fight</button></div></section>`; }
  else b = `${r.got ? `<p class="dmsg" role="status">${esc(CARDS[aid(r.got)].n)} joins your deck.</p>` : ''}${roadMapHTML(r)}<div class="ov-btns">${RV8.quit ? `<span class="small">Give up this road? Your deck and relics are lost.</span><button class="btn" data-act="rquit" data-n="2">Give up</button><button class="btn primary" data-act="rquit" data-n="0">Keep going</button>` : `<button class="btn" data-act="rquit" data-n="1">Give up this road</button>`}</div>`;
  return `<div class="ov rv">${top}${roadBar(r)}${b}</div>`;
}
function roadView(){ const o = document.querySelector('#overlay'), g = document.querySelector('.rn.go'); if (g && R().row>1) g.scrollIntoView({block:'center'}); else if (o) o.scrollTop = 0; }
function roadAct(a,b){
  const r = R(), i = +b.dataset.i, was = r && r.st, done = () => { sfx('flip', .6); persist(); ovRev++; render(); if (R() && R().st!==was) roadView(); return true; };
  if (a==='road'){ G = null; ov = null; screen = 'road'; RV8 = {rank:RV8.rank}; if (!modeF) modeF = lastFaction; ovRev++; render(); roadView(); return true; }
  if (a==='rnew'){ roadNew(FACTIONS[modeF]?modeF:lastFaction, Math.min(RV8.rank||roadMax(), roadMax())); return done(); }
  if (a==='rrank'){ RV8.rank = +b.dataset.n; return done(); }
  if (!r) return false;
  if (a==='rgo'){ roadGo(+b.dataset.l); return true; }
  if (a==='rfight' && r.st==='fight'){ roadFight(); return true; }
  if (a==='rdeck'){ RV8.deck = !RV8.deck; return done(); }
  if (a==='rrel'){ RV8.rl = RV8.rl===b.dataset.b ? null : b.dataset.b; return done(); }
  if (a==='rquit'){ const n = +b.dataset.n; RV8.quit = n===1; if (n===2){ const rl = (SAVE.rl ||= {wins:0,best:0,runs:0}); rl.runs++; rl.best = Math.max(rl.best, r.row+1); SAVE.run = null; } return done(); }
  if (a==='rcard' && r.st==='card'){ if (i>=0 && r.offer[i]) r.deck.push(r.offer[i]); roadStep(r); return done(); }
  if (a==='rrelic' && r.st==='relic' && r.roff[i]){ takeRelic(r, r.roff[i]); roadStep(r); return done(); }
  if (a==='rcamp' && r.st==='camp'){ r.todo = i ? [['train',1]] : [['life',ROAD.rest]]; roadStep(r); return done(); }
  if (a==='revent' && r.st==='event'){ const e = REVENTS.find(x=>x.id===roadNode(r).e); r.todo = e.o[i].fx.map(x=>x.slice()); roadStep(r); return done(); }
  if (a==='rpick1' && r.st==='pick' && r.deck[i]){ const id = r.deck[i]; if (r.pick==='train') r.deck[i] = plus(id); if (r.pick==='cut') r.deck.splice(i,1); if (r.pick==='copy') r.deck.push(id); r.got = null; roadStep(r); return done(); }
  return false;
}
