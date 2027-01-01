"""Zdjecia na otwartych licencjach (CC0, PDM, CC BY, CC BY-SA) z wyszukiwarki Openverse.
ov.py szukaj: arkusze kandydatow; ov.py zapisz: pobiera wybor.json {slug: id}"""
import io,json,re,sys,time,unicodedata,urllib.error,urllib.parse,urllib.request
from concurrent.futures import ThreadPoolExecutor
from PIL import Image,ImageDraw,ImageOps
UA={'User-Agent':'Ogarniam/3.6 (https://github.com/globus420/ogarniam)'}
norm=lambda s:unicodedata.normalize('NFD',s.lower().replace('ł','l')).encode('ascii','ignore').decode()
slug=lambda s:re.sub(r'^-|-$','',re.sub(r'[^a-z0-9]+','-',norm(s)))
def get(u,t=5):
    for i in range(t):
        try:return urllib.request.urlopen(urllib.request.Request(u,headers=UA),timeout=40).read()
        except urllib.error.HTTPError as e:
            if e.code==429:
                w=int(e.headers.get('Retry-After') or 20);print('429',w,flush=True)
                if w>120:raise
                time.sleep(w+1)
            elif e.code in(500,502,503,504):time.sleep(3*(i+1))
            else:raise
        except OSError:time.sleep(2*(i+1))
    raise RuntimeError(u[:90])
def thumb(x):
    for u in(f"https://api.openverse.org/v1/images/{x['id']}/thumb/",x['url']):
        try:return ImageOps.fit(Image.open(io.BytesIO(get(u,2))).convert('RGB'),(200,150))
        except Exception:pass
if sys.argv[1]=='szukaj':
    al=json.load(open('ov.json',encoding='utf-8'));meta={};bad=0;last=0
    for n,q in al.items():
        time.sleep(max(0,3.3-(time.time()-last)));last=time.time()
        try:r=json.loads(get('https://api.openverse.org/v1/images/?'+urllib.parse.urlencode({'q':q,'license':'cc0,pdm,by,by-sa','page_size':16,'mature':'false','extension':'jpg'}))).get('results',[])
        except Exception as e:print('blad',n,str(e)[:80],flush=True);bad+=1;r=[]
        meta[slug(n)]={'n':n,'q':q,'c':[{k:x.get(k) for k in('id','url','title','creator','license','license_version','foreign_landing_url','width','height')} for x in r if (x.get('width') or 999)>=600 and .8<(x.get('width') or 1)/(x.get('height') or 1)<2][:7]}
        if bad>12:break
    json.dump(meta,open('meta.json','w',encoding='utf-8'),ensure_ascii=False,indent=0);print('bledy',bad,'z kandydatami',sum(bool(m['c']) for m in meta.values()),flush=True)
    L=list(meta.items())
    with ThreadPoolExecutor(4) as ex:T=dict(zip([c['id'] for _,m in L for c in m['c']],ex.map(thumb,[c for _,m in L for c in m['c']])))
    for p in range(0,len(L),12):
        im=Image.new('RGB',(1414,12*170),'#fff');d=ImageDraw.Draw(im)
        for i,(k,m) in enumerate(L[p:p+12]):
            d.text((4,i*170+2),f"{k}   [{m['q']}]",fill='#000')
            for j,c in enumerate(m['c']):
                t=T.get(c['id'])
                if t:im.paste(t,(2+j*202,i*170+16));d.rectangle((2+j*202,i*170+16,16+j*202,i*170+28),fill='#000');d.text((6+j*202,i*170+17),str(j+1),fill='#fff')
        im.save(f'ark{p//12+1:02d}.jpg',quality=78)
else:
    meta=json.load(open('meta.json',encoding='utf-8'));w=json.load(open('wybor.json'));out={};import os;os.makedirs('p',exist_ok=True)
    for k,i in w.items():
        c=meta[k]['c'][i-1]
        for u in(c['url'],f"https://api.openverse.org/v1/images/{c['id']}/thumb/?full_size=true"):
            try:
                im=ImageOps.exif_transpose(Image.open(io.BytesIO(get(u,3)))).convert('RGB');im=ImageOps.fit(im,(480,360),Image.LANCZOS);im.save(f'p/{k}.jpg',quality=72,optimize=True,progressive=True)
                lic={'cc0':'CC0','pdm':'Domena publiczna','by':'CC BY','by-sa':'CC BY-SA'}[c['license']]+(' '+c['license_version'] if c['license'] in('by','by-sa') else '')
                out[k]=[(c['creator'] or 'autor nieznany')[:60],lic,re.sub(r'\s+',' ',c['title'] or '')[:90],c['foreign_landing_url']];break
            except Exception as e:print(k,str(e)[:90],flush=True)
    json.dump(out,open('foto.json','w',encoding='utf-8'),ensure_ascii=False,indent=0);print(len(out),'z',len(w))
