#!/usr/bin/env python3
"""Pobiera czcionki motywow do web/fonts, zeby aplikacja wygladala tak samo bez internetu.
Uzywa curl, bo jest na kazdym komputerze budujacym. Gdy sie nie uda, aplikacja wczyta czcionki z sieci."""
import pathlib, re, subprocess, sys
root = pathlib.Path(__file__).resolve().parent.parent / 'web'
out = root / 'fonts'
out.mkdir(exist_ok=True)
UA = 'Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1'
def get(url):
    return subprocess.run(['curl', '-fsSL', '--retry', '3', '-A', UA, url], check=True, capture_output=True).stdout
src = (root / 'js' / 'ui.js').read_text(encoding='utf-8')
table = re.search(r'const FONTS=\{(.*?)\};', src, re.S).group(1)
seen = {}
bad = 0
for name, query in re.findall(r"(\w+):'([^']+)'", table):
    try:
        css = get('https://fonts.googleapis.com/css2?family=' + query + '&display=swap').decode()
        # zostaja tylko znaki lacinskie, razem z polskimi
        blocks = re.findall(r'/\*\s*([\w-]+)\s*\*/\s*(@font-face\s*\{.*?\})', css, re.S)
        keep = [b for label, b in blocks if label in ('latin', 'latin-ext')] or [css]
        text = '\n'.join(keep)
        for url in sorted(set(re.findall(r'url\((https://[^)]+)\)', text))):
            if url not in seen:
                seen[url] = '%03d.woff2' % len(seen)
                (out / seen[url]).write_bytes(get(url))
            text = text.replace(url, seen[url])
        (out / (name + '.css')).write_text(text, encoding='utf-8')
        print('czcionki', name, 'ok')
    except Exception as e:
        bad += 1
        print('czcionki', name, 'pominiete:', e)
sys.exit(1 if bad else 0)
