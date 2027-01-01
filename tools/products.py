#!/usr/bin/env python3
"""Wyciag produktow z polskich sklepow z eksportu Open Food Facts (licencja ODbL 1.0).
Pobiera oficjalny eksport CSV, wybiera produkty sprzedawane w Polsce i zapisuje web/js/products.js."""
import csv, gzip, html, io, re, sys, unicodedata, urllib.request, collections
URL = 'https://static.openfoodfacts.org/data/en.openfoodfacts.org.products.csv.gz'
MAX = 42000
OWN = {
 'B': ['mleczna dolina', 'go active', 'go vege', 'vitanella', 'kraina wedlin', 'marinero', 'plony natury', 'nasza spizarnia', 'kraina mies', 'magnetic', 'polaris', 'gustobello', 'donatello', 'madero', 'miami', 'top chips'],
 'L': ['pilos', 'milbona', 'combino', 'pikok', 'italiamo', 'crownfield', 'kania', 'freeway', 'solevita', 'vemondo', 'golden sun', 'belbake', 'nixe', 'fin carre', 'snack day', 'alesto', 'vitasia', 'eridanous', 'saguaro', 'trattoria alfredo', 'harvest basket', 'sondey', 'tastino', 'maribel', 'baresa', 'chef select', 'mcennedy', 'el tequito', 'way to go', 'j. d. gross', 'j.d. gross', 'gelatelli', 'simply v', 'grafschafter', 'lord nelson', 'dulano', 'fruvita', 'ryski'],
}
SHOP = [('B', 'biedronka'), ('L', 'lidl'), ('K', 'kaufland'), ('A', 'auchan'), ('C', 'carrefour'), ('Z', 'zabka'), ('D', 'dino'), ('N', 'netto'), ('S', 'aldi'), ('R', 'rossmann')]
norm = lambda s: unicodedata.normalize('NFD', s.lower().replace('ł', 'l')).encode('ascii', 'ignore').decode()
csv.field_size_limit(10**9)

def num(v):
    try:
        x = float(v)
        return x if 0 <= x < 1e5 else None
    except (TypeError, ValueError):
        return None

def clean(s, n):
    s = html.unescape(html.unescape(s or ''))
    s = re.sub(r'[|`\\$\x00-\x1f<>]', ' ', s)
    s = re.sub(r'\s+', ' ', s).strip(' ,.-–"\'„”')
    letters = [c for c in s if c.isalpha()]
    if letters and sum(c.isupper() for c in letters) > .7 * len(letters) and len(letters) > 4:
        s = s.lower()
    s = s[:1].upper() + s[1:]
    if len(s) > n:
        s = s[:n].rsplit(' ', 1)[0].rstrip(' ,.-(')
    return s

def photo(code, m):
    # kod zdjecia: jezyk + wersja; dopisek r, gdy folder na serwerze to kod bez zer z przodu
    full = m.string[:m.start()].split('/products/')[-1]
    c = code.zfill(13)
    if full == '/'.join([c[:3], c[3:6], c[6:9], c[9:]]):
        return m.group(1) + m.group(2)
    if full == code or full == '/'.join([code[:3], code[3:6], code[6:9], code[9:]]):
        return m.group(1) + m.group(2) + 'r'
    odd[full.count('/')] += 1
    if len(odd_s) < 5: odd_s.append((code, m.string))
    return ''

odd = collections.Counter(); odd_s = []

WET = re.compile(r'en:(beverages|non-alcoholic-beverages|milks|juices|fruit-juices|nectars|waters|sodas|carbonated-drinks|beers|wines|energy-drinks|iced-teas|plant-based-milk|milk-substitutes|dairy-drinks|fermented-milk-drinks|kefirs|buttermilks|syrups|vegetable-oils|olive-oils|vinegars|smoothies|sports-drinks)')
DRY = re.compile(r'en:(ice-creams|frozen-desserts|instant-beverages|coffees|ground-coffees|coffee-beans|teas|tea-bags|cocoa|dehydrated|powder|chocolate-powders|beverage-preparations|yogurts|cheeses|spreads)')

def size(text, grams, tags):
    # Wielkosc opakowania. Plyny liczymy w mililitrach, reszte w gramach.
    t = text.lower().replace(',', '.')
    m = re.search(r'(?:(\d{1,2})\s*[x×]\s*)?(\d+(?:\.\d+)?)\s*(ml|cl|dl|litr\w*|liter\w*|l|kg|g|gr)\b', t)
    wet = bool(WET.search(tags)) and not DRY.search(tags)
    n = ''
    if m:
        u = m.group(3); v = float(m.group(2)) * {'ml': 1, 'cl': 10, 'dl': 100, 'kg': 1000, 'g': 1, 'gr': 1}.get(u, 1000)
        if u not in ('kg', 'g', 'gr') and not DRY.search(tags): wet = True
        if u in ('kg', 'g', 'gr') and not WET.search(tags): wet = False
        if 5 <= v <= 3000: n = '%g' % round(v)
    elif num(grams) and 5 <= num(grams) <= 3000:
        n = '%g' % round(num(grams))
    return n + ('m' if wet else '')

def main():
    ask = urllib.request.Request(URL, headers={'User-Agent': 'Ogarniam/3.6 (build; https://github.com/globus420/ogarniam)'})
    raw = urllib.request.urlopen(ask, timeout=120)
    text = io.TextIOWrapper(gzip.GzipFile(fileobj=raw), encoding='utf-8', errors='replace', newline='')
    rows = csv.reader((l.replace('\x00', '') for l in text), delimiter='\t', quoting=csv.QUOTE_NONE)
    head = next(rows)
    I = {n: i for i, n in enumerate(head)}
    need = ['code', 'product_name', 'brands', 'stores', 'countries_en', 'energy-kcal_100g', 'energy_100g', 'proteins_100g', 'carbohydrates_100g', 'fat_100g', 'serving_quantity', 'unique_scans_n', 'image_front_small_url', 'image_small_url', 'image_url']
    print('kolumny', {n: I.get(n) for n in need + ['fiber_100g', 'alcohol_100g', 'last_modified_t', 'stores_tags', 'product_quantity']}, flush=True)
    why = collections.Counter(); out = {}; total = 0
    get = lambda r, n: r[I[n]] if n in I and I[n] < len(r) else ''
    for r in rows:
        total += 1
        code = get(r, 'code').strip()
        # Sprzedawane w Polsce albo z polskim kodem producenta
        if 'Poland' not in get(r, 'countries_en') and not (code.startswith('590') and len(code) == 13):
            continue
        why['polska'] += 1
        name, brand = clean(get(r, 'product_name'), 60), clean(get(r, 'brands').split(',')[0], 28)
        if len(name) < 3 or not re.search(r'[A-Za-zĄĆĘŁŃÓŚŹŻąćęłńóśźż]{3}', name) or re.search(r'[^\x00-\u024f\u2010-\u2026€™®×½¼°]', name):
            why['nazwa'] += 1; continue
        if not re.fullmatch(r'\d{8}|\d{12,13}', code):
            why['kod'] += 1; continue
        k = num(get(r, 'energy-kcal_100g'))
        if k is None and num(get(r, 'energy_100g')) is not None:
            k = num(get(r, 'energy_100g')) / 4.184
        b, c, f = (num(get(r, n)) for n in ('proteins_100g', 'carbohydrates_100g', 'fat_100g'))
        if k is None or None in (b, c, f) or not 0 < k <= 900 or b + c + f > 101:
            why['wartosci'] += 1; continue
        calc = 4 * b + 4 * c + 9 * f + 2 * (num(get(r, 'fiber_100g')) or 0) + 7 * .79 * min(num(get(r, 'alcohol_100g')) or 0, 60)
        if abs(calc - k) > max(30, .22 * k):
            why['nie zgadza sie z makro'] += 1; continue
        shops = norm(get(r, 'stores')); nb = norm(get(r, 'brands')); s = ''.join(x for x, w in SHOP if w in shops)
        for x, l in OWN.items():
            if x not in s and any(re.search(r'\b' + re.escape(w) + r'\b', nb) for w in l):
                s = x + s
        scans = int(num(get(r, 'unique_scans_n')) or 0)
        q = num(get(r, 'serving_quantity'))
        q = round(q) if q and 3 <= q <= 800 else ''
        if brand and norm(brand) in norm(name):
            brand = '' if norm(name) != norm(brand) else brand
        pl = code.startswith('590') or bool(re.search(r'[ąćęłńóśźż]', name.lower()))
        img = re.search(r'/front_([a-z]{2})\.(\d{1,4})\.\d+\.jpg', get(r, 'image_small_url') or get(r, 'image_url') or get(r, 'image_front_small_url'))
        img = photo(code, img) if img else ''
        rank = (1 if get(r, 'brands').strip() else 0) + (1 if img else 0) + (3 if 'B' in s or 'L' in s else 0) + (2 if pl else 0) + (1 if s else 0) + min(6, scans ** .5)
        key = norm(name) + '|' + norm(brand)
        pack = size(get(r, 'quantity'), get(r, 'product_quantity'), get(r, 'categories_tags'))
        why['plyny'] += pack.endswith('m'); why['opakowanie'] += pack not in ('', 'm')
        item = (rank, name, brand, round(k), round(b, 1), round(c, 1), round(f, 1), q, s[:3], code, img, pack)
        if key not in out or out[key][0] < rank:
            out[key] = item
        else:
            why['powtorka'] += 1
    best = sorted(out.values(), key=lambda x: -x[0])[:MAX]
    g = lambda v: ('%g' % v) if v != '' else ''
    lines = ['|'.join([x[1], x[2], g(x[3]), g(x[4]), g(x[5]), g(x[6]), g(x[7]), x[8], x[9], x[10], x[11]]) for x in best]
    with open(sys.argv[1], 'w', encoding='utf-8') as w:
        w.write('/* Produkty z polskich sklepow. Dane: Open Food Facts (https://world.openfoodfacts.org), baza na licencji ODbL 1.0,\n   zawartosc na licencji DbCL 1.0. Ten wyciag udostepniamy na tej samej licencji ODbL 1.0. Skrypt: tools/products.py\n   nazwa|marka|kcal|bialko|wegle|tluszcz w 100 g albo 100 ml|porcja|sklepy|kod|zdjecie|opakowanie, m = mililitry */\nwindow.PRODUKTY=`' + '\n'.join(lines) + '`;\n')
    print('wierszy', total, dict(why)); print('po filtrach', len(out), 'zapisane', len(best))
    print('przyklady', *lines[:25], *lines[3000:3015], *lines[-15:], sep='\n')
    print('rozmiar', sum(len(l.encode()) + 1 for l in lines))
    print('zdjecia inne', dict(odd), odd_s, 'r:', sum(x[10].endswith('r') for x in best))
    print('sklepy', collections.Counter(ch for x in best for ch in x[8]), 'ean 590', sum(x[9].startswith('590') for x in best), 'zdjecia', sum(bool(x[10]) for x in best), 'marki', sum(bool(x[2]) for x in best))

main()
