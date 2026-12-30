/* Sezon zimowy: daty (zawsze według zegara telefonu), Winter Pass, New Year Reset, stroje, śnieg w tle i dźwięki.
   Sezon trwa od 1 grudnia do końca lutego i wraca co roku. Zdobyte rzeczy zostają na zawsze. */
'use strict';
const FITS={f_santa:'Mikołaj',f_elf:'Elf',f_frost:'Strażnik mrozu',f_deer:'Renifer',f_gold:'Noworoczny blask'};
const EFX={snow:'Śnieżny ślad',spark:'Złote iskry',magic:'Zorza'};
const TIT={ws:'Śnieżny start',wl:'Łowca płatków',wr:'Zimowy rytm',wh:'Serce zimy',wg:'Legenda zimy',ny:'Nowy rozdział'};
/* c: monety, d: dekoracja, f: strój, t: tytuł, e: efekt */
const PASS=[{c:60},{d:'w_laski'},{c:60},{t:'ws'},{f:'f_santa'},{c:70},{e:'snow'},{c:80},{c:80},{d:'w_kula'},{c:80},{t:'wl'},{f:'f_elf'},{c:90},{d:'w_kolejka'},{c:100},{d:'w_pingwin'},{t:'wr'},{c:100},{f:'f_frost'},{e:'spark'},{c:110},{d:'w_zorza'},{t:'wh'},{f:'f_deer'},{c:120},{d:'w_zamek'},{e:'magic'},{c:200},{d:'w_smok',t:'wg',c:300}];
const PLV=140,PTS={tasks:10,water:15,full:20,goals:40,steps:10,res:10,lim:10,mis:5,bills:10,shop:1,revw:15};
function makeSeason(A){
const now=()=>new Date();
/* Zima ma numer roku, w którym się zaczęła: grudzień 2026 i luty 2027 to sezon 2026 */
const id=(d=now())=>d.getMonth()===11?d.getFullYear():d.getMonth()<2?d.getFullYear()-1:null;
const phase=(d=now())=>{const m=d.getMonth(),q=d.getDate();return m===11?q<27?'xmas':'ny':m===0&&q===1?'ny1':m<2?'winter':null};
const ends=(d=now())=>{const i=id(d);return i==null?null:new Date(i+1,2,1)};
const left=()=>{const e=ends();return e?Math.ceil((e-now())/864e5):0};
const newYear=(d=now())=>new Date(d.getFullYear()+1,0,1);
const on=()=>{const w=A.cfg().win||'auto';return w==='on'||w!=='off'&&id()!=null};
const isle=()=>on()&&A.cfg().wi!==0;
/* Świat „Sezonowy” sam przechodzi: święta, sylwester, spokojna zima, a wiosną wraca Twój wcześniejszy */
const SW={xmas:'xmas',ny:'sylwester',ny1:'sylwester',winter:'zima'};
const world=t=>t==='season'?SW[phase()]||(TH[A.cfg().th0]?A.cfg().th0:'fiolet'):TH[t]?t:'fiolet';

/* ===== Winter Pass ===== */
const P=(g=A.g())=>{const i=id(),p=g.pass||{id:i,p:0,got:{}};return p.id===i||i==null?p:{id:i,p:0,got:{}}};
const lvl=p=>Math.min(PASS.length,Math.floor(p/PLV));
function points(tot){if(id()==null||!tot)return 0;let n=0;for(const k in tot)if(PTS[k])n+=PTS[k]*tot[k];if(tot.focus){const f=A.D(A.today()).f||0;n+=Math.min(tot.focus,Math.max(0,120-Math.max(0,f-tot.focus)))}return n}
/* Dopisuje punkty do gry. Wywoływane z jednego miejsca, czyli z gain() */
function addTo(g,tot){const n=points(tot);if(!n)return g;const o=P(g),q={...o,p:o.p+n};let r={...g,pass:q};if(g.pass&&g.pass.id!==o.id)r=closeOld(r,g.pass);const a=lvl(o.p),b=lvl(q.p);if(b>a)setTimeout(()=>A.banner({ic:'flake',t:'Winter Pass: poziom '+b,d:'Nagroda czeka na wyspie.'}),600);r.wpb=Math.max(+g.wpb||0,b);return r}
/* Nowa zima: nieodebrane nagrody z poprzedniej wpadają same */
function closeOld(g,old){let r={...g,passes:{...g.passes,[old.id]:old.p}};for(let i=1;i<=lvl(old.p);i++)if(!old.got?.[i])r=grant(r,PASS[i-1]);return r}
function grant(g,w){const r={...g};if(w.c)r.coins=(+r.coins||0)+w.c;if(w.d&&!r.own?.[w.d])r.own={...r.own,[w.d]:Date.now()};if(w.f)r.fits={...r.fits,[w.f]:1};if(w.t)r.tits={...r.tits,[w.t]:1};if(w.e)r.efx={...r.efx,[w.e]:1};return r}
const nameOf=w=>w.d?A.deco(w.d).n:w.f?'Strój: '+FITS[w.f]:w.t?'Tytuł: '+TIT[w.t]:w.e?'Efekt: '+EFX[w.e]:w.c+' monet';
const icOf=w=>w.d?'gift':w.f?'hat':w.t?'star':w.e?'spark':'coin';
const open=()=>{const p=P(),n=lvl(p.p);return Array.from({length:n},(_,i)=>i+1).filter(i=>!p.got?.[i])};
function claim(list){const all=open();list=list.filter(i=>all.includes(i));if(!list.length)return;let g=A.g();const p=P(g);g={...g,pass:{...p,got:{...p.got,...Object.fromEntries(list.map(i=>[i,1]))}}};let c=0;const big=[];for(const i of list){const w=PASS[i-1];g=grant(g,w);c+=w.c||0;if(w.d||w.f||w.t||w.e)big.push(w)}A.setGame(g);A.snd('reward');
 for(const w of big)A.party({k:w.d?'deco':w.f?'fit':'',id:w.d||w.f,ic:icOf(w),t:w.d?'Nowa dekoracja':w.f?'Nowy strój':w.t?'Nowy tytuł':'Nowy efekt',d:w.d?A.deco(w.d).n+'. Postawisz to z zakładki Moje w sklepie.':(w.f?FITS[w.f]:w.t?TIT[w.t]:EFX[w.e])+'. Znajdziesz to w Szafie na wyspie.'});if(c)A.toast(`+${c} monet z Winter Pass`)}
/* Pierwsze uruchomienie 3.2: punkty za dni tej zimy, które już są w historii */
function backfill(days){const i=id();if(i==null)return 0;const from=i+'-12-01';let n=0;for(const k in days){if(k<from)continue;const d=days[k];for(const q in d.x||{}){if(q==='w')n+=15;else if(q==='all')n+=20;else if(/^m\d$/.test(q))n+=5;else if(q!=='chest')n+=10}n+=Math.min(120,+d.f||0);for(const q in d.r||{})n+=10*(+d.r[q]||0)}return n}

/* ===== New Year Reset: od 27 grudnia do końca stycznia ===== */
const nyY=(d=now())=>d.getMonth()===11&&d.getDate()>=27?d.getFullYear()+1:d.getMonth()===0?d.getFullYear():null;
const NR=()=>{const y=nyY(),r=A.g().nyr;return r&&(y==null||r.y===y)?r:{y,ev:{},got:{},rw:{}}};
const jan=()=>{const y=NR().y;return Object.keys(A.days()).filter(k=>k.startsWith(y+'-01'))};
const goalsY=()=>A.of('goal').filter(([,x])=>x.per&&(+x.o||0)>=new Date(NR().y-1,11,20).getTime());
const TASKS=[{id:'sum',i:'star',t:'Zobacz podsumowanie roku',f:()=>[NR().ev.sum?1:0,1],a:'story'},{id:'g3',i:'target',t:'Wyznacz 3 cele na nowy rok',f:()=>[goalsY().length,3],a:'goalnew'},{id:'st',i:'steps',t:'Rozpisz cel na 3 kroki',f:()=>[Math.max(0,...goalsY().map(([,x])=>(x.steps||[]).length)),3],a:'goals'},{id:'s1',i:'check',t:'Zrób pierwszy krok do celu',f:()=>[goalsY().some(([,x])=>x.ok||+x.val>0||(x.steps||[]).some(s=>s.ok))?1:0,1],a:'goals'},
 {id:'d7',i:'cal',t:'Zalicz 7 dni w styczniu',f:()=>[jan().filter(k=>A.D(k).p>=80).length,7]},{id:'w7',i:'drop',t:'Wypij cel wody 7 razy w styczniu',f:()=>[jan().filter(k=>A.D(k).w>=A.cfg().goal).length,7]},{id:'f3',i:'clock',t:'Uzbieraj 300 minut Lock in w styczniu',u:'min',f:()=>[jan().reduce((s,k)=>s+(A.D(k).f||0),0),300]},{id:'rev',i:'book',t:'Zrób podsumowanie tygodnia w styczniu',f:()=>[NR().ev.rev?1:0,1],a:'review'}];
const NRW={2:{d:'w_salut'},4:{d:'w_rok'},6:{f:'f_gold'},8:{d:'w_zegar',t:'ny',c:200}};
const tasks=()=>TASKS.map(t=>{const[c,m]=t.f();return{...t,c:Math.min(c,m),max:m,got:!!NR().got[t.id]}});
const nyClaims=()=>nyY()==null?0:tasks().filter(t=>!t.got&&t.c>=t.max).length+rwOpen().length;
const rwOpen=()=>{const n=Object.keys(NR().got).length;return Object.keys(NRW).filter(k=>n>=+k&&!NR().rw[k])};
function ev(k){const y=nyY();if(y==null)return;if(k==='rev'&&now().getMonth()!==0)return;const r=NR();if(r.ev[k])return;A.setGame({...A.g(),nyr:{...r,ev:{...r.ev,[k]:1}}})}
function claimNy(k){const t=tasks().find(q=>q.id===k);if(!t||t.got||t.c<t.max)return;const r=NR();A.gain(25,40,{tot:{mis:1},set:{nyr:{...r,got:{...r.got,[k]:1}}},fx:'confetti'});A.snd('coin')}
function claimRw(k){if(!rwOpen().includes(k))return;const r=NR(),w=NRW[k];let g=grant(A.g(),w);A.setGame({...g,nyr:{...r,rw:{...r.rw,[k]:1}},nyd:k==='8'?1:g.nyd||0});A.snd('reward');A.party({k:w.d?'deco':'fit',id:w.d||w.f,t:w.d?A.deco(w.d).n:FITS[w.f],d:w.d?'Postawisz to z zakładki Moje w sklepie.':'Znajdziesz to w Szafie na wyspie.',c:w.c})}

/* ===== Panele ===== */
const thumb=w=>w.d?`<span class="ph" data-shot="${w.d}">${A.shot(w.d)}</span>`:w.f?`<span class="ph" data-shot="${w.f}">${A.shot(w.f)}</span>`:`<span class="pic">${A.ic(icOf(w),'big')}</span>`;
const PN={
 pass(){const p=P(),n=lvl(p.p),i=id(),o=open(),cur=p.p%PLV;if(i==null&&!g0().pass)return['Winter Pass','<p class="empty">Winter Pass wraca 1 grudnia. Zdobyte rzeczy zostają z Tobą.</p>'];
  return['Winter Pass',`<div class="frost card"><div class="row sp"><div><p class="mut">Poziom</p><p class="num" style="font-size:40px">${n}<small> z ${PASS.length}</small></p></div><div class="r"><p class="mut sm">${i==null?'Sezon zakończony':`Jeszcze ${left()} ${A.pl(left(),'dzień','dni','dni')}`}</p><b class="num">${p.p} pkt</b></div></div>${n<PASS.length&&i!=null?`<div class="bar" style="margin:10px 0 7px"><i style="width:${100*cur/PLV}%"></i></div><p class="mut sm">Do poziomu ${n+1} brakuje ${PLV-cur} pkt.</p>`:''}</div>
  ${o.length?`<button class="btn pri full" data-act="passall">${A.ic('gift')}Odbierz wszystko (${o.length})</button>`:''}
  <div class="passg">${PASS.map((w,q)=>{const k=q+1,got=p.got?.[k],ok=k<=n;return`<button class="pr${got?' got':ok?' ok':''}" data-act="passget" data-i="${k}" ${ok&&!got?'':'disabled'} aria-label="Poziom ${k}: ${A.esc(nameOf(w))}${got?', odebrane':ok?', do odebrania':''}"><i class="num">${k}</i>${thumb(w)}<b>${A.esc(nameOf(w))}</b>${got?`<span class="tk">${A.ic('check')}</span>`:''}</button>`}).join('')}</div>
  <details class="card"><summary><b>Za co są punkty</b></summary><p class="mut" style="margin-top:8px">Zadanie lub nawyk 10, cel wody 15, minuta Lock in 1 (do 120 dziennie), cel 40, krok do celu 10, dzień w planie nałogów 10, wytrzymana ochota 10, komplet dnia 20.</p><p class="mut" style="margin-top:8px">Wszystko jest darmowe, nie ma płatności. Po sezonie nic nie znika, a za rok można dozbierać resztę.</p></details>`]},
 ny(){const y=NR().y,l=tasks(),n=l.filter(t=>t.got).length,o=rwOpen();if(nyY()==null)return['New Year Reset','<p class="empty">Wyzwanie wraca 27 grudnia. Twoje cele są w zakładce Glow up.</p>'];
  return['New Year Reset '+y,`<div class="gold card"><p class="num" style="font-size:27px">Nowy rok, spokojny start</p><p>Osiem małych rzeczy do końca stycznia. Zrobisz tyle, ile chcesz.</p></div><div class="nyrw">${Object.entries(NRW).map(([k,w])=>{const got=NR().rw[k],ok=o.includes(k);return`<button class="pr${got?' got':ok?' ok':''}" data-act="nyrw" data-i="${k}" ${ok?'':'disabled'}><i class="num">${k}</i>${thumb(w)}<b>${A.esc(w.d?A.deco(w.d).n:FITS[w.f])}</b>${got?`<span class="tk">${A.ic('check')}</span>`:''}</button>`}).join('')}</div>
  <div class="card" style="padding-block:6px">${l.map(t=>`<div class="mis"><span class="ic">${A.ic(t.i)}</span><div><b>${t.t}</b> <span class="mut sm num">${t.c}/${t.max}${t.u?' '+t.u:''}</span></div>${t.got?`<span class="mut" aria-label="Odebrane">${A.ic('check')}</span>`:t.c>=t.max?`<button class="btn pri" data-act="nyget" data-i="${t.id}">Odbierz</button>`:t.a?`<button class="btn" data-act="${t.a}">Zrób</button>`:`<span class="rew">${A.ic('coin')}40</span>`}<div class="bar"><i style="width:${100*t.c/t.max}%"></i></div></div>`).join('')}</div>`]},
 wear(){const g=g0(),f=Object.keys(FITS),h=g.fits||{};return['Szafa',`<h3>Strój</h3><div class="gal">${['',...f].map(k=>{const ok=!k||h[k],cur=(g.fit||'')===k;return`<div class="good${ok?'':' lk'}"><div class="ph" data-shot="${k||'base'}">${A.shot(k||'base')}</div>${ok?'':`<span class="lk2">${A.ic('lock')}${k==='f_gold'?'New Year Reset':'Winter Pass '+(PASS.findIndex(w=>w.f===k)+1)}</span>`}<b>${k?FITS[k]:'Strój świata'}</b><button class="btn ${cur?'pri':''}" data-act="wear" data-k="fit" data-v="${k}" ${ok&&!cur?'':'disabled'}>${cur?'Założony':'Załóż'}</button></div>`}).join('')}</div>
  <h3>Efekt przy postaci</h3><div class="chips">${['',...Object.keys(EFX)].map(k=>{const ok=!k||g.efx?.[k];return`<button class="chip${(g.hfx||'')===k?' on':''}" data-act="wear" data-k="hfx" data-v="${k}" ${ok?'':'disabled'} aria-pressed="${(g.hfx||'')===k}">${ok?'':A.ic('lock')}${k?EFX[k]:'Bez efektu'}</button>`}).join('')}</div>
  <h3>Tytuł</h3><div class="chips">${['',...Object.keys(TIT)].map(k=>{const ok=!k||g.tits?.[k];return`<button class="chip${(g.tit||'')===k?' on':''}" data-act="wear" data-k="tit" data-v="${k}" ${ok?'':'disabled'} aria-pressed="${(g.tit||'')===k}">${ok?'':A.ic('lock')}${k?TIT[k]:'Tytuł poziomu'}</button>`}).join('')}</div>`]}
};
const g0=()=>A.g();
/* Karta na ekranie Dziś */
function top(){const ph=phase(),y=nyY();let o='';
 if(ph==='ny'&&on())o+=`<div class="card nyc" id="nyc"><p>Do ${newYear().getFullYear()} zostało</p><div class="cd num" id="cd" role="timer" aria-label="Odliczanie do północy">${cdHtml()}</div><div class="row"><button class="btn grow" data-act="story">Podsumuj ${now().getFullYear()}</button><button class="btn pri grow" data-act="ny">Plan na ${y}</button></div></div>`;
 else if(ph==='ny1')o+=`<div class="card nyc"><p class="num" style="font-size:27px">Szczęśliwego ${now().getFullYear()}!</p><p>Nowa karta, ten sam Ty. Zacznij od jednej małej rzeczy.</p><div class="row">${g0().nyg===now().getFullYear()?'':`<button class="btn grow" data-act="nygift">${A.ic('gift')}Odbierz prezent</button>`}<button class="btn pri grow" data-act="ny">Plan na rok</button></div></div>`;
 return o}
function card(){const ph=phase(),h=A.hid(),y=nyY();let o='';
 if(ph==='winter'&&y!=null&&(nyClaims()||Object.keys(NR().got).length<TASKS.length)&&!h.pass)o+=`<button class="card frost lnk" data-act="ny"><span class="pic">${A.ic('firework','big')}</span><span class="grow"><b>New Year Reset ${y}</b><small>${Object.keys(NR().got).length} z ${TASKS.length} zrobione${nyClaims()?`, ${nyClaims()} do odebrania`:''}</small></span>${A.ic('right')}</button>`;
 if(id()!=null&&!h.pass){const p=P(),n=lvl(p.p),c=open().length;o+=`<button class="card frost lnk" data-act="pass"><span class="pic">${A.ic('flake','big')}</span><span class="grow"><b>Winter Pass, poziom ${n}</b><span class="bar"><i style="width:${n>=PASS.length?100:100*(p.p%PLV)/PLV}%"></i></span><small>${c?`${c} ${A.pl(c,'nagroda','nagrody','nagród')} do odebrania`:n>=PASS.length?'Wszystko zdobyte. Pięknie!':`Jeszcze ${PLV-p.p%PLV} pkt do nagrody: ${A.esc(nameOf(PASS[n]))}`}</small></span>${A.ic('right')}</button>`}
 return o}
const cdHtml=()=>{const s=Math.max(0,Math.floor((newYear()-now())/1000)),q=[Math.floor(s/86400),Math.floor(s/3600)%24,Math.floor(s/60)%60,s%60];return[['dni'],['godz.'],['min'],['s']].map(([l],i)=>i||q[0]?`<span><b>${i?String(q[i]).padStart(2,'0'):q[i]}</b><small>${i?l:A.pl(q[0],'dzień','dni','dni')}</small></span>`:'').join('')};
/* Co sekundę, tylko gdy odliczanie widać. O północy pokaz fajerwerków */
let seen=now().getFullYear();
function tick(){const e=document.getElementById('cd');if(e&&phase()==='ny'&&!document.hidden)e.innerHTML=cdHtml();const y=now().getFullYear();if(y!==seen){seen=y;if(!document.hidden&&phase()==='ny1'){A.roll();hello()}}}
function hello(){A.go('wyspa');A.world().show(16);A.snd('party');A.confetti(90);const y=now().getFullYear();A.party({ic:'firework',cls:'gold',t:`Szczęśliwego ${y}!`,d:'Niech to będzie rok małych, spokojnych kroków.',c:g0().nyg===y?0:100,on:()=>{},pre:()=>gift(true)})}
function gift(quiet){const y=now().getFullYear(),g=g0();if(phase()!=='ny1'||g.nyg===y)return;A.setGame({...g,nyg:y,coins:g.coins+100});if(!quiet){A.world().show(10);A.confetti(60);A.snd('party');A.party({ic:'gift',cls:'gold',t:'Noworoczny prezent',d:'Na dobry początek roku.',c:100})}}
return{id,phase,on,isle,world,left,nyY,newYear,P,lvl,points,addTo,claim,open,backfill,ev,claimNy,claimRw,nyClaims,PN,top,card,tick,hello,gift,goalsY,TASKS,rwOpen}}

/* ===== Śnieg w tle aplikacji: animuje go sam układ graficzny telefonu, bez obciążania skryptu ===== */
function flakes(on,low){const b=document.getElementById('flakes');if(!b)return;const n=on&&!calm.matches?(low?0:20):0;if(+b.dataset.n===n)return;b.dataset.n=n;b.innerHTML=Array.from({length:n},(_,i)=>{const s=i%5?4+hash(i)*5:14+hash(i)*7,d=13+hash(i+9)*14;return`<i class="${i%5?'':'k'}" style="left:${(hash(i+3)*100).toFixed(1)}%;width:${s.toFixed(1)}px;height:${s.toFixed(1)}px;animation-duration:${d.toFixed(1)}s,${(4+hash(i+5)*4).toFixed(1)}s;animation-delay:-${(hash(i+7)*d).toFixed(1)}s,-${(hash(i)*5).toFixed(1)}s">${i%5?'':ic('flake')}</i>`}).join('')}
/* Konfetti nad interfejsem: krótkie, potem samo znika */
function confetti(n=50){if(calm.matches)return;const C=['#ffd36b','#fff0c0','#dfe8ff','#9fc0ff','#ff9fb4','#b99bff'];for(let i=0;i<n;i++){const e=document.createElement('i');e.className='cf';e.style.background=C[i%6];(document.getElementById('party')||document.body).append(e);const x=innerWidth*(.5+(Math.random()-.5)*.3),dx=(Math.random()-.5)*innerWidth*1.1,h=innerHeight*(.35+Math.random()*.35);e.animate([{transform:`translate(${x}px,${innerHeight*.55}px) rotate(0)`,opacity:1},{transform:`translate(${x+dx*.7}px,${innerHeight*.55-h}px) rotate(${Math.random()*500}deg)`,opacity:1,offset:.35,easing:'cubic-bezier(.4,0,.9,.6)'},{transform:`translate(${x+dx}px,${innerHeight+30}px) rotate(${900*Math.random()}deg)`,opacity:.9}],{duration:2300+Math.random()*1500,easing:'cubic-bezier(.1,.8,.4,1)',fill:'both'}).onfinish=()=>e.remove()}}
/* Iskierki przy odhaczaniu */
function sparkle(el,winter){if(calm.matches||!el)return;const r=el.getBoundingClientRect(),x=r.left+r.width/2,y=r.top+r.height/2;for(let i=0;i<9;i++){const e=document.createElement('i');e.className='spk';if(winter&&i%2)e.innerHTML=ic('flake');else e.classList.add('d');const a=i/9*TAU+Math.random()*.4,d=26+Math.random()*22;document.body.append(e);e.animate([{transform:`translate(${x}px,${y}px) scale(.3)`,opacity:1},{transform:`translate(${x+Math.cos(a)*d}px,${y+Math.sin(a)*d}px) scale(1)`,opacity:1,offset:.55},{transform:`translate(${x+Math.cos(a)*d*1.25}px,${y+Math.sin(a)*d*1.25+10}px) scale(.2)`,opacity:0}],{duration:560+Math.random()*180,easing:'cubic-bezier(.2,.8,.4,1)'}).onfinish=()=>e.remove()}}

/* ===== Dźwięki: tworzone na żywo, bez plików. Domyślnie wyłączone ===== */
const Snd=(()=>{let ac=null,mg={},S={on:0,w:35,b:45,m:40,f:70},wind=null,bt=0,mt=0,step=0,live=false;
 const AC=window.AudioContext||window.webkitAudioContext;
 function init(){if(ac||!AC)return!!ac;try{try{if(navigator.audioSession)navigator.audioSession.type='ambient'}catch{}ac=new AC();const c=ac.createDynamicsCompressor();c.connect(ac.destination);for(const k of['w','b','m','f']){mg[k]=ac.createGain();mg[k].gain.value=0;mg[k].connect(c)}}catch{ac=null}return!!ac}
 const vol=()=>{if(ac)for(const k of['w','b','m','f'])mg[k].gain.setTargetAtTime(S.on?Math.pow(S[k]/100,1.6):0,ac.currentTime,.2)};
 function tone(ch,f,t,l,v,type='sine',f2){const o=ac.createOscillator(),g=ac.createGain();o.type=type;o.frequency.setValueAtTime(f,t);if(f2)o.frequency.exponentialRampToValueAtTime(f2,t+l);g.gain.setValueAtTime(0.0001,t);g.gain.exponentialRampToValueAtTime(v,t+.008);g.gain.exponentialRampToValueAtTime(.0001,t+l);o.connect(g).connect(mg[ch]);o.start(t);o.stop(t+l+.05)}
 const bell=(ch,f,t,v=.2,l=1.6)=>{tone(ch,f,t,l,v);tone(ch,f*2.76,t,l*.5,v*.35);tone(ch,f*5.4,t,l*.22,v*.18)};
 function noiseBuf(){const n=ac.sampleRate*4,b=ac.createBuffer(1,n,ac.sampleRate),d=b.getChannelData(0);let p=0;for(let i=0;i<n;i++){p=p*.97+(Math.random()*2-1)*.03;d[i]=p*6}return b}
 function windOn(){if(wind)return;const s=ac.createBufferSource();s.buffer=noiseBuf();s.loop=true;const f=ac.createBiquadFilter();f.type='bandpass';f.frequency.value=420;f.Q.value=.8;const l=ac.createOscillator(),lg=ac.createGain();l.frequency.value=.07;lg.gain.value=210;l.connect(lg).connect(f.frequency);const l2=ac.createOscillator(),g=ac.createGain(),lg2=ac.createGain();l2.frequency.value=.11;lg2.gain.value=.22;g.gain.value=.42;l2.connect(lg2).connect(g.gain);s.connect(f).connect(g).connect(mg.w);s.start();l.start();l2.start();wind=[s,l,l2]}
 const windOff=()=>{wind?.forEach(q=>{try{q.stop()}catch{}});wind=null};
 const PENT=[523.25,587.33,659.25,783.99,880,1046.5,1174.66];
 /* Dzwoneczki co kilkanaście sekund, pozytywka to losowe spokojne nuty z pięciotonowej skali */
 function loop(){if(!live||!ac)return;const t=ac.currentTime+.05;if(S.b>0&&t>bt){bt=t+9+Math.random()*12;for(let i=0;i<7;i++)bell('b',2100+Math.random()*900,t+i*.16+Math.random()*.03,.045,.35)}if(S.m>0&&t>mt){mt=t+.62*(step%8===7?3:1);if(Math.random()<.8)bell('m',PENT[(step*2+Math.floor(Math.random()*3))%7]/(step%4?1:2),t,.13,2.2);if(step%8===0){tone('m',130.8*[1,1.125,.84,1][(step/8)%4|0],t,4.6,.07,'triangle')}step++}setTimeout(loop,300)}
 const want=()=>S.on&&!document.hidden;
 function sync(){if(!want()){live=false;if(ac){vol();windOff();setTimeout(()=>{if(!want())ac.suspend?.()},400)}return}if(!ac)return;ac.resume?.();vol();if(S.w>0)windOn();else windOff();if((S.b>0||S.m>0)&&!live){live=true;loop()}else if(!(S.b>0||S.m>0))live=false}
 const FX={tick:t=>{tone('f',660,t,.09,.16,'triangle');tone('f',990,t+.06,.16,.13,'sine')},coin:t=>{bell('f',1318,t,.14,.4);bell('f',1760,t+.07,.13,.55)},water:t=>{tone('f',420,t,.16,.16,'sine',900);tone('f',560,t+.1,.14,.1,'sine',1200)},chest:t=>{tone('f',180,t,.25,.2,'triangle',260);[784,988,1175,1568].forEach((f,i)=>bell('f',f,t+.18+i*.08,.12,.9))},level:t=>[523,659,784,1046,1318].forEach((f,i)=>bell('f',f,t+i*.1,.15,1.2)),reward:t=>{[659,880,1109,1318].forEach((f,i)=>bell('f',f,t+i*.09,.13,1.1));for(let i=0;i<6;i++)bell('f',2400+Math.random()*900,t+.45+i*.07,.035,.3)},party:t=>{for(let i=0;i<5;i++){tone('f',900,t+i*.55,.4,.05,'sine',2200);tone('f',110,t+.42+i*.55,.5,.28,'triangle',45)}[523,659,784,1046].forEach(f=>bell('f',f,t+.45,.1,2.4))},buy:t=>{bell('f',880,t,.13,.4);bell('f',1175,t+.09,.13,.7)}};
 document.addEventListener('visibilitychange',()=>sync());
 return{set(o){S={...S,...o};if(S.on&&ac)sync();else if(!S.on)sync()},wake(){if(!S.on||ac&&ac.state==='running'&&(live||wind||!(S.w+S.b+S.m)))return;if(init())sync()},play(k){if(!S.on||!S.f||document.hidden||!init())return;if(ac.state!=='running')ac.resume?.();mg.f.gain.value=Math.pow(S.f/100,1.6);FX[k]?.(ac.currentTime+.01)},get state(){return ac?ac.state:'brak'},get on(){return!!S.on}}})();
