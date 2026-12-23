// the web build's own engine and rival, both sides, no waiting: node web_sim.js <games> <seed-ish>
const fs=require('fs'); const src=process.argv[3]||'/tmp/claude-0/sf/pub/index.html';
let h=fs.readFileSync(src,'utf8'); let js=h.slice(h.indexOf('<script>\n')+9, h.lastIndexOf('</script>'));
js=js.replace('(() => {\n','').replace(/\n\}\)\(\);\s*$/,'\n').replace("const sleep = (ms) => new Promise(r => setTimeout(r, ms));","const sleep = () => Promise.resolve();");
const el=()=>new Proxy(function(){}, {get:(t,k)=>k==='dataset'?{}:k==='style'?{setProperty(){}}:k==='classList'?{add(){},remove(){},toggle(){}}:k===Symbol.toPrimitive?()=>'':el(), set:()=>true, apply:()=>el(), has:()=>true});
const doc={addEventListener(){},querySelector:()=>null,querySelectorAll:()=>[],getElementById:()=>null,createElement:()=>el(),body:el(),head:el(),documentElement:el()};
const run=new Function('document','window','localStorage','navigator','matchMedia','Audio','addEventListener','innerWidth','innerHeight','requestAnimationFrame','setInterval', js.replace('function render(){','function render(){ return;')+`
;return (async(n)=>{ REPLAY=true; const F=Object.keys(FACTIONS), W={}, C={}; let rounds=0, bad=0, dk=0;
 for (let g=0; g<n; g++){ const a=F[g%6], b=F[Math.floor(g/6)%6]; if (a===b) continue;
  const mk=(f)=>mkPlayer(f, shuffle([...(POOL[f]||[])]).slice(0,15));
  G={p:[mk(a),mk(b)],turn:0,round:0,uidc:0,msg:'',attacked:false,busy:false,over:null,level:1,mode:'x',auto:true,plays:{}}; G.p[0].hero=HERO_OPTS[a][Math.floor(Math.random()*HERO_OPTS[a].length)]; G.p[1].hero=HERO_OPTS[b][Math.floor(Math.random()*HERO_OPTS[b].length)];
  const me=G, first=Math.floor(g/36)%2; G.p[1-first].second=true; draw(0,first===0?4:5); draw(1,first===1?4:5); let s=first;
  const decks=G.p.map(p=>new Set([...p.deck,...p.hand])), won=()=>G.p[1].life<=0||G.p[1].decked?(G.p[0].life<=0||G.p[0].decked?.5:1):(G.p[0].life<=0||G.p[0].decked?0:null);
  let t=0; for (; t<90 && won()===null; t++){ startTurn(s); await settle(); if (won()!==null) break;
   for (let k=0;k<12;k++){ const m=bestMove(s); if (!m||m.score<=0) break; await doPlayX(s,m.idx,m.tgt); if (won()!==null) break; } if (won()!==null) break;
   await combatX(s); G.p[s].lanes.forEach(u=>{ if(u) u.hold=false; }); s=1-s; }
  const w=won(); if (w===null){ bad++; continue; } rounds+=G.round; if (G.p[0].decked||G.p[1].decked) dk++;
  [[a,b,w],[b,a,1-w]].forEach(([x,y,v],i)=>{ (W[x+' '+y] ||= [0,0])[0]++; W[x+' '+y][1]+=v; decks[i].forEach(id=>{ (C[id] ||= [0,0])[0]++; C[id][1]+=v; }); }); }
 return {W,C,CARDS,F,rounds,bad,dk}; })`.replace(/doPlayX/g,'doPlay').replace(/combatX/g,'combat'));
const win={addEventListener(){}, matchMedia:()=>({matches:false})};
class A{ play(){return Promise.resolve();} cloneNode(){return this;} }
const n=+process.argv[2]||600;
run(doc,win,{getItem:()=>null,setItem(){},removeItem(){}},{},win.matchMedia,A,()=>{},400,800,()=>{},()=>0)(n).then(r=>{
  console.log('games',n,'unfinished',r.bad,'mean rounds',(r.rounds/n).toFixed(1),'decked',r.dk);
  for (const a of r.F){ let g=0,w=0; const row=r.F.map(b=>{ const x=r.W[a+' '+b]; if(!x) return '  - '; g+=x[0]; w+=x[1]; return (100*x[1]/x[0]).toFixed(0).padStart(4); }); console.log(a.padEnd(8),row.join(''),' all',(100*w/g).toFixed(1)); }
  const L=Object.entries(r.C).map(([id,[g,w]])=>[id,g,100*w/g]); const vb=L.filter(x=>r.CARDS[x[0]].f==='valley'); const m=vb.reduce((a,x)=>a+x[2]*x[1],0)/vb.reduce((a,x)=>a+x[1],0); vb.sort((a,b)=>a[2]-b[2]);
  const sh=x=>`${r.CARDS[x[0]].n} ${(x[2]-m).toFixed(1)} (${x[1]})`; console.log('Valley low:',vb.slice(0,8).map(sh).join(', ')); console.log('Valley high:',vb.slice(-8).map(sh).join(', '));
  const st=L.filter(x=>/^(set_|tr_)/.test(x[0])).map(x=>`${r.CARDS[x[0]].n} ${x[2].toFixed(0)}`); console.log('Set and Terrain:',st.join(', ')); process.exit(0);
}).catch(e=>{console.log('ERR',e.stack.split('\n').slice(0,5).join('\n'));process.exit(1);});
