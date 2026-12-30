#!/usr/bin/env python3
"""Zrodlo dla SideStore: dzieki niemu nowa wersja .ipa pojawia sie tam jako aktualizacja."""
import datetime, hashlib, json, os, sys
version, ipa = sys.argv[1], sys.argv[2]
repo = os.environ.get('GITHUB_REPOSITORY', 'globus420/ogarniam')
data = open(ipa, 'rb').read()
raw = f'https://raw.githubusercontent.com/{repo}/main'
icon = raw + '/logo.png'
text = 'Lista dnia, woda, przypomnienia, urodziny, opłaty, treningi i nałogi połączone z grą 3D. Dane zostają w telefonie.'
kal = 'Aby pokazać Twoje wydarzenia i urodziny na ekranie Dziś i przypomnieć o nich. Dane zostają w telefonie.'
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
            'localizedDescription': '23 tysiące produktów z polskich sklepów, 141 przepisów i przepis z linku, rozmowa z Claude, skaner kodów, waga i wzrost, zapis treningów i logowanie przez Hevy bez PRO.',
            'downloadURL': f'https://github.com/{repo}/releases/download/v{version}/Ogarniam.ipa',
            'size': len(data), 'sha256': hashlib.sha256(data).hexdigest(), 'minOSVersion': '16.2'}],
        'appPermissions': {'entitlements': [], 'privacy': {
            'NSCalendarsFullAccessUsageDescription': kal, 'NSCalendarsUsageDescription': kal,
            'NSCameraUsageDescription': 'Aby zeskanować kod kreskowy produktu i odczytać jego kalorie. Zdjęcia nie są zapisywane.'}}
    }], 'news': []}, sys.stdout, ensure_ascii=False, indent=1)
