#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
#  Build AGAWA EAT iOS — À EXÉCUTER SUR UN MAC (macOS + Xcode requis).
#  Usage :  cd iphone && ./build.sh
# ─────────────────────────────────────────────────────────────────────────────
set -euo pipefail
cd "$(dirname "$0")"

echo "▶︎ 1/4  Vérification des outils…"
command -v xcodebuild >/dev/null || { echo "❌ Xcode introuvable (ce script doit tourner sur un Mac)."; exit 1; }
command -v xcodegen   >/dev/null || { echo "ℹ︎ Installation de XcodeGen…"; brew install xcodegen; }

echo "▶︎ 2/4  Génération du projet Xcode (xcodegen)…"
xcodegen generate

if [ ! -f AgawaEat/Resources/GoogleService-Info.plist ]; then
  echo "⚠︎  GoogleService-Info.plist absent → copie du modèle (l'app compilera mais"
  echo "    crashera au lancement tant que le vrai fichier Firebase iOS n'est pas ajouté)."
  cp AgawaEat/Resources/GoogleService-Info.SAMPLE.plist AgawaEat/Resources/GoogleService-Info.plist
fi

echo "▶︎ 3/4  Résolution des dépendances Swift Package Manager…"
xcodebuild -resolvePackageDependencies -project AgawaEat.xcodeproj -scheme AgawaEat

echo "▶︎ 4/4  Build pour le simulateur iOS…"
set -o pipefail
xcodebuild build \
  -project AgawaEat.xcodeproj \
  -scheme AgawaEat \
  -configuration Debug \
  -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO

echo "✅ Build terminé. Ouvrez AgawaEat.xcodeproj dans Xcode puis ⌘R pour lancer."
