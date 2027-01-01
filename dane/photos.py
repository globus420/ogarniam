#!/usr/bin/env python3
"""Wolne zdjecia jedzenia z Wikimedia Commons (CC0, domena publiczna, CC BY, CC BY-SA).
photos.py szukaj FOLDER   pobiera kandydatow i robi arkusze do wyboru
photos.py zapisz FOLDER   bierze wybor z wybor.json, zapisuje img/p/*.jpg i js/photos.js"""
import html, io, json, pathlib, re, sys, time, unicodedata, urllib.error, urllib.parse, urllib.request
from concurrent.futures import ThreadPoolExecutor
from PIL import Image, ImageDraw, ImageOps
UA = {'User-Agent': 'Ogarniam/3.6 (https://github.com/globus420/ogarniam) python-urllib'}
here = pathlib.Path(__file__).resolve().parent
FREE = re.compile(r'^(CC0|Public domain|PD|CC BY(-SA)? \d)', re.I)
norm = lambda s: unicodedata.normalize('NFD', s.lower().replace('ł', 'l')).encode('ascii', 'ignore').decode()
slug = lambda s: re.sub(r'^-|-$', '', re.sub(r'[^a-z0-9]+', '-', norm(s)))
plain = lambda s, n: re.sub(r'\s+', ' ', html.unescape(re.sub(r'<[^>]+>', '', s or ''))).strip()[:n]

LAST = [0.0]
def get(url, tries=9):
    for i in range(tries):
        if 'api.php' in url:
            time.sleep(max(0, 1.1 - (time.time() - LAST[0]))); LAST[0] = time.time()
        try:
            return urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=40).read()
        except urllib.error.HTTPError as e:
            if e.code not in (429, 500, 502, 503): raise
            time.sleep(min(60, int(e.headers.get('Retry-After') or 0) or 4 * (i + 1)))
        except OSError:
            time.sleep(2 * (i + 1))
    raise RuntimeError('nie udalo sie pobrac ' + url[:120])

def api(**p):
    p.update(action='query', format='json', prop='imageinfo', iiprop='url|size|mime|extmetadata', iiextmetadatafilter='LicenseShortName|Artist|ObjectName')
    for i in range(8):
        d = json.loads(get('https://commons.wikimedia.org/w/api.php?' + urllib.parse.urlencode(p)))
        if 'error' not in d: break
        if i == 0 or i == 7: print('api', d['error'].get('code'), str(d['error'].get('info'))[:120], flush=True)
        time.sleep(8 * (i + 1))
    return sorted((d.get('query') or {}).get('pages', {}).values(), key=lambda x: x.get('index', 0))

def info(x):
    i = (x.get('imageinfo') or [{}])[0]; m = i.get('extmetadata') or {}
    lic = plain((m.get('LicenseShortName') or {}).get('value'), 30)
    return {'t': x['title'], 'u': i.get('thumburl'), 'w': i.get('width', 0), 'h': i.get('height', 1), 'mime': i.get('mime'), 'lic': lic,
            'a': plain((m.get('Artist') or {}).get('value'), 60) or 'autor nieznany', 'd': i.get('descriptionurl')}

def items():
    out = {}
    for f in ('przepisy-zdjecia.json', 'podstawowe-zdjecia.json'):
        for n, q in json.loads((here / f).read_text(encoding='utf-8')).items():
            out.setdefault(slug(n), {'n': n, 'q': q, 'big': f.startswith('przep')})
    return out

def search(q):
    good = []
    for extra in (' unsplash', ' incategory:"Quality images of food"', '', ' food'):
        for x in api(generator='search', gsrsearch=q + extra + ' filetype:bitmap', gsrnamespace=6, gsrlimit=20, iiurlwidth=330):
            c = info(x)
            if c['mime'] in ('image/jpeg', 'image/png') and FREE.match(c['lic']) and c['w'] >= 700 and .7 < c['w'] / c['h'] < 2 and c['u'] and all(c['t'] != g['t'] for g in good):
                good.append(c)
        if len(good) >= 8: break
    return good[:8]

def szukaj(out):
    out.mkdir(parents=True, exist_ok=True); I = items(); meta = {}
    old = json.loads((out / 'kandydaci.json').read_text(encoding='utf-8')) if (out / 'kandydaci.json').exists() else {}
    for n, (k, v) in enumerate(I.items()):
        if len(old.get(k) or []) >= 4: meta[k] = old[k]; continue
        try: meta[k] = search(v['q'])
        except Exception as e: meta[k] = []; print('blad', k, e, flush=True)
        time.sleep(.15)
        if n % 50 == 0: print(n, k, len(meta[k]), flush=True)
    (out / 'kandydaci.json').write_text(json.dumps(meta, ensure_ascii=False, indent=0), encoding='utf-8')
    def thumb(u):
        try: return ImageOps.fit(Image.open(io.BytesIO(get(u))).convert('RGB'), (180, 120))
        except Exception as e: print('miniatura', e, flush=True); return Image.new('RGB', (180, 120), '#a00')
    keys = list(I)
    for s in range(0, len(keys), 11):
        sheet = Image.new('RGB', (1470, 1540), '#fff'); d = ImageDraw.Draw(sheet)
        with ThreadPoolExecutor(4) as ex:
            for j, k in enumerate(keys[s:s + 11]):
                x, y = 6, j * 140 + 2
                d.text((x, y), f'{s + j}. {k}  [{I[k]["q"].encode("ascii", "ignore").decode()}]', fill='#000')
                for q, im in enumerate(ex.map(lambda c: thumb(c['u']), meta[k])): sheet.paste(im, (x + q * 182, y + 14))
        sheet.save(out / f'arkusz-{s // 11:02d}.jpg', quality=78)
        print('arkusz', s // 11, flush=True)
    print('bez kandydatow', [k for k in keys if not meta[k]])

def zapisz(out):
    I = items(); meta = json.loads((out / 'kandydaci.json').read_text(encoding='utf-8')); pick = json.loads((here / 'wybor.json').read_text())
    img = out / 'img' / 'p'; img.mkdir(parents=True, exist_ok=True); foto = {}; size = 0
    for k, n in pick.items():
        c = {'t': n} if isinstance(n, str) else meta[k][n]; big = I[k]['big']
        try:
            p = api(titles=c['t'], iiurlwidth=960 if big else 330)[0]; c = info(p)
            assert FREE.match(c['lic']), c['lic']
            im = ImageOps.fit(ImageOps.exif_transpose(Image.open(io.BytesIO(get(c['u'])))).convert('RGB'), (570, 380) if big else (144, 144), Image.LANCZOS)
        except Exception as e: print('blad', k, e, flush=True); continue
        im.save(img / f'{k}.jpg', quality=66 if big else 70, optimize=True, progressive=big); size += (img / f'{k}.jpg').stat().st_size
        foto[k] = [c['a'], c['lic'], re.sub(r'\.\w+$', '', c['t'].split(':', 1)[-1])[:80], c['d']]; time.sleep(.1)
    (out / 'photos.js').write_text('/* Zdjecia z Wikimedia Commons, przyciete i zmniejszone. nazwa pliku: [autor, licencja, tytul, adres] */\nwindow.FOTO=' + json.dumps(foto, ensure_ascii=False, separators=(',', ':')).replace('<', '\\u003c') + ';\n', encoding='utf-8')
    print('zdjec', len(foto), 'razem kB', size // 1024)

{'szukaj': szukaj, 'zapisz': zapisz}[sys.argv[1]](pathlib.Path(sys.argv[2]))
