/* 3.4: baza produktów. Podstawowe produkty są tutaj, sklepowe w js/products.js (wyciąg z otwartej bazy Open Food Facts, licencja ODbL),
   a czego tam nie ma, tego szukamy w internecie.
   Użyte produkty zapisują się w items/foods, więc następnym razem działają też bez internetu. */
'use strict';
function makeFood(A,L){
const{addFood,bad,norm,nf,num,nat3,manual}=L.food,e=A.esc,ic=A.ic,V=id=>document.getElementById(id),r1=v=>Math.round(num(v)*10)/10;
/* nazwa|kcal|białko|węgle|tłuszcz w 100 g|typowa porcja w g|nazwa porcji. Wartości orientacyjne. */
/* u: jednostka w aplikacji, d: ile gramów waży mililitr (oleje są lżejsze od wody) */
const ML=/^(Mleko|Napój|Kefir|Maślanka|Śmietanka|Sok |Cola|Piwo|Wino|Wódka|Whisky|Kawa|Herbata|Lemoniada|Kompot|Woda smakowa|Mrożona herbata|Kwas chlebowy|Drink|Smoothie|Jogurt pitny|Rosół|Zupa|Żurek|Krupnik|Barszcz|Grochówka|Sos sojowy|Passata)/,OL=/^(Oliwa|Olej)/;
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
Wino wytrawne|83|0.1|2.5|0|150|kieliszek
Mielone z indyka|150|20|0|7.5|150|porcja
Udko z kurczaka, surowe|170|18|0|11|150|sztuka
Filet z udka kurczaka, surowy|125|19.5|0|5|150|porcja
Wątróbka drobiowa|120|17|1|5|150|porcja
Łopatka wieprzowa, surowa|190|19|0|12.5|150|porcja
Karkówka, surowa|240|17|0|19|150|porcja
Polędwiczka wieprzowa, surowa|115|21|0|3|150|porcja
Kabanosy|450|25|2|38|30|sztuka
Mintaj, surowy|75|17|0|0.6|150|filet
Pstrąg, surowy|130|20|0|5.5|200|sztuka
Łosoś wędzony|180|22|0.5|10|50|2 plastry
Paluszki rybne|200|12|18|9|100|4 sztuki
Parmezan|400|36|0|28|10|łyżka
Serek śmietankowy|240|5.5|4|23|25|łyżka
Serek śmietankowy light|150|8|5|11|25|łyżka
Mozzarella light|165|19|1.5|9|125|kulka
Camembert|300|20|0.5|24|30|kawałek
Ser żółty light|265|30|0|16|25|plaster
Twaróg sernikowy|120|12|4|6|100|porcja
Mascarpone|400|4|4|41|30|łyżka
Śmietanka 30%|290|2.2|3|30|30|2 łyżki
Śmietanka 12%|130|2.8|4|12|30|2 łyżki
Maślanka|40|3.3|4.5|0.7|250|szklanka
Mleko kokosowe z puszki|180|1.6|3|18|100|porcja
Napój sojowy|35|3.3|0.8|1.9|250|szklanka
Tempeh|190|19|8|11|100|porcja
Kapusta biała|25|1.3|4.5|0.1|150|porcja
Kapusta pekińska|15|1.2|2|0.2|100|porcja
Por|30|1.5|5|0.3|100|pół sztuki
Seler korzeniowy|30|1.5|5|0.3|100|kawałek
Pietruszka korzeń|45|2.5|8|0.5|60|sztuka
Burak gotowany|44|1.7|8|0.2|150|sztuka
Fasolka szparagowa|31|1.8|5|0.2|150|porcja
Dynia|26|1|5|0.1|200|porcja
Bakłażan|25|1|4|0.2|200|sztuka
Rzodkiewka|16|0.7|2.5|0.1|60|4 sztuki
Czosnek|140|6.4|30|0.5|4|ząbek
Cytryna|29|1.1|7|0.3|60|pół sztuki
Oliwki zielone|140|1|2|14.5|30|10 sztuk
Suszone pomidory w oleju|210|5|17|14|30|4 sztuki
Pomidory krojone z puszki|22|1.1|3.5|0.2|400|puszka
Passata pomidorowa|35|1.6|6|0.2|200|porcja
Koncentrat pomidorowy|90|4.5|16|0.5|30|2 łyżki
Ogórek kiszony|12|0.6|1.5|0.1|60|sztuka
Biała fasola z puszki|95|6.5|14|0.5|120|pół puszki
Groch łuskany, suchy|340|23|52|1.5|50|porcja
Edamame|120|11|9|5|100|porcja
Kasza manna|350|11|73|1.3|40|4 łyżki
Bulgur, suchy|345|12|68|1.5|50|porcja
Kasza pęczak, sucha|345|10|70|2|50|porcja
Makaron ryżowy, suchy|360|7|80|0.7|70|porcja
Papier ryżowy|340|1|83|0|10|arkusz
Mąka żytnia|330|8|70|1.5|100|porcja
Mąka pełnoziarnista|335|12|62|2.2|100|porcja
Mąka ziemniaczana|340|0.5|84|0.1|15|łyżka
Bułka tarta|355|11|70|3|15|łyżka
Tortilla pełnoziarnista|295|9|45|7|62|sztuka
Chleb tostowy|265|8|49|3.5|30|kromka
Pita|265|9|54|1.2|60|sztuka
Bajgiel|260|10|51|1.5|100|sztuka
Ciasto francuskie|380|6|36|23|100|porcja
Kakao|360|22|18|20|10|łyżka
Wiórki kokosowe|650|6|10|63|10|łyżka
Daktyle suszone|282|2.5|68|0.4|10|sztuka
Żurawina suszona|320|0.3|79|1|20|łyżka
Tahini|640|20|12|56|15|łyżka
Śliwki|46|0.7|10|0.3|60|2 sztuki
Brzoskwinia|39|0.9|9|0.2|150|sztuka
Ananas|50|0.5|12|0.1|100|2 plastry
Wiśnie|50|1|11|0.3|100|porcja
Budyń w proszku|350|0.5|86|0.2|40|opakowanie
Galaretka w proszku|365|9|82|0|75|opakowanie
Biszkopty|390|8|78|4|5|sztuka
Ciastka owsiane|450|7|65|18|15|sztuka
Kukurydza na popcorn|365|11|65|4.5|40|garść
Popcorn|385|12|65|4.5|25|miska
Sos sojowy|60|8|6|0|15|łyżka
Syrop klonowy|265|0|66|0|15|łyżka
Masło klarowane|880|0|0|99.8|10|łyżka
Gnocchi|160|4|34|0.5|200|porcja
Kopytka|150|4|31|1|200|porcja
Kluski śląskie|130|2|30|0.3|200|8 sztuk
Fasolka po bretońsku|130|7|13|5.5|350|talerz
Leczo|70|3|6|4|350|talerz
Gołąbki|120|6.5|11|5.5|250|2 sztuki
Zupa ogórkowa|45|1.5|6|1.8|350|talerz
Krupnik|50|2|8|1.2|350|talerz
Barszcz czerwony|25|0.8|5|0.3|300|talerz
Grochówka|85|5|10|3|350|talerz
Napój migdałowy|24|0.5|2.5|1.1|250|szklanka
Kasza gryczana, ugotowana|110|4|21|1|200|porcja
Kasza jaglana, ugotowana|115|3.5|23|1|200|porcja
Kasza jęczmienna, ugotowana|115|3|24|0.5|200|porcja
Kawa czarna|2|0.1|0.3|0|250|kubek
Herbata bez cukru|1|0|0.2|0|250|kubek
Cola bez cukru|0.4|0|0|0|330|puszka
Napój energetyczny bez cukru|3|0|0.6|0|500|puszka
Sok jabłkowy|46|0.1|11|0.1|250|szklanka
Piwo bezalkoholowe|25|0.3|5.5|0|500|butelka
Wino musujące|75|0.2|1.5|0|120|kieliszek
Wódka|222|0|0|0|40|kieliszek
Whisky|235|0|0|0|40|kieliszek
Baton czekoladowy|490|5|61|25|50|sztuka
Toffi i karmelki|400|2|80|9|10|sztuka
Kotlet z kurczaka w panierce|230|20|12|11|150|sztuka
Pulpety w sosie|140|9|6|9|250|porcja
Zapiekanka z pieczarkami i serem|210|9|28|7|250|sztuka
Croissant|406|8|45|21|60|sztuka
Jogurt owocowy|85|3.5|13|2|150|kubek
Jogurt pitny owocowy|72|2.9|12|1.4|250|butelka
Lemoniada|40|0|10|0|250|szklanka
Owsianka na mleku|105|4.2|15|3|300|miska
Sernik|300|8|28|17|120|kawałek
Szarlotka|250|3|37|10|120|kawałek
Ciasto czekoladowe|370|5|48|17|80|kawałek
Makowiec|340|7|47|14|80|kawałek
Tort|320|4|38|17|120|kawałek
Ciastko|480|6|65|21|15|sztuka
Wafelek w czekoladzie|520|6|59|28|35|sztuka
Żelki|340|6|77|0.2|30|garść
Cukierek czekoladowy|500|5|58|27|12|sztuka
Płatki śniadaniowe czekoladowe|385|8|76|4|40|porcja
Pasztet|290|13|6|24|30|porcja
Salami|420|21|1.5|37|20|4 plastry
Kiełbasa krakowska|160|22|1|7.5|30|3 plastry
Ser topiony|260|12|5|21|20|trójkącik
Serek homogenizowany waniliowy|130|7|14|5|150|kubek
Sałatka grecka|95|3|4|7.5|250|porcja
Sałatka z kurczakiem|115|10|4|6.5|300|porcja
Surówka z kapusty|70|1.2|7|4|120|porcja
Mizeria|55|1.2|4|3.8|120|porcja
Puree ziemniaczane|105|2|15|4|200|porcja
Ziemniaki pieczone|140|2.5|23|4.5|200|porcja
Warzywa na patelnię|60|2|7|2.5|200|porcja
Ryba w panierce, smażona|220|15|12|12|150|filet
Śledź w śmietanie|210|9|6|17|100|porcja
Nuggetsy z kurczaka|260|15|16|15|100|6 sztuk
Kurczak z rożna|215|24|0.5|13|200|ćwiartka
Skrzydełka z kurczaka, pieczone|250|24|1|17|150|3 sztuki
Gulasz wieprzowy|130|12|4|7.5|250|porcja
Karkówka z grilla|290|24|0.5|21|150|porcja
Wrap z kurczakiem|210|12|22|8|250|sztuka
Gyros z frytkami|200|9|18|10|450|porcja
Lasagne|150|8|13|7|350|porcja
Spaghetti bolognese|130|7|16|4.2|400|talerz
Spaghetti carbonara|190|8|21|8.5|350|talerz
Risotto|140|4|21|4.5|300|porcja
Kurczak curry z ryżem|130|8|15|4.3|400|porcja
Ramen|75|5|7|3|600|miska
Zupa krem|60|1.5|7|3|350|talerz
Sos czosnkowy|320|2|6|32|30|2 łyżki
Sos pieczeniowy|60|1.5|6|3.5|60|4 łyżki
Smoothie owocowe|55|0.7|12|0.3|250|szklanka
Kompot|40|0.1|10|0|250|szklanka
Woda smakowa|20|0|5|0|500|butelka
Mrożona herbata|30|0|7.3|0|500|butelka
Kwas chlebowy|30|0.2|7|0|500|butelka
Drink z sokiem|85|0.1|8|0|250|szklanka`.split('\n').map(l=>{const[n,k,b,c,f,s,sn]=l.split('|');const x={n,k:+k,b:+b,c:+c,f:+f,s:+s,sn};if(ML.test(n))x.u='ml';if(OL.test(n)){x.u='ml';x.d=.92}return x});
const mine=()=>(A.all().foods?.l||[]).map(x=>typeof x.u==='number'?(({u,...y})=>({...y,at:x.at||u}))(x):x),same=(a,b)=>a.e&&b.e?a.e===b.e:norm(a.n)===norm(b.n)&&(a.m||'')===(b.m||'');
/* Baza sklepowa: plik wczytuje się dopiero przy pierwszym otwarciu */
const SH={B:'Biedronka',L:'Lidl',K:'Kaufland',A:'Auchan',C:'Carrefour',Z:'Żabka',D:'Dino',N:'Netto',S:'Aldi',R:'Rossmann'};
let DB=null,ldn=0,sh='',lim=30,CH=[];
/* W bazie bywa pomylona jednostka: suche rzeczy nie są w mililitrach, a kaloryczne tylko wtedy, gdy to olej, syrop, śmietana albo alkohol */
const LQ=/olej|oliw|\boil\b|aceite|syrop|smietan|likier|wodka|whisk|\bgin\b|\brum\b|mleko|cream|sos\b|sauce|majonez|ketchup/,DRY=/baton|ciast|czekolad|chips|cukier|proszk|suszon|granul|instant|plat(ek|ki)|makaron|\bbar\b|protein crisp|przypraw|kawa (mielon|ziarn)/;
function parse(t){const o=[];for(const l of String(t||'').split('\n')){const[n,m,k,b,c,f,s,h,x,i,z]=l.split('|');if(!n||!(+k>0))continue;const pk=parseInt(z)||0,t=norm(n+' '+(m||'')),ml=/m$/.test(z||'')&&(+k<=150||LQ.test(t))&&!DRY.test(t);o.push({n,...(m?{m}:{}),k:+k,b:+b||0,c:+c||0,f:+f||0,...(+s?{s:+s,sn:'porcja'}:{}),...(ml?{u:'ml'}:{}),...(pk>=10&&pk<=3000?{pk}:{}),h:h||'',...(x?{e:x,...(i?{i}:{})}:{}),t})}return o}
function load(cb){if(DB)return cb?.();if(cb)wait.push(cb);if(ldn)return;ldn=1;const s=document.createElement('script');s.src='js/products.js';s.onload=()=>{DB=parse(window.PRODUKTY);window.PRODUKTY='';const n={};for(const x of DB)for(const c of x.h)n[c]=(n[c]||0)+1;CH=Object.keys(SH).filter(c=>n[c]>=60);ref();wait.splice(0).forEach(f=>f())};s.onerror=()=>{ldn=0;s.remove();ref();wait.splice(0).forEach(f=>f())};document.head.append(s)}
const wait=[],strip=({h,t,...x})=>x;
function shopHit(s){const w=norm(s).split(/\s+/).filter(Boolean),f=w[0]||'',o=[[],[],[]];for(const x of DB||[]){if(sh&&!x.h.includes(sh))continue;if(!w.every(v=>x.t.includes(v)))continue;o[!f||x.t.startsWith(f)?0:x.t.includes(' '+f)?1:2].push(x)}return o.flat()}
let q='',on=null,busy=false,msg='',P=null,g=100,own=null;
const hit=l=>{const w=norm(q).split(/\s+/).filter(Boolean);return l.filter(x=>{const t=norm(x.n+' '+(x.m||''));return w.every(s=>t.includes(s))})};
/* Zaczynające się od wpisanego słowa są wyżej */
const rank=l=>{const s=norm(q).trim();return[...l].sort((a,b)=>(norm(b.n).startsWith(s)?1:0)-(norm(a.n).startsWith(s)?1:0))};
/* Zdjęcie opakowania z Open Food Facts (CC BY-SA). i: język i wersja, r na końcu: folder bez zer z przodu */
const photo=(x,w=200)=>{const m=Native&&x.e&&/^([a-z]{2})(\d{1,4})(r?)$/.exec(x.i||'');if(!m)return'';const c=m[3]?x.e:x.e.padStart(13,'0'),d=c.length>8?[c.slice(0,3),c.slice(3,6),c.slice(6,9),c.slice(9)].join('/'):c;return`<img src="https://images.openfoodfacts.org/images/products/${d}/front_${m[1]}.${m[2]}.${w}.jpg" alt="" loading="lazy" decoding="async">`};
const pic=(x,cls='',w)=>Pics.pic(Pics.kind(norm(x.n)),cls,photo(x,w)||(x.m?'':Pics.img(x.n)));
let L0=[];
const row=(x,i,act='fdpick')=>{const w=[x.m,...[...(x.h||'')].filter(c=>c!==sh).map(c=>SH[c])].filter(Boolean).join(', ');return`<li><button class="wp fdr" data-act="${act}" data-i="${i}" aria-label="${e(x.n)}, ${nf(x.k)} kcal w 100 ${x.u==='ml'&&!x.d?'ml':'g'}">${pic(x)}<span class="grow">${e(x.n)}${w?`<small class="mut">${e(w)}</small>`:''}</span><span class="fdk num"><b>${nf(x.k)}</b><small class="mut">kcal${x.u==='ml'&&!x.d?', 100 ml':''}</small></span></button></li>`};
function list(){L0=[];const add=(t,l)=>{if(!l.length)return'';const a=L0.length;L0.push(...l);return`<div class="card"><div class="row sp"><b>${t}</b><span class="mut sm">w 100 g lub ml</span></div><ul class="ql">${l.map((x,i)=>row(x,a+i)).join('')}</ul></div>`},s=q.trim(),m=[...mine()].sort((a,b)=>num(b.at||b.u)-num(a.at||a.u));
 const more=(t,l)=>add(t,l.slice(0,lim))+(l.length>lim?`<button class="btn full" data-act="fdmore">Pokaż więcej (${nf(l.length-lim)})</button>`:'');
 if(sh){const l=shopHit(s);return more(SH[sh],l)+(l.length?'':`<p class="mut">Brak takiego produktu z tego sklepu. Zajrzyj do „Wszystkie”.</p>`)}
 if(!s)return add('Ostatnie',m.slice(0,12))+(m.length?'':'<p class="mut">Wpisz nazwę, na przykład „ryż” albo „skyr”.</p>')+add('Często wybierane',BASE.filter(x=>['Jajko','Pierś z kurczaka, surowa','Ryż biały, ugotowany','Płatki owsiane','Banan','Twaróg półtłusty','Chleb żytni','Skyr naturalny'].includes(x.n)));
 const a=hit(m).slice(0,8),b=rank(hit(BASE)).slice(0,8),z=shopHit(s).filter(x=>!a.some(y=>same(x,y))),c=(on&&on.q===norm(s)?on.l:[]).filter(x=>!a.some(y=>same(x,y))&&!z.some(y=>same(x,y)));
 return add('Twoje produkty',a)+add('Podstawowe',b)+more('Ze sklepu',z)+(DB||!ldn?'':'<p class="note">Wczytuję produkty…</p>')+(Native?busy?'<p class="note">Szukam w bazie produktów…</p>':on&&on.q===norm(s)?add('Z internetu',c)+(c.length?'':`<p class="note">${msg||'W internecie nie ma więcej wyników.'}</p>`):s.length>1?`<button class="btn full" data-act="fdnet">${ic('search')}Szukaj też w internecie</button>`:'':'')+(a.length||b.length||c.length||z.length?'':'<p class="mut">Brak wyników. Możesz dodać własny produkt.</p>')}
const cnt=()=>DB?`W telefonie masz ${nf(DB.length+BASE.length)} produktów. `:'';
const chips=()=>CH.length?`<div class="chips hsc">${[['','Wszystkie'],...CH.map(c=>[c,SH[c]])].map(([k,n])=>`<button type="button" class="chip${sh===k?' on':''}" data-act="fdshop" data-k="${k}" aria-pressed="${sh===k}">${n}</button>`).join('')}</div>`:'';
function pDb(){load();return['Dodaj posiłek',`<div class="row" style="gap:8px"><input id="fd-q" class="grow" type="search" aria-label="Szukaj produktu" placeholder="Szukaj produktu" value="${e(q)}" enterkeyhint="search" autocomplete="off">${nat3()?`<button class="btn sq" style="height:50px;width:54px" data-act="fdscan" aria-label="Skanuj kod kreskowy">${ic('scan')}</button>`:''}</div><button class="rcb" data-act="recipes">${Pics.pic('pasta')}<span class="grow"><b>Przepisy</b><small class="mut">Śniadania, obiady, kolacje i przekąski</small></span>${ic('right')}</button><div id="fd-c">${chips()}</div><div class="stack" id="fd-l">${list()}</div><div class="row"><button class="btn grow" data-act="foodman">Wpisz kalorie</button><button class="btn grow" data-act="fdown">Własny produkt</button></div><p class="mut sm"><span id="fd-n">${cnt()}</span>Produkty ze sklepów pochodzą z Open Food Facts (licencja ODbL). Dodają je użytkownicy, więc porównaj wartości z opakowaniem. Zdjęcia: Open Food Facts, CC BY-SA.${Native?'':' Skaner kodów działa w aplikacji na iPhonie.'}</p>`]}
const ref=()=>{const l=V('fd-l'),c=V('fd-c');if(l)l.innerHTML=list();if(c&&!c.innerHTML)c.innerHTML=chips();const m=V('fd-n');if(m)m.textContent=cnt()};

/* ===== Open Food Facts ===== */
const FL='code,product_name,product_name_pl,brands,nutriments,serving_quantity,image_front_small_url';
/* Dane z sieci: sprawdzamy każdą wartość, nazwy trafiają na ekran tylko jako tekst */
function prod(x){const t=x?.nutriments||{},v=k=>{const n=parseFloat(t[k]);return n>=0&&n<=1000?n:0},kc=v('energy-kcal_100g')||(parseFloat(t['energy_100g'])>0?parseFloat(t['energy_100g'])/4.184:0),n=String(x?.product_name_pl||x?.product_name||'').replace(/\s+/g,' ').trim().slice(0,80),br=x?.brands,m=String(Array.isArray(br)?br[0]||'':br||'').split(',')[0].trim().slice(0,40),s=parseFloat(x?.serving_quantity);if(!n||!(kc>0&&kc<=950))return null;return{n,...(m&&!norm(n).includes(norm(m))?{m}:{}),k:Math.round(kc),b:r1(Math.min(100,v('proteins_100g'))),c:r1(Math.min(100,v('carbohydrates_100g'))),f:r1(Math.min(100,v('fat_100g'))),...(s>0&&s<=1000?{s:Math.round(s),sn:'porcja'}:{}),...(/^\d{6,14}$/.test(x.code||'')?{e:String(x.code),...im(x)}:{})}}
const im=x=>{const c=String(x.code),z=c.padStart(13,'0'),d=v=>[v.slice(0,3),v.slice(3,6),v.slice(6,9),v.slice(9)].join('/'),m=/^https:\/\/images\.openfoodfacts\.org\/images\/products\/([\d/]+)\/front_([a-z]{2})\.(\d{1,4})\.\d+\.jpg$/.exec(x.image_front_small_url||'');return!m?{}:m[1]===d(z)?{i:m[2]+m[3]}:m[1]===(c.length>8?d(c):c)?{i:m[2]+m[3]+'r'}:{}};
async function get(t,name){if(nat3())return Native.ask(t,25000,{name});const u=t==='food'?`https://pl.openfoodfacts.org/cgi/search.pl?search_terms=${encodeURIComponent(name)}&search_simple=1&action=process&json=1&page_size=24&fields=${FL}`:`https://world.openfoodfacts.org/api/v2/product/${encodeURIComponent(name)}?fields=${FL}`;try{const r=await fetch(u);return{ok:true,json:await r.text()}}catch{return{ok:false,err:'net'}}}
async function net(){const s=q.trim(),k=norm(s);if(s.length<2||busy||!Native)return;document.activeElement?.blur?.();busy=true;msg='';ref();const r=await get('food',s);busy=false;let l=[];try{const o=r?.ok?JSON.parse(r.json):null;l=(o?.products||o?.hits||[]).map(prod).filter(Boolean)}catch{}if(!r?.ok)msg='Baza produktów nie odpowiada. Spróbuj za chwilę.';const u=[];for(const x of l)if(!u.some(y=>same(x,y)))u.push(x);on={q:k,l:u.slice(0,20)};ref()}
async function byCode(c){const h=mine().find(x=>x.e===c);if(h)return open(h);await new Promise(r=>load(r));const z=(DB||[]).find(x=>x.e===c);if(z)return open(strip(z));A.toast('Szukam produktu…');const r=await get('foodCode',c);let x=null;try{x=r?.ok?prod({...(JSON.parse(r.json).product||{}),code:c}):null}catch{}if(x)return open(x);if(!r?.ok)return A.toast('Baza produktów nie odpowiada. Spróbuj za chwilę.');own={e:c};A.openPanel('foodown');A.toast('Tego produktu nie ma w bazie. Przepisz wartości z opakowania.')}
async function scan(){const r=await Native.ask('scan',600000);if(r?.ok&&/^\d{6,14}$/.test(r.code||''))return byCode(r.code);if(r?.err==='camera')A.toast('Zezwól na dostęp do aparatu w Ustawieniach iPhone\'a.');else if(r?.err)A.toast('Aparat jest teraz niedostępny.')}

/* ===== Ilość ===== */
const un=()=>P.u||'g',gr=()=>g*(P.d||1),calc=()=>{const w=gr();return{k:Math.round(P.k*w/100),b:r1(P.b*w/100),c:r1(P.c*w/100),f:r1(P.f*w/100)}},wd=v=>(Math.max(1,String(v).length)+.25)+'ch';
let after=null,meal='';function open(x,cb,me){P=x;after=cb||null;meal=me||api.before?.()||'';g=num(x.g)||num(x.s)||(x.u==='ml'?250:100);A.openPanel('foodp')}
const kpi=()=>{const c=calc();return`<div><p class="num">${nf(c.k)}</p><small>kcal</small></div><div><p class="num">${nf(c.b)} g</p><small>białko</small></div><div><p class="num">${nf(c.c)} g</p><small>węgle</small></div><div><p class="num">${nf(c.f)} g</p><small>tłuszcz</small></div>`};
function pP(){if(!P)return pDb();const ml=un()==='ml',st=ml?(P.d?5:50):10,ch=[...(P.s?[[P.s,P.sn||'porcja']]:[]),...(P.s?[[P.s*2,'2 × '+(P.sn||'porcja')]]:[]),...(P.d?[[5,'łyżeczka'],[15,'łyżka'],[30,'2 łyżki']]:ml?[[250,'szklanka'],[330,'puszka'],[500,'butelka']]:[[50],[100],[150],[200]]),...(P.pk?[[P.pk,'całe opakowanie']]:[])].filter(([v],i,l)=>l.findIndex(q=>q[0]===v)===i);
 return[P.n,`<div class="row" style="gap:16px">${pic(P,'xl',400)}<div class="grow">${P.m?`<b>${e(P.m)}</b>`:''}<p class="mut">${nf(P.k)} kcal w 100 ${P.d?'g':un()}</p></div></div><form id="pf" data-f="fdadd" class="card stack"><div class="stepper"><button type="button" class="btn sq" data-act="fdstep" data-n="-${st}" aria-label="Mniej o ${st} ${un()}">${ic('minus')}</button><label class="wv"><input id="fd-g" class="num" inputmode="numeric" maxlength="4" aria-label="${ml?'Mililitry':'Gramy'}" value="${g}" style="width:${wd(g)}" enterkeyhint="done"><span>${un()}</span></label><button type="button" class="btn sq" data-act="fdstep" data-n="${st}" aria-label="Więcej o ${st} ${un()}">${ic('plus')}</button></div><div class="chips">${ch.map(([v,n])=>`<button type="button" class="chip" data-act="fdset" data-n="${v}">${n?`${e(n)}, ${v} ${un()}`:v+' '+un()}</button>`).join('')}</div><div class="seg sg4" role="group" aria-label="Posiłek">${[['s','Śniadanie'],['o','Obiad'],['w','Kolacja'],['p','Przekąski']].map(([k,n])=>`<button type="button" data-act="fdme" data-k="${k}" aria-pressed="${meal===k}">${n}</button>`).join('')}</div><div class="kpi kpi4" id="fd-k">${kpi()}</div><p id="derr" class="err" role="alert"></p><button class="btn pri full">${ic('plus')}Dodaj</button></form><p class="mut sm" style="text-align:center">W 100 ${P.d?'g':un()}: ${nf(P.k)} kcal, białko ${nf(P.b)} g, węgle ${nf(P.c)} g, tłuszcz ${nf(P.f)} g</p><button class="btn full" data-act="fdfix">Popraw wartości</button><button class="btn full" data-act="foodadd">Wróć do listy</button>`]}
const setG=(v,w)=>{g=Math.max(0,Math.min(5000,Math.round(num(v))));const i=V('fd-g');if(i){if(!w)i.value=g;i.style.width=wd(i.value)}const k=V('fd-k');if(k)k.innerHTML=kpi()};
const keep=x=>{const l=mine().filter(y=>!same(x,y));A.setItem('foods',{t:'foods',l:[x,...l].slice(0,200)})};
function add(){if(!(g>=1&&g<=5000))return bad(`Wpisz od 1 do 5000 ${un()}.`,'fd-g');const c=calc(),cb=after;after=null;keep({...P,g,at:Date.now()});cb?.();addFood({n:`${P.n.replace(/, (ugotowan\w|gotowane|pieczon\w|sur\w+|such\w)$/,'')}, ${nf(g)} ${un()}`.slice(0,90),...c,g:Math.round(gr()),...(meal?{me:meal}:{})})}

/* ===== Własny produkt ===== */
function pOwn(){const x=own||{},v=k=>x[k]!=null?String(x[k]).replace('.',','):'';return[x.k!=null?'Popraw produkt':'Własny produkt',`<form id="pf" data-f="fdown" class="stack"><label>Nazwa<input id="p-n" maxlength="60" value="${e(x.n||'')}" enterkeyhint="done"></label><label class="sw"><span>To płyn<small class="mut" style="display:block;font-weight:500">Porcje podajesz wtedy w ml</small></span><input type="checkbox" id="p-ml" ${x.u==='ml'?'checked':''}></label><p class="lb">Wartości w 100 g lub 100 ml, z tyłu opakowania</p><label>Kalorie (kcal)<input id="p-k" inputmode="decimal" maxlength="5" value="${v('k')}"></label><div class="row">${[['b','Białko'],['c','Węgle'],['f','Tłuszcz']].map(([k,n])=>`<label class="grow sm">${n} (g)<input id="p-${k}" inputmode="decimal" maxlength="5" value="${v(k)}"></label>`).join('')}</div>${x.e?`<p class="mut sm">Kod ${e(x.e)}. Następnym razem skaner rozpozna ten produkt.</p>`:''}<p id="derr" class="err" role="alert"></p><button class="btn pri full">Zapisz i wpisz ilość</button></form>`]}
function saveOwn(){const d=id=>num(String(V(id).value).replace(',','.')),n=V('p-n').value.trim(),k=d('p-k');if(!n)return bad('Wpisz nazwę produktu.','p-n');if(!(k>0&&k<=950))return bad('Wpisz kalorie w 100 g, od 1 do 950.','p-k');const x={...(own||{}),n,k:Math.round(k)};for(const m of['b','c','f']){const v=d('p-'+m);if(v<0||v>100)return bad('W 100 g może być od 0 do 100 g.','p-'+m);x[m]=r1(v)}if(x.b+x.c+x.f>105)return bad('Suma białka, węgli i tłuszczu nie może przekroczyć 100 g.','p-b');if(V('p-ml').checked)x.u='ml';else{delete x.u;delete x.d}const old=own;own=null;if(old?.n&&!old.e){const l=mine().filter(y=>!same(old,y));A.quiet('foods',{t:'foods',l})}keep({...x,at:Date.now()});open(x)}

const ACT={foodadd:()=>{q='';sh='';lim=30;on=null;msg='';A.openPanel('fooddb')},foodman:manual,fdpick:b=>{const x=L0[+b.dataset.i];if(x)open(mine().find(y=>same(x,y))||strip(x))},fdmore:()=>{lim+=40;ref()},fdshop:b=>{sh=b.dataset.k;lim=30;A.haptic();document.querySelectorAll('[data-act=fdshop]').forEach(x=>{x.classList.toggle('on',x===b);x.setAttribute('aria-pressed',String(x===b))});ref()},fdnet:net,fdscan:scan,fdstep:b=>setG(g+ +b.dataset.n),fdset:b=>setG(b.dataset.n),fdme:b=>{meal=b.dataset.k;A.haptic();document.querySelectorAll('[data-act=fdme]').forEach(x=>x.setAttribute('aria-pressed',String(x===b)))},fdown:()=>{own=q.trim()?{n:q.trim()}:null;A.openPanel('foodown')},fdfix:()=>{own={...P};A.openPanel('foodown')}};
const input=t=>{if(t.id==='fd-q'){q=t.value;lim=30;ref();return true}if(t.id==='fd-g'){setG(t.value.replace(/\D/g,''),true);return true}return false};
const submit=f=>f.dataset.f==='fdadd'?(add(),true):f.dataset.f==='fdown'?(saveOwn(),true):false;
const enter=t=>t.id==='fd-q'?(net(),true):false;
document.addEventListener('error',v=>{const t=v.target;if(t?.matches?.('.fpic img'))t.remove()},true);document.addEventListener('load',v=>{const t=v.target;if(t?.matches?.('.fpic img'))t.classList.add('on')},true);
/* Podpowiedzi dla pola w zakładce Jedzenie: najpierw Twoje, potem podstawowe i sklepowe */
function hits(s,n=6){load();const o=q,oz=sh;q=s;sh='';const a=hit(mine()).slice(0,3),b=rank(hit(BASE)).slice(0,4).filter(x=>!a.some(y=>same(x,y))),z=shopHit(s).slice(0,40).filter(x=>![...a,...b].some(y=>same(x,y)));q=o;sh=oz;return[...a,...b,...z].slice(0,n)}
const api={P:{fooddb:pDb,foodp:pP,foodown:pOwn},ACT,input,submit,enter,hits,row,open,mine:x=>mine().find(y=>same(x,y))||strip(x),load,before:null,_:{BASE,prod,parse,db:()=>DB}};return api}
