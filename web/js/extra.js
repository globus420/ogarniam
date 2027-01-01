/* 3.6: nastrój w pikselach (days.md od 1 do 5), pomysły na randkę, prywatny kalendarz cyklu (items/cyk, domyślnie ukryty)
   i sprawdzanie przy starcie, czy na telefonie jest najnowszy plik aplikacji. */
'use strict';
function makeExtra(A,L){
const e=A.esc,ic=A.ic,T=()=>A.today(),V=id=>document.getElementById(id),{nf,num}=L.food,cap=s=>s[0].toUpperCase()+s.slice(1);

/* ===== Nastrój ===== */
const MD=[['#8b8fe8','Ciężko','M8.500 16.500q3.500-3 7 0'],['#74b6ea','Słabo','M8.500 16q3.500-1.500 7 0'],['#7ccfa4','OK','M8.500 15.500h7'],['#ffcf5c','Dobrze','M8.500 14.500q3.500 2.800 7 0'],['#ff9a72','Super','M7.800 14q4.200 5 8.400 0']];
const face=(n,s=44)=>`<svg class="mdf" viewBox="0 0 24 24" width="${s}" height="${s}" aria-hidden="true"><circle cx="12" cy="12" r="11" fill="${MD[n-1][0]}"/><g fill="none" stroke="#22203a" stroke-width="1.700" stroke-linecap="round">${n===5?'<path d="M7.400 10q1.300-1.800 2.600 0M14 10q1.300-1.800 2.600 0"/>':'<path d="M8.700 9.300v1.200M15.300 9.300v1.200"/>'}<path d="${MD[n-1][2]}"/></g></svg>`;
const pick=k=>`<div class="mdp" role="group" aria-label="Nastrój">${MD.map(([,n],i)=>`<button data-act="mdset" data-n="${i+1}" data-d="${k}" aria-pressed="${A.D(k).md===i+1}" aria-label="${n}">${face(i+1)}<small>${n}</small></button>`).join('')}</div>`;
/* Na ekranie Dziś pytamy raz, dopiero wieczorem, i po odpowiedzi karta znika */
const card=()=>A.day()===T()&&new Date().getHours()>=17&&!A.D(T()).md?`<div class="card stack"><b>Jaki był ten dzień?</b>${pick(T())}</div>`:'';
let yr=0;function pMood(){const Y=yr||+T().slice(0,4),all=A.days(),c=[0,0,0,0,0];for(const k in all)if(k.startsWith(Y)&&all[k].md)c[all[k].md-1]++;const n=c.reduce((a,b)=>a+b,0),ML=['S','L','M','K','M','C','L','S','W','P','L','G'];
 return['Nastrój',`<div class="card stack"><b>Dziś</b>${pick(T())}</div><div class="card"><div class="row sp"><button class="ghost" data-act="mdy" data-n="-1" aria-label="Poprzedni rok">${ic('left')}</button><b class="num">${Y}</b><button class="ghost" data-act="mdy" data-n="1" aria-label="Następny rok" ${Y>=+T().slice(0,4)?'disabled':''}>${ic('right')}</button></div><div class="mdg"><i></i>${ML.map(m=>`<small>${m}</small>`).join('')}${Array.from({length:31},(_,d)=>`<small class="num">${d+1}</small>`+ML.map((_,m)=>{const k=`${Y}-${String(m+1).padStart(2,'0')}-${String(d+1).padStart(2,'0')}`,ok=new Date(Y,m,d+1).getMonth()===m,v=all[k]?.md;return!ok?'<i></i>':k>T()?'<u></u>':`<button data-act="mdday" data-d="${k}" style="${v?'background:'+MD[v-1][0]:''}" aria-label="${A.dm(k)}${v?', '+MD[v-1][1]:', brak wpisu'}"></button>`}).join('')).join('')}</div></div>${n?`<div class="card"><b>${n} ${A.pl(n,'dzień','dni','dni')}</b><div class="mds">${c.map((v,i)=>v?`<span style="flex:${v};background:${MD[i][0]}" title="${MD[i][1]}"></span>`:'').join('')}</div><p class="mut sm">Najczęściej: ${MD[c.indexOf(Math.max(...c))][1].toLowerCase()}.</p></div>`:'<p class="mut">Zaznacz pierwszy dzień, a rok zacznie nabierać kolorów.</p>'}`]}
function setMood(k,n){const old=A.D(k).md;A.setDay(k,{md:old===n?0:n});A.haptic(2);if(n===1&&old!==1)A.toast('Przykro mi, że było ciężko. Chcesz pogadać?',()=>A.act('ai'),'Pogadaj');else A.toast(old===n?'Wpis usunięty':'Zapisane')}

/* ===== Pomysł na randkę: nazwa|gdzie (d dom, m miasto, n natura)|koszt 0-2|opis ===== */
const RD=`Gotowanie na ślepo|d|1|Jedno ma zasłonięte oczy i gotuje, drugie tylko mówi, co robić.
Degustacja czekolad|d|1|Kupcie pięć różnych, zaklejcie nazwy i zróbcie własny ranking.
Kino pod kocem|d|0|Każde wybiera jeden film z dzieciństwa. Telefony zostają w kuchni.
36 pytań|d|0|Zadawajcie sobie na zmianę pytania, których nigdy nie zadaliście.
Portrety bez patrzenia|d|0|Narysujcie się nawzajem, nie spoglądając na kartkę.
Wieczór planszówek|d|0|Przegrany robi śniadanie do łóżka.
Pizza od zera|d|1|Każde robi połowę według własnego przepisu.
Mapa marzeń|d|0|Spiszcie dziesięć miejsc i wybierzcie jedno na ten rok.
Kapsuła czasu|d|0|Napiszcie do siebie listy i otwórzcie je za rok.
Domowe spa|d|1|Maseczki, świece i zakaz mówienia o obowiązkach.
Karaoke w salonie|d|0|Tylko piosenki, których wstydzicie się słuchać.
Kolacja w ciemno|d|1|Każde kupuje jeden składnik, drugie musi z tego coś zrobić.
Remont pudełka|d|0|Przejrzyjcie stare zdjęcia i wybierzcie dziesięć do wydruku.
Fort z poduszek|d|0|Zbudujcie go jak dzieci i zjedzcie w środku kolację.
Kurs tańca z filmiku|d|0|Jedna piosenka, jeden układ, zero świadków.
Śniadanie na kolację|d|1|Naleśniki, owoce i piżamy o dwudziestej.
Własny quiz|d|0|Dziesięć pytań o sobie nawzajem. Kto zna lepiej?
Puzzle i wino|d|1|Albo puzzle i kakao. Liczy się wspólny stół.
Wymiana playlist|d|0|Ułóżcie dla siebie po dziesięć piosenek i posłuchajcie razem.
Budżet na przygodę|d|0|Załóżcie słoik i wrzucajcie drobne na wspólny wyjazd.
Muzeum w dzień bezpłatny|m|0|Wybierzcie po jednym obrazie i wymyślcie jego historię.
Kawiarnia, w której nie byliście|m|1|Zamówcie coś, czego nigdy byście nie wybrali.
Turysta we własnym mieście|m|0|Jeden dzień zwiedzania, jakbyście byli tu pierwszy raz.
Targ i obiad|m|1|Kupcie na targu tylko to, co ładnie wygląda, i ugotujcie.
Kręgle albo bilard|m|2|Przegrany stawia deser.
Lodowisko|m|1|Trzymanie się za ręce ze względów bezpieczeństwa.
Ścianka wspinaczkowa|m|2|Świetne ćwiczenie na zaufanie.
Kino w środku tygodnia|m|2|Taniej, puściej i bez planowania.
Warsztaty z ceramiki|m|2|Krzywy kubek na pamiątkę na całe życie.
Antykwariat|m|1|Kupcie sobie nawzajem książkę do dziesięciu złotych.
Randka za 20 złotych|m|1|Cały wieczór w tym budżecie. Kreatywność obowiązkowa.
Koncert nieznanego zespołu|m|1|Mały klub, zero oczekiwań.
Automat do zdjęć|m|1|Cztery klatki, cztery miny.
Escape room|m|2|Sprawdźcie, kto naprawdę tu dowodzi.
Zamiana ról|m|1|Każde planuje połowę wieczoru i nie zdradza szczegółów.
Jarmark albo pchli targ|m|1|Znajdźcie najdziwniejszy przedmiot.
Piknik o wschodzie|n|1|Termos, koc i budzik, którego nie wolno wyłączyć.
Gwiazdy za miastem|n|0|Koc, ciepłe ubrania i aplikacja z mapą nieba.
Las bez telefonów|n|0|Dwie godziny spaceru, jedno zdjęcie na koniec.
Rowery i lody|n|1|Jedziecie, aż znajdziecie dobre lody.
Zachód słońca|n|0|Znajdźcie najwyższe miejsce w okolicy.
Spacer w deszczu|n|0|Jeden parasol, potem gorąca herbata.
Karmnik dla ptaków|n|1|Zbudujcie, powieście i sprawdzajcie, kto przyleciał.
Bałwan albo zamek z piasku|n|0|Zależnie od pory roku. Na poważnie.
Ognisko|n|1|Kiełbaski, pianki i opowieści bez Wi-Fi.
Jezioro zimą|n|0|Puste plaże są najładniejsze. Weźcie termos.
Losowy przystanek|n|0|Wsiądźcie w autobus i wysiądźcie na siódmym przystanku.
Zbieranie skarbów|n|0|Każde szuka pięciu ładnych rzeczy, potem się wymieniacie.`.split('\n').map(l=>{const[n,w,c,d]=l.split('|');return{n,w,c:+c,d}});
const WH={d:['home','W domu'],m:['cup','Na mieście'],n:['leaf','Na zewnątrz']},CO=['Za darmo','Kilkanaście złotych','Trochę więcej'];let rw='',rc=-1,ri=-1;
const done=()=>new Set(A.cfg().rn||[]),rok=()=>RD.filter(x=>(!rw||x.w===rw)&&(rc<0||x.c<=rc)),draw1=()=>{const d=done(),l=rok(),p=l.filter(x=>!d.has(x.n)),q=(p.length?p:l).filter(x=>x!==RD[ri]);if(q.length)ri=RD.indexOf(q[Math.floor(Math.random()*q.length)])};
function pDate(){if(ri<0||!rok().includes(RD[ri]))draw1();const x=RD[ri],d=done();return['Pomysł na randkę',`<div class="chips">${[['','Wszędzie'],...Object.entries(WH).map(([k,v])=>[k,v[1]])].map(([k,n])=>`<button class="chip${rw===k?' on':''}" data-act="rdw" data-k="${k}" aria-pressed="${rw===k}">${n}</button>`).join('')}<button class="chip${rc===0?' on':''}" data-act="rdc" aria-pressed="${rc===0}">Za darmo</button></div><div class="card stack rdk"><span class="pic">${ic(WH[x.w][0],'big')}</span><h3>${e(x.n)}</h3><p>${e(x.d)}</p><p class="mut sm">${WH[x.w][1]}. ${CO[x.c]}.</p></div><button class="btn pri full" data-act="rdnext">${ic('spark')}Losuj inny</button><div class="row"><button class="btn grow" data-act="rdplan">${ic('cal')}Zaplanuj</button><button class="btn grow" data-act="rddone">${ic('heart')}${d.has(x.n)?'Cofnij':'Byliśmy'}</button></div>${d.size?`<p class="mut sm" style="text-align:center">Za Wami: ${d.size} z ${RD.length}</p>`:''}`]}
const plan=()=>{const x=RD[ri],d=new Date(),n=(6-d.getDay()+7)%7;A.sheet('Kiedy?',`<form id="pf" data-f="rd" class="stack"><label>Dzień<input id="p-d" type="date" value="${A.shift(T(),n)}" min="${T()}"></label><label>Godzina (opcjonalnie)<input id="p-t" type="time" value="18:00"></label><p id="derr" class="err" role="alert"></p><button class="btn pri full">Dodaj do planu</button></form><p class="mut sm">Pojawi się na liście w tym dniu: ${e(x.n)}.</p>`)};

/* ===== Cykl: tylko daty początku, osobno dla tej osoby, która to włączy ===== */
const cy=()=>A.all().cyk?.s||{},starts=()=>Object.keys(cy()).filter(k=>cy()[k]).sort();
function calc(){const s=starts(),g=[];for(let i=1;i<s.length;i++){const n=Math.round((A.dt(s[i])-A.dt(s[i-1]))/864e5);if(n>=15&&n<=60)g.push(n)}const l=g.slice(-6),a=l.length?Math.round(l.reduce((x,y)=>x+y,0)/l.length):28,w=Math.max(2,l.length>1?Math.ceil((Math.max(...l)-Math.min(...l))/2):3),f=s[s.length-1];return{s,l,a,w,f,d:f?Math.round((A.dt(T())-A.dt(f))/864e5)+1:0,nx:f?A.shift(f,a):''}}
const setCy=s=>A.setItem('cyk',{t:'cyk',o:1,s});
function pCyk(){const c=calc(),left=c.nx?Math.round((A.dt(c.nx)-A.dt(T()))/864e5):0;return['Cykl',`${c.f?`<div class="card stack" style="justify-items:center;text-align:center"><span class="qr l">${A.ring(Math.min(1,c.d/c.a),132,11)}<i><small class="mut">dzień</small><b class="num">${c.d}</b></i></span><p>${left>0?`Następny okres około <b>${A.dm(c.nx)}</b>`:left===0?'Następny okres może zacząć się dziś':`Spodziewany ${-left} ${A.pl(-left,'dzień','dni','dni')} temu`}</p><p class="mut sm">Plus minus ${c.w} ${A.pl(c.w,'dzień','dni','dni')}. ${c.l.length?`Średni cykl: ${c.a} dni.`:'Dokładniej policzę po drugim wpisie.'}</p></div>`:'<p class="mut">Zaznacz, kiedy zaczął się ostatni okres. Resztę policzę sam.</p>'}<button class="btn pri full" data-act="cyadd" data-d="${T()}" ${cy()[T()]?'disabled':''}>${cy()[T()]?'Zapisane na dziś':'Okres zaczął się dziś'}</button><form id="pf" data-f="cy" class="row"><input id="p-d" class="grow" type="date" max="${T()}" aria-label="Data początku" value="${A.shift(T(),-1)}"><button class="btn">Dodaj datę</button></form>${c.s.length?`<div class="card"><b>Początki</b><ul class="ql">${[...c.s].reverse().slice(0,14).map((k,i,l)=>{const p=l[i+1],n=p?Math.round((A.dt(k)-A.dt(p))/864e5):0;return`<li><span class="grow">${A.dm(k)} ${k.slice(0,4)}${n?`<small class="mut" style="display:block">${n} dni od poprzedniego</small>`:''}</span><button class="ghost" data-act="cydel" data-d="${k}" aria-label="Usuń: ${A.dm(k)}">${ic('trash')}</button></li>`}).join('')}</ul></div>`:''}<p class="mut sm">To szacunek z Twoich dat, a nie metoda antykoncepcji ani diagnoza. Gdy cykl nagle się zmienia albo coś Cię niepokoi, porozmawiaj z ginekologiem. Daty zostają w telefonie i trafiają tylko do Twojej kopii danych.</p>`]}

/* ===== Aktualizacje: NEW to najnowszy plik aplikacji. Ten kod dociera też do starszych wersji, więc wiedzą, że są w tyle ===== */
const NEW={l:5,v:'3.6'},IPA='https://github.com/globus420/ogarniam/releases/latest/download/Ogarniam.ipa',lev=()=>Native?.level||1,old=()=>!!Native?.app&&lev()<NEW.l;
const ACT={updsi:()=>{const u=encodeURIComponent(IPA);if(lev()>=5)Native.send({t:'open',url:'sideinstaller://install?url='+u});else if(lev()>=3)Native.send({t:'site',url:'https://sideinstaller.net/open.html?url='+u});else Native.send({t:'open',url:IPA})},updss:()=>Native.send({t:'open',url:'sidestore://install?url='+encodeURIComponent(IPA)}),updgh:()=>Native.send({t:'open',url:'https://github.com/globus420/ogarniam/releases/latest'}),
 mdyear:()=>{yr=0;A.openPanel('mood')},mdset:b=>{setMood(b.dataset.d,+b.dataset.n);if(V('dlg').dataset.p!=='mood'&&V('dlg').open)A.openPanel('mood')},mdy:b=>{yr=(yr||+T().slice(0,4))+ +b.dataset.n;A.render()},mdday:b=>A.sheet(cap(A.dm(b.dataset.d)),pick(b.dataset.d)+'<button class="btn full" data-act="mdyear">Wróć do roku</button>'),
 rand:()=>{ri=-1;A.openPanel('rand')},rdw:b=>{rw=b.dataset.k;draw1();A.haptic();A.render()},rdc:()=>{rc=rc===0?-1:0;draw1();A.haptic();A.render()},rdnext:()=>{draw1();A.haptic(2);A.render()},rddone:()=>{const d=done(),n=RD[ri].n;d.has(n)?d.delete(n):d.add(n);A.haptic(2);A.setCfg({rn:[...d]});A.render()},rdplan:plan,
 cyk:()=>A.openPanel('cyk'),cyadd:b=>{setCy({...cy(),[b.dataset.d]:1});A.haptic(2)},cydel:b=>{const s=cy(),k=b.dataset.d;setCy({...s,[k]:0});A.toast('Data usunięta',()=>setCy(s))}};
function submit(f){if(f.dataset.f==='rd'){const d=V('p-d').value,t=V('p-t').value;if(!d||d<T())return L.food.bad('Wybierz dzień od dziś.','p-d'),true;A.setItem(A.nid(),{t:'habit',n:'Randka: '+RD[ri].n,date:d,o:Date.now(),...(t?{tm:t}:{})});A.close();A.haptic(2);A.toast('Zaplanowane na '+A.dm(d));return true}if(f.dataset.f==='cy'){const d=V('p-d').value;if(d&&d<=T())setCy({...cy(),[d]:1});return true}return false}
const updBody=()=>`<p>Na telefonie masz wersję ${e(Native.app.split('.').slice(0,2).join('.'))}, a najnowsza to <b>${NEW.v}</b>. Tej jednej aplikacja nie zainstaluje sama. Instalujesz ją na obecnej, dane zostają.</p><button class="btn pri full" data-act="updsi">Zainstaluj przez SideInstaller</button><button class="btn full" data-act="updss">Otwórz w SideStore</button><button class="btn full" data-act="updgh">Pokaż w GitHub</button>`;
/* Najwyżej raz dziennie i nigdy na inne okno */
function check(){if(!old()||V('dlg').open||V('party'))return;let k='';try{k=localStorage.getItem('og-upd')||''}catch{}if(k===T()+NEW.v)return;try{localStorage.setItem('og-upd',T()+NEW.v)}catch{}A.sheet('Jest nowa wersja',updBody()+'<button class="btn full" data-act="close">Później</button>')}
return{P:{mood:pMood,rand:pDate,cyk:pCyk},ACT,submit,card,check,old,updBody,NEW,_:{RD,calc,MD}}}
