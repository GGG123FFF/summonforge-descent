// walks The Long Road (or fights the eight champions) with the game's own rival brain on both sides: node road_sim.js <roads per faction> <rank> <index.html> [boss]
const fs=require('fs'); let h=fs.readFileSync(process.argv[4],'utf8'); let js=h.slice(h.indexOf('<script>\n')+9,h.lastIndexOf('</script>'));
js=js.replace('(() => {\n','').replace(/\n\}\)\(\);\s*$/,'\n').replace("const sleep = (ms) => new Promise(r => setTimeout(r, ms));","const sleep = () => Promise.resolve();").replace('function render(){','function render(){ return;');
const el=()=>new Proxy(function(){}, {get:(t,k)=>k==='dataset'?{}:k==='style'?{setProperty(){}}:k==='classList'?{add(){},remove(){},toggle(){}}:k===Symbol.toPrimitive?()=>'':el(), set:()=>true, apply:()=>el()});
const doc={addEventListener(){},querySelector:()=>null,querySelectorAll:()=>[],getElementById:()=>null,createElement:()=>el(),body:el(),head:el(),documentElement:el()}; class A{play(){return Promise.resolve();}cloneNode(){return this;}}
const run=new Function('document','window','localStorage','navigator','matchMedia','Audio','addEventListener','innerWidth','innerHeight','requestAnimationFrame','setInterval',js+`
;return (async(N,rank,boss)=>{ REPLAY=true; const setT=globalThis.setTimeout; const out={}, F=Object.keys(FACTIONS), at={}, len=[]; let bad=0;
 const fight=async()=>{ const g=G; G.mull=null; let s=Math.random()<.5?0:1; for (let t=0;t<120&&!G.over;t++){ startTurn(s); if (checkWin()) break; await settle(); if (checkWin()) break;
   if (s===1){ if (G.p[1].energy>=5) await aiPower(); if (!G.over) await aiPlays(); if (!G.over) await aiPower(); if (!G.over) await aiAttack(); if (!G.over) await aiPlays(); }
   else { for (let k=0;k<12&&!G.over;k++){ const m=bestMove(0); if (!m||m.score<=0) break; await doPlay(0,m.idx,m.tgt); } const pw=powerOf(G.p[0]), c=CARDS[pw]; if (!G.over&&!c.pas&&affordable(pw)&&!G.p[0].pwUsed){ const v=[...validTargets(pw)]; if (c.tg==='none') await doPower(0,{kind:'none'}); else if (v.length){ const k=v[v.length-1]; const m=/^h-(\\d)/.exec(k); const u=/(\\d)\\D+(\\d)$/.exec(k); await doPower(0, m?{kind:'hero',side:+m[1]}:{kind:c.tg==='myLane'?'lane':'unit',side:+u[1],lane:+u[2]}); } } if (!G.over) await combat(0); }
   s=1-s; } if (!G.over){ bad++; G.over='loss'; settleRewards(0); } len.push(G.round); };
 if (boss){ for (let i=0;i<8;i++) for (const hard of [0,1]){ let w=0; for (let n=0;n<N;n++){ const f=F[n%6]; SAVE=NEW_SAVE(); (POOL[f]).forEach(id=>SAVE.owned[id]=1); startGame(f,campOpts(i,hard)); await fight(); if (G.over==='win') w++; } out[BOSS[i].n+(hard?' heroic':'')]=(100*w/N).toFixed(0); } return {out,bad}; }
 for (const f of F){ let win=0; for (let n=0;n<N;n++){ SAVE=NEW_SAVE(); SAVE.rl={wins:5}; roadNew(f,rank); let r=SAVE.run, guard=0;
   while (SAVE.run && guard++<200){ r=SAVE.run;
    if (r.st==='map'){ const o=roadOpen(r), nx=r.map[r.row+1].filter(x=>o.includes(x.l)), sc=x=>(x.t==='camp'?(r.life<r.max*.6?5:1):x.t==='chest'?4:x.t==='event'?2:x.t==='elite'?(r.life>r.max*.7?3:0):1.5)+Math.random(); nx.sort((a,b)=>sc(b)-sc(a)); roadGo(nx[0].l); if (r.st==='fight'){ await fight(); if (!SAVE.run && G.over!=='win') at[r.row]=(at[r.row]||0)+1; if (G.over==='win'&&!SAVE.run) win++; } }
    else if (r.st==='card'){ const c=r.offer.map(id=>[id,CARDS[id].t==='unit'?CARDS[id].a+CARDS[id].h-CARDS[id].c*1.4+(CARDS[id].c>5?-2:0)+(CARDS[id].x?1:0):1]).sort((a,b)=>b[1]-a[1])[0]; if (r.deck.length<18||CARDS[c[0]].r!=='rare') r.deck.push(c[0]); roadStep(r); }
    else if (r.st==='relic'){ takeRelic(r,pick1(r.roff)); roadStep(r); }
    else if (r.st==='camp'){ r.todo=r.life<r.max*.7?[['life',ROAD.rest]]:[['train',1]]; roadStep(r); }
    else if (r.st==='event'){ const e=REVENTS.find(x=>x.id===roadNode(r).e); r.todo=(r.life<8?e.o[1]:e.o[0]).fx.map(x=>x.slice()); roadStep(r); }
    else if (r.st==='pick'){ const ix=r.deck.map((id,i)=>i).filter(i=>r.pick!=='train'||canTrain(r.deck[i])), i=pick1(ix), id=r.deck[i]; if (r.pick==='train') r.deck[i]=plus(id); if (r.pick==='cut') r.deck.splice(i,1); if (r.pick==='copy') r.deck.push(id); roadStep(r); }
    else break; } if (SAVE.run) bad++; }
  out[f]=(100*win/N).toFixed(0); }
 return {out,at,bad,rounds:(len.reduce((a,b)=>a+b,0)/len.length).toFixed(1),fights:(len.length/N/6).toFixed(1)}; })`);
run(doc,{addEventListener(){},matchMedia:()=>({matches:false})},{getItem:()=>null,setItem(){},removeItem(){}},{},()=>({matches:false}),A,()=>{},400,800,()=>{},()=>0)(+process.argv[2],+process.argv[3],process.argv[5]==='boss').then(r=>{console.log(JSON.stringify(r));process.exit(0);}).catch(e=>{console.log('ERR',e.stack.split('\n').slice(0,6).join('\n'));process.exit(1);});
