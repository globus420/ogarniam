"""Jak wyglada wyszukiwarka i robots.txt: tylko budowa strony, bez tresci przepisow."""
import re,urllib.request,urllib.parse
H={'User-Agent':'Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1'}
def get(u):
    try:
        r=urllib.request.urlopen(urllib.request.Request(u,headers=H),timeout=30);return r.status,r.geturl(),r.read().decode('utf-8','replace')
    except Exception as x:return getattr(x,'code',0),u,repr(x)
for u in('https://aniagotuje.pl/robots.txt','https://www.kwestiasmaku.com/robots.txt','https://www.przepisy.pl/robots.txt'):
    s,f,t=get(u);print('==',u,s);print(t[:900])
for u in('https://aniagotuje.pl/szukaj?s=sernik','https://aniagotuje.pl/przepisy/szukaj?s=sernik','https://aniagotuje.pl/?s=sernik','https://www.kwestiasmaku.com/szukaj?search_api_fulltext=sernik','https://www.przepisy.pl/przepisy/szukaj?q=sernik','https://www.tiktok.com/search?q=fit%20sernik'):
    s,f,t=get(u);l=re.findall(r'<a[^>]+href="([^"]+)"[^>]*>(.*?)</a>',t,re.S);z=[(h,re.sub(r'<[^>]+>|\s+',' ',x).strip()[:70]) for h,x in l];z=[q for q in z if 'sernik' in (q[0]+q[1]).lower()]
    print('==',u,s,f,len(t),'linkow',len(l));print(*z[:14],sep='\n')
    m=re.search(r'(<(?:article|div|li|a)[^>]*>(?:(?!<(?:article|li)).){0,500}sernik(?:(?!</a>).){0,300})',t,re.S|re.I);print('BUDOWA',re.sub(r'\s+',' ',m.group(1))[:700] if m else '-')
