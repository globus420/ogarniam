#!/bin/bash
# Buduje niepodpisany plik Ogarniam.ipa. Podpis dodaje dopiero SideStore na telefonie.
set -euo pipefail
cd "$(dirname "$0")"
say() { echo "$1"; [ -n "${GITHUB_STEP_SUMMARY:-}" ] && echo "$1" >> "$GITHUB_STEP_SUMMARY" || true; }
xcodebuild -version
if ! command -v xcodegen >/dev/null; then
  if curl -fsSL --retry 3 https://github.com/yonaskolb/XcodeGen/releases/latest/download/xcodegen.zip -o /tmp/xcodegen.zip && unzip -oq /tmp/xcodegen.zip -d /tmp/xg; then
    export PATH="$(dirname "$(find /tmp/xg -name xcodegen -type f | head -1)"):$PATH"
  else
    brew install xcodegen
  fi
fi
VERSION="3.6.${GITHUB_RUN_NUMBER:-0}"
python3 tools/fonts.py || echo "Czesc czcionek zostanie wczytana z internetu."
xcodegen generate
if ! xcodebuild -project Ogarniam.xcodeproj -target Ogarniam -configuration Release -sdk iphoneos \
    SYMROOT="$PWD/out" OBJROOT="$PWD/out/obj" CURRENT_PROJECT_VERSION="${GITHUB_RUN_NUMBER:-1}" MARKETING_VERSION="$VERSION" \
    CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" build > build.log 2>&1; then
  say "### Budowanie nie wyszlo. Skopiuj ponizszy tekst do Claude:"
  say '```'
  say "$(grep -E 'error:|fatal' build.log | sort -u | head -40)"
  say "$(tail -15 build.log)"
  say '```'
  tail -60 build.log
  exit 1
fi
APP="out/Release-iphoneos/Ogarniam.app"
if grep -q "Produkt testowy" web/js/products.js; then echo "to probka, nie prawdziwa lista produktow"; exit 1; fi
for f in Info.plist Ogarniam web/index.html web/js/app.js web/js/quit.js web/js/winter.js web/js/season.js web/js/plan.js web/js/life.js web/js/gym.js web/js/food.js web/js/products.js web/js/pics.js web/js/body.js web/js/recipes.js web/js/photos.js web/js/ai.js web/js/link.js web/js/mini.js web/js/serwer.js web/js/eat.js web/js/extra.js web/js/magic.js web/css/winter.css web/css/life.css web/css/mini.css web/css/v36.css web/img/i-noc.png web/img/i-jednorozec.png og-znak.wav og-kropla.wav og-puls.wav Metadata.appintents Assets.car PlugIns/OgarniamWidgets.appex/Info.plist; do
  [ -e "$APP/$f" ] || { say "### Brakuje pliku $f w gotowej aplikacji."; exit 1; }
done
# SideStore czyta z podpisu, ze aplikacja i widzet maja wspolny schowek. Sam podpis zaklada od nowa.
codesign -f -s - --entitlements tools/grupa.entitlements "$APP/PlugIns/OgarniamWidgets.appex"
codesign -f -s - --entitlements tools/grupa.entitlements "$APP"
for f in "$APP" "$APP/PlugIns/OgarniamWidgets.appex"; do
  codesign -d --entitlements - --xml "$f" 2>/dev/null | grep -q "group.pl.ogarniam.app" || { say "### Brakuje wspolnego schowka w $f"; exit 1; }
done
rm -rf Payload Ogarniam.ipa
mkdir Payload
cp -R "$APP" Payload/
zip -qry Ogarniam.ipa Payload
ls -lh Ogarniam.ipa
if [ -n "${GH_TOKEN:-}" ] && [ -n "${GITHUB_RUN_NUMBER:-}" ]; then
  python3 tools/source.py "$VERSION" Ogarniam.ipa > apps.json
  gh release create "v$VERSION" Ogarniam.ipa apps.json --repo "$GITHUB_REPOSITORY" --target "$GITHUB_SHA" \
    --title "Ogarniam $VERSION" --notes "Pobierz Ogarniam.ipa i otworz w SideStore." --latest
  say "### Gotowe"
  say "Pobierz: https://github.com/$GITHUB_REPOSITORY/releases/latest/download/Ogarniam.ipa"
fi
