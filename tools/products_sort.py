"""Polskie nazwy i produkty ze zdjeciem ida na poczatek listy: products_sort.py WEJSCIE WYJSCIE"""
import re,sys,unicodedata,collections
raw=open(sys.argv[1],encoding='utf-8').read();head,body=raw.split('`')[0],raw.split('`')[1]
rows=[l.split('|') for l in body.split('\n')]
norm=lambda s:unicodedata.normalize('NFD',s.lower().replace('ł','l')).encode('ascii','ignore').decode()
tok=lambda s:[t for t in re.findall(r'[a-z]{3,}',norm(s))]
P=collections.Counter();O=collections.Counter()
for r in rows:
    for t in set(tok(r[0])):(P if r[8].startswith('590') else O)[t]+=1
# slowa obce czeste takze na polskich opakowaniach
EN=set('the with and milk cheese chocolate butter cream peanut protein bar sugar free natural organic original classic extra dark white fruit juice drink water light vanilla strawberry bio premium mix snack chips cocoa coconut almond hazelnut slices processed chicken sauce tomato rice bread yogurt yoghurt lait fromage avec sans und mit milch kase noix melk'.split())
def pl(r):
    n=r[0]
    if re.search(r'[ąćęłńśźżĄĆĘŁŃŚŹŻ]',n):return 1
    t=tok(n)
    if not t:return 0
    g=sum(1 if x not in EN and P[x]>=2 and P[x]>=O[x] else 0 for x in t)
    return 1 if g>=len(t)/2 else 0
out=[];bad=0
for i,r in enumerate(rows):
    if float(r[2] or 0)<=0:bad+=1;continue
    p=pl(r);out.append((i+(0 if p else 9000)-(1500 if r[9] else 0),p,r))
out.sort(key=lambda x:x[0]);n=[r for _,_,r in out]
print('polskie nazwy',sum(p for _,p,_ in out),'z',len(out),'odrzucone',bad)
sh=collections.Counter(c for r in n for c in r[7]);print(dict(sh))
for c in 'BL':
    l=[r for r in n if c in r[7]];print(c,len(l),'zdjecia',sum(bool(r[9]) for r in l));print('\n'.join('  '+' | '.join(r[:3]) for r in l[:25]))
t='\n'.join('|'.join(r) for r in n);assert '`' not in t and '\\' not in t and '${' not in t
open(sys.argv[2],'w',encoding='utf-8').write(head+'`'+t+'`;\n');print(len(t.encode())//1024,'kB')
