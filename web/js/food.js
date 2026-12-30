/* 3.4: baza produktów. Podstawowe produkty są w aplikacji, reszta pochodzi z otwartej bazy Open Food Facts (licencja ODbL).
   Użyte produkty zapisują się w items/foods, więc następnym razem działają też bez internetu. */
'use strict';
function makeFood(A,L){
const{addFood,bad,norm,nf,num,nat3,manual}=L.food,e=A.esc,ic=A.ic,V=id=>document.getElementById(id),r1=v=>Math.round(num(v)*10)/10;
/* nazwa|kcal|białko|węgle|tłuszcz w 100 g|typowa porcja w g|nazwa porcji. Wartości orientacyjne. */
const BASE=`Jajko|143|12.6|0.7|9.5|56|sztuka
Białko jaja|52|10.9|0.7|0.2|33|z 1 jajka
Pierś z kurczaka, surowa|110|23|0|1.5|150|filet
Pierś z kurczaka, pieczona|165|31|0|3.6|120|filet
Udko z kurczaka, pieczone|215|26|0|12|120|sztuka
Pierś z indyka, surowa|107|24|0|1|150|filet
Schab wieprzowy, surowy|143|21|0|6|150|porcja
Mielone wieprzowe|263|17|0|21|150|porcja
Wołowina mielona 10%|176|20|0|10|150|porcja
Stek wołowy, surowy|190|21|0|12|200|porcja
Szynka z indyka|105|18|2|2.5|30|2 plastry
Szynka wieprzowa|120|19|1.5|4|30|2 plastry
Kiełbasa śląska|255|13|2|22|100|sztuka
Parówki z szynki|230|14|3|18|50|sztuka
Boczek|400|14|0.5|38|30|3 plastry
Łosoś, surowy|208|20|0|13|150|filet
Dorsz, surowy|82|18|0|0.7|150|filet
Tuńczyk w sosie własnym|116|26|0|0.8|120|puszka
Makrela wędzona|305|19|0|25|100|porcja
Śledź|158|18|0|9|80|płat
Krewetki|85|20|0|0.5|100|porcja
Tofu naturalne|144|15|3|8.5|90|pół kostki
Mleko 2%|50|3.4|4.8|2|250|szklanka
Mleko 3,2%|61|3.2|4.7|3.2|250|szklanka
Napój owsiany|45|1|7|1.5|250|szklanka
Jogurt naturalny 2%|60|4.3|6|2|150|kubek
Jogurt grecki|115|5.5|4|9|150|kubek
Skyr naturalny|64|12|4|0|150|kubek
Kefir|50|3.4|4.7|2|250|szklanka
Twaróg półtłusty|133|18|3.5|4.7|100|pół kostki
Twaróg chudy|99|19.8|3.5|0.5|100|pół kostki
Serek wiejski|97|11|2|5|200|opakowanie
Ser żółty gouda|356|25|2|27|25|plaster
Mozzarella|250|18|2|19|125|kulka
Ser feta|264|14|4|21|50|porcja
Śmietana 18%|185|2.5|3.6|18|20|łyżka
Masło|735|0.7|0.7|82|10|płaska łyżka
Odżywka białkowa WPC|390|77|8|6|30|miarka
Ryż biały, suchy|350|7|78|0.7|50|pół woreczka
Ryż biały, ugotowany|130|2.7|28|0.3|150|porcja
Ryż basmati, suchy|350|8.5|77|0.8|50|porcja
Kasza gryczana, sucha|345|13|69|3|50|pół woreczka
Kasza jaglana, sucha|350|11|70|3|50|porcja
Kasza jęczmienna, sucha|340|9|73|1.6|50|pół woreczka
Kuskus, suchy|360|12|72|1.5|50|porcja
Komosa ryżowa, sucha|368|14|64|6|50|porcja
Makaron, suchy|355|12|72|1.5|80|porcja
Makaron, ugotowany|155|5.5|31|0.9|200|porcja
Makaron pełnoziarnisty, suchy|340|13|64|2.5|80|porcja
Płatki owsiane|370|13|60|7|50|porcja
Płatki kukurydziane|375|7.5|84|1|40|porcja
Musli|370|10|63|8|50|porcja
Granola|450|9|62|18|50|porcja
Chleb żytni|225|6|46|1.5|35|kromka
Chleb pszenny|255|8|51|1.5|35|kromka
Chleb pełnoziarnisty|235|9|41|3|35|kromka
Bułka kajzerka|290|9|57|2.5|55|sztuka
Bułka grahamka|260|9|50|2.5|70|sztuka
Tortilla pszenna|310|8|51|8|62|sztuka
Mąka pszenna|345|10|72|1|100|porcja
Ziemniaki, surowe|77|2|17|0.1|200|porcja
Ziemniaki, gotowane|80|1.9|18|0.1|200|porcja
Frytki|290|3.5|38|14|150|porcja
Bataty, surowe|86|1.6|20|0.1|200|porcja
Ciecierzyca z puszki|125|7|18|2.5|120|pół puszki
Czerwona fasola z puszki|105|8|15|0.6|120|pół puszki
Soczewica czerwona, sucha|340|24|55|1.5|50|porcja
Groszek zielony|80|5.5|12|0.5|100|porcja
Kukurydza z puszki|85|2.8|16|1.3|70|pół puszki
Pomidor|18|0.9|3.5|0.2|150|sztuka
Ogórek|14|0.7|2.5|0.1|180|sztuka
Papryka czerwona|31|1.2|5.5|0.4|200|sztuka
Cebula|40|1.2|8.5|0.1|100|sztuka
Marchew|38|0.9|8|0.2|80|sztuka
Brokuł|34|2.8|4.5|0.4|200|porcja
Kalafior|25|1.9|3.5|0.3|200|porcja
Szpinak|23|2.9|1.5|0.4|100|porcja
Sałata|15|1.4|2|0.2|50|porcja
Kapusta kiszona|17|1|2|0.1|100|porcja
Pieczarki|22|3.1|1.5|0.3|150|porcja
Cukinia|17|1.2|2.5|0.3|200|porcja
Awokado|160|2|2.5|15|100|sztuka
Banan|89|1.1|21|0.3|120|sztuka
Jabłko|52|0.3|12|0.2|180|sztuka
Gruszka|57|0.4|13|0.1|170|sztuka
Pomarańcza|47|0.9|10|0.1|180|sztuka
Mandarynka|53|0.8|12|0.3|70|sztuka
Winogrona|69|0.7|17|0.2|100|porcja
Truskawki|32|0.7|6|0.3|150|porcja
Borówki|57|0.7|12|0.3|100|porcja
Maliny|52|1.2|6|0.7|100|porcja
Arbuz|30|0.6|7.5|0.2|300|porcja
Kiwi|61|1.1|12|0.5|75|sztuka
Mango|60|0.8|14|0.4|200|sztuka
Rodzynki|299|3.1|75|0.5|30|garść
Orzechy włoskie|654|15|7|65|30|garść
Migdały|579|21|10|50|30|garść
Orzechy nerkowca|553|18|27|44|30|garść
Orzeszki ziemne|567|26|8.5|49|30|garść
Masło orzechowe|600|25|14|50|15|łyżeczka
Pestki słonecznika|584|21|11|51|15|łyżka
Siemię lniane|534|18|2|42|10|łyżka
Nasiona chia|486|17|8|31|15|łyżka
Oliwa z oliwek|884|0|0|100|10|łyżka
Olej rzepakowy|884|0|0|100|10|łyżka
Majonez|690|1.3|2.5|75|15|łyżka
Ketchup|105|1.3|24|0.2|15|łyżka
Musztarda|90|5|6|5|10|łyżeczka
Hummus|250|7|11|19|50|porcja
Pesto|450|5|6|45|30|2 łyżki
Cukier|400|0|100|0|5|łyżeczka
Miód|320|0.3|80|0|12|łyżeczka
Dżem|240|0.4|59|0.1|20|łyżka
Czekolada mleczna|535|7.5|59|30|20|3 kostki
Czekolada gorzka 70%|580|8|42|42|20|3 kostki
Krem orzechowo-kakaowy|539|6.3|57.5|31|15|łyżeczka
Wafle ryżowe|385|8|81|3|10|sztuka
Baton proteinowy|360|33|33|12|50|sztuka
Herbatniki|435|7|73|13|25|5 sztuk
Chipsy ziemniaczane|535|6|51|34|30|garść
Paluszki|390|11|74|5|30|garść
Lody śmietankowe|205|3.5|24|11|60|gałka
Drożdżówka z serem|320|8|48|11|100|sztuka
Pączek|390|6|46|20|70|sztuka
Pierogi ruskie|190|6|29|5.5|200|8 sztuk
Pierogi z mięsem|220|9|28|8|200|8 sztuk
Pizza margherita|250|11|31|9|350|cała
Kebab w tortilli|215|11|20|10|400|sztuka
Hamburger|250|13|25|11|200|sztuka
Rosół z makaronem|45|3|5|1.5|350|talerz
Zupa pomidorowa|50|1.5|7|2|350|talerz
Żurek|75|3.5|6|4|350|talerz
Bigos|105|6|5|7|300|porcja
Kotlet schabowy|260|21|11|15|150|sztuka
Kotlet mielony|240|16|9|16|100|sztuka
Naleśnik bez dodatków|190|7|27|6|60|sztuka
Placki ziemniaczane|210|3.5|24|11|150|3 sztuki
Jajecznica na maśle|175|11|1|14|150|z 2 jajek
Sałatka jarzynowa|160|3|11|11|150|porcja
Sushi|150|5.5|27|2|200|8 sztuk
Kawa z mlekiem|20|1.2|1.8|0.8|250|kubek
Cola|42|0|10.6|0|330|puszka
Sok pomarańczowy|45|0.7|10|0.1|250|szklanka
Napój energetyczny|45|0|11|0|250|puszka
Piwo jasne|43|0.5|3.5|0|500|butelka
Wino wytrawne|83|0.1|2.5|0|150|kieliszek`.split('\n').map(l=>{const[n,k,b,c,f,s,sn]=l.split('|');return{n,k:+k,b:+b,c:+c,f:+f,s:+s,sn}});
const mine=()=>A.all().foods?.l||[],same=(a,b)=>a.e&&b.e?a.e===b.e:norm(a.n)===norm(b.n)&&(a.m||'')===(b.m||'');
let q='',on=null,busy=false,msg='',P=null,g=100,own=null;
const hit=l=>{const w=norm(q).split(/\s+/).filter(Boolean);return l.filter(x=>{const t=norm(x.n+' '+(x.m||''));return w.every(s=>t.includes(s))})};
/* Zaczynające się od wpisanego słowa są wyżej */
const rank=l=>{const s=norm(q).trim();return[...l].sort((a,b)=>(norm(b.n).startsWith(s)?1:0)-(norm(a.n).startsWith(s)?1:0))};
let L0=[];
const row=(x,i)=>`<li><button class="wp fdr" data-act="fdpick" data-i="${i}"><span class="grow">${e(x.n)}<small class="mut">${e([x.m,`${nf(x.k)} kcal w 100 g`].filter(Boolean).join(', '))}</small></span>${ic('plus')}</button></li>`;
function list(){L0=[];const add=(t,l)=>{if(!l.length)return'';const a=L0.length;L0.push(...l);return`<div class="card"><b>${t}</b><ul class="ql">${l.map((x,i)=>row(x,a+i)).join('')}</ul></div>`},s=q.trim(),m=[...mine()].sort((a,b)=>num(b.u)-num(a.u));
 if(!s)return add('Ostatnie',m.slice(0,12))+(m.length?'':'<p class="mut">Wpisz nazwę, na przykład „ryż” albo „skyr”.</p>')+add('Często wybierane',BASE.filter(x=>['Jajko','Pierś z kurczaka, surowa','Ryż biały, ugotowany','Płatki owsiane','Banan','Twaróg półtłusty','Chleb żytni','Skyr naturalny'].includes(x.n)));
 const a=hit(m).slice(0,8),b=rank(hit(BASE)).slice(0,12),c=(on&&on.q===norm(s)?on.l:[]).filter(x=>!a.some(y=>same(x,y)));
 return add('Twoje produkty',a)+add('Podstawowe',b)+(Native?busy?'<p class="note">Szukam w bazie produktów…</p>':on&&on.q===norm(s)?add('Sklepowe',c)+(c.length?'':`<p class="note">${msg||'Nie ma więcej wyników w bazie sklepowej.'}</p>`):s.length>1?`<button class="btn full" data-act="fdnet">${ic('search')}Szukaj produktów sklepowych</button>`:'':'')+(a.length||b.length||c.length?'':'<p class="mut">Brak wyników. Możesz dodać własny produkt.</p>')}
function pDb(){return['Dodaj posiłek',`<div class="row" style="gap:8px"><input id="fd-q" class="grow" type="search" aria-label="Szukaj produktu" placeholder="Szukaj produktu" value="${e(q)}" enterkeyhint="search" autocomplete="off">${nat3()?`<button class="btn sq" style="height:50px;width:54px" data-act="fdscan" aria-label="Skanuj kod kreskowy">${ic('scan')}</button>`:''}</div><div class="stack" id="fd-l">${list()}</div><div class="row"><button class="btn grow" data-act="foodman">Wpisz kalorie</button><button class="btn grow" data-act="fdown">Własny produkt</button></div>${Native?`<p class="mut sm">Produkty sklepowe: Open Food Facts, licencja ODbL. Dodają je użytkownicy, więc porównaj wartości z opakowaniem.</p>`:'<p class="mut sm">Wartości podstawowych produktów są orientacyjne. Baza sklepowa i skaner działają w aplikacji na iPhonie.</p>'}`]}
const ref=()=>{const l=V('fd-l');if(l)l.innerHTML=list()};

/* ===== Open Food Facts ===== */
const FL='code,product_name,product_name_pl,brands,nutriments,serving_quantity';
/* Dane z sieci: sprawdzamy każdą wartość, nazwy trafiają na ekran tylko jako tekst */
function prod(x){const t=x?.nutriments||{},v=k=>{const n=parseFloat(t[k]);return n>=0&&n<=1000?n:0},kc=v('energy-kcal_100g')||(parseFloat(t['energy_100g'])>0?parseFloat(t['energy_100g'])/4.184:0),n=String(x?.product_name_pl||x?.product_name||'').replace(/\s+/g,' ').trim().slice(0,80),br=x?.brands,m=String(Array.isArray(br)?br[0]||'':br||'').split(',')[0].trim().slice(0,40),s=parseFloat(x?.serving_quantity);if(!n||!(kc>0&&kc<=950))return null;return{n,...(m&&!norm(n).includes(norm(m))?{m}:{}),k:Math.round(kc),b:r1(Math.min(100,v('proteins_100g'))),c:r1(Math.min(100,v('carbohydrates_100g'))),f:r1(Math.min(100,v('fat_100g'))),...(s>0&&s<=1000?{s:Math.round(s),sn:'porcja'}:{}),...(/^\d{6,14}$/.test(x.code||'')?{e:String(x.code)}:{})}}
async function get(t,name){if(nat3())return Native.ask(t,25000,{name});const u=t==='food'?`https://pl.openfoodfacts.org/cgi/search.pl?search_terms=${encodeURIComponent(name)}&search_simple=1&action=process&json=1&page_size=24&fields=${FL}`:`https://world.openfoodfacts.org/api/v2/product/${encodeURIComponent(name)}?fields=${FL}`;try{const r=await fetch(u);return{ok:true,json:await r.text()}}catch{return{ok:false,err:'net'}}}
async function net(){const s=q.trim(),k=norm(s);if(s.length<2||busy||!Native)return;document.activeElement?.blur?.();busy=true;msg='';ref();const r=await get('food',s);busy=false;let l=[];try{const o=r?.ok?JSON.parse(r.json):null;l=(o?.products||o?.hits||[]).map(prod).filter(Boolean)}catch{}if(!r?.ok)msg='Baza produktów nie odpowiada. Spróbuj za chwilę.';const u=[];for(const x of l)if(!u.some(y=>same(x,y)))u.push(x);on={q:k,l:u.slice(0,20)};ref()}
async function byCode(c){const h=mine().find(x=>x.e===c);if(h)return open(h);A.toast('Szukam produktu…');const r=await get('foodCode',c);let x=null;try{x=r?.ok?prod({...(JSON.parse(r.json).product||{}),code:c}):null}catch{}if(x)return open(x);if(!r?.ok)return A.toast('Baza produktów nie odpowiada. Spróbuj za chwilę.');own={e:c};A.openPanel('foodown');A.toast('Tego produktu nie ma w bazie. Przepisz wartości z opakowania.')}
async function scan(){const r=await Native.ask('scan',600000);if(r?.ok&&/^\d{6,14}$/.test(r.code||''))return byCode(r.code);if(r?.err==='camera')A.toast('Zezwól na dostęp do aparatu w Ustawieniach iPhone\'a.');else if(r?.err)A.toast('Aparat jest teraz niedostępny.')}

/* ===== Ilość ===== */
const calc=()=>({k:Math.round(P.k*g/100),b:r1(P.b*g/100),c:r1(P.c*g/100),f:r1(P.f*g/100)}),wd=v=>(Math.max(1,String(v).length)+.25)+'ch';
function open(x){P=x;g=num(x.g)||num(x.s)||100;A.openPanel('foodp')}
const kpi=()=>{const c=calc();return`<div><p class="num">${nf(c.k)}</p><small>kcal</small></div><div><p class="num">${nf(c.b)} g</p><small>białko</small></div><div><p class="num">${nf(c.c)} g</p><small>węgle</small></div><div><p class="num">${nf(c.f)} g</p><small>tłuszcz</small></div>`};
function pP(){if(!P)return pDb();const ch=[...(P.s?[[P.s,P.sn||'porcja']]:[]),...(P.s?[[P.s*2,'2 × '+(P.sn||'porcja')]]:[]),[50],[100],[150],[200]].filter(([v],i,l)=>l.findIndex(q=>q[0]===v)===i);
 return[P.n,`${P.m?`<p class="mut">${e(P.m)}</p>`:''}<form id="pf" data-f="fdadd" class="card stack"><div class="stepper"><button type="button" class="btn sq" data-act="fdstep" data-n="-10" aria-label="Mniej o 10 g">${ic('minus')}</button><label class="wv"><input id="fd-g" class="num" inputmode="numeric" maxlength="4" aria-label="Gramy" value="${g}" style="width:${wd(g)}" enterkeyhint="done"><span>g</span></label><button type="button" class="btn sq" data-act="fdstep" data-n="10" aria-label="Więcej o 10 g">${ic('plus')}</button></div><div class="chips">${ch.map(([v,n])=>`<button type="button" class="chip" data-act="fdset" data-n="${v}">${n?`${e(n)}, ${v} g`:v+' g'}</button>`).join('')}</div><div class="kpi kpi4" id="fd-k">${kpi()}</div><p id="derr" class="err" role="alert"></p><button class="btn pri full">${ic('plus')}Dodaj</button></form><p class="mut sm" style="text-align:center">W 100 g: ${nf(P.k)} kcal, białko ${nf(P.b)} g, węgle ${nf(P.c)} g, tłuszcz ${nf(P.f)} g</p><button class="btn full" data-act="fdfix">Popraw wartości</button><button class="btn full" data-act="foodadd">Wróć do listy</button>`]}
const setG=(v,w)=>{g=Math.max(0,Math.min(5000,Math.round(num(v))));const i=V('fd-g');if(i){if(!w)i.value=g;i.style.width=wd(i.value)}const k=V('fd-k');if(k)k.innerHTML=kpi()};
const keep=x=>{const l=mine().filter(y=>!same(x,y));A.setItem('foods',{t:'foods',l:[x,...l].slice(0,200)})};
function add(){if(!(g>=1&&g<=5000))return bad('Wpisz od 1 do 5000 g.','fd-g');const c=calc();keep({...P,g,u:Date.now()});addFood({n:`${P.n}, ${g} g`.slice(0,90),...c,g})}

/* ===== Własny produkt ===== */
function pOwn(){const x=own||{},v=k=>x[k]!=null?String(x[k]).replace('.',','):'';return[x.k!=null?'Popraw produkt':'Własny produkt',`<form id="pf" data-f="fdown" class="stack"><label>Nazwa<input id="p-n" maxlength="60" value="${e(x.n||'')}" enterkeyhint="done"></label><p class="lb">Wartości w 100 g, z tyłu opakowania</p><label>Kalorie (kcal)<input id="p-k" inputmode="decimal" maxlength="5" value="${v('k')}"></label><div class="row">${[['b','Białko'],['c','Węgle'],['f','Tłuszcz']].map(([k,n])=>`<label class="grow sm">${n} (g)<input id="p-${k}" inputmode="decimal" maxlength="5" value="${v(k)}"></label>`).join('')}</div>${x.e?`<p class="mut sm">Kod ${e(x.e)}. Następnym razem skaner rozpozna ten produkt.</p>`:''}<p id="derr" class="err" role="alert"></p><button class="btn pri full">Zapisz i wpisz ilość</button></form>`]}
function saveOwn(){const d=id=>num(String(V(id).value).replace(',','.')),n=V('p-n').value.trim(),k=d('p-k');if(!n)return bad('Wpisz nazwę produktu.','p-n');if(!(k>0&&k<=950))return bad('Wpisz kalorie w 100 g, od 1 do 950.','p-k');const x={...(own||{}),n,k:Math.round(k)};for(const m of['b','c','f']){const v=d('p-'+m);if(v<0||v>100)return bad('W 100 g może być od 0 do 100 g.','p-'+m);x[m]=r1(v)}if(x.b+x.c+x.f>105)return bad('Suma białka, węgli i tłuszczu nie może przekroczyć 100 g.','p-b');const old=own;own=null;if(old?.n&&!old.e){const l=mine().filter(y=>!same(old,y));A.quiet('foods',{t:'foods',l})}keep({...x,u:Date.now()});open(x)}

const ACT={foodadd:()=>{q='';on=null;msg='';A.openPanel('fooddb')},foodman:manual,fdpick:b=>{const x=L0[+b.dataset.i];if(x)open(mine().find(y=>same(x,y))||x)},fdnet:net,fdscan:scan,fdstep:b=>setG(g+ +b.dataset.n),fdset:b=>setG(b.dataset.n),fdown:()=>{own=q.trim()?{n:q.trim()}:null;A.openPanel('foodown')},fdfix:()=>{own={...P};A.openPanel('foodown')}};
const input=t=>{if(t.id==='fd-q'){q=t.value;ref();return true}if(t.id==='fd-g'){setG(t.value.replace(/\D/g,''),true);return true}return false};
const submit=f=>f.dataset.f==='fdadd'?(add(),true):f.dataset.f==='fdown'?(saveOwn(),true):false;
const enter=t=>t.id==='fd-q'?(net(),true):false;
return{P:{fooddb:pDb,foodp:pP,foodown:pOwn},ACT,input,submit,enter,_:{BASE,prod}}}
