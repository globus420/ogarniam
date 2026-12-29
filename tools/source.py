#!/usr/bin/env python3
"""Zrodlo dla SideStore: dzieki niemu nowa wersja .ipa pojawia sie tam jako aktualizacja."""
import datetime, hashlib, json, os, sys
version, ipa = sys.argv[1], sys.argv[2]
repo = os.environ.get('GITHUB_REPOSITORY', 'globus420/ogarniam')
data = open(ipa, 'rb').read()
raw = f'https://raw.githubusercontent.com/{repo}/main'
icon = raw + '/App/Assets.xcassets/AppIcon.appiconset/icon.png'
text = 'Lista dnia, woda, nałogi, opłaty, zakupy i glow up połączone z grą 3D. Dane zostają w telefonie.'
json.dump({
    'name': 'Ogarniam', 'identifier': 'pl.ogarniam.source',
    'sourceURL': f'https://github.com/{repo}/releases/latest/download/apps.json',
    'website': f'https://github.com/{repo}', 'iconURL': icon, 'tintColor': '#6A45F0',
    'apps': [{
        'name': 'Ogarniam', 'bundleIdentifier': 'pl.ogarniam.app', 'developerName': repo.split('/')[0],
        'subtitle': 'Ogarnij dzień i wyspę', 'localizedDescription': text, 'iconURL': icon, 'tintColor': '#6A45F0',
        'versions': [{
            'version': version, 'buildVersion': os.environ.get('GITHUB_RUN_NUMBER', '1'),
            'date': datetime.datetime.now(datetime.timezone.utc).strftime('%Y-%m-%dT%H:%M:%SZ'),
            'localizedDescription': 'Nowa część natywna aplikacji.',
            'downloadURL': f'https://github.com/{repo}/releases/download/v{version}/Ogarniam.ipa',
            'size': len(data), 'sha256': hashlib.sha256(data).hexdigest(), 'minOSVersion': '16.2'}],
        'appPermissions': {'entitlements': [], 'privacy': {}}
    }], 'news': []}, sys.stdout, ensure_ascii=False, indent=1)
