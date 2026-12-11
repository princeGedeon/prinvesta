#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 1 ]]; then
  echo "Usage : $0 <version> [dossier-de-sortie]" >&2
  exit 1
fi

version="$1"
output="${2:-dist}"
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"

app="build/macos/Build/Products/Release/Prinvesta.app"
if [[ ! -d "$app" ]]; then
  echo "Application macOS introuvable : $app" >&2
  echo "Lancez d'abord : flutter build macos --release" >&2
  exit 1
fi

arch="$(uname -m)"
case "$arch" in
  x86_64 | amd64) arch="x64" ;;
  arm64 | aarch64) arch="arm64" ;;
esac

mkdir -p "$output"
rm -f "$output/Prinvesta-$version-macos-$arch.zip" \
  "$output/Prinvesta-$version-macos-$arch.dmg" \
  "$output/SHA256SUMS-macos.txt"

# Signature ad hoc pour une distribution hors App Store. Pour une diffusion
# publique, remplacez-la par une signature Developer ID + notarisation Apple.
codesign --deep --force --sign - "$app" 2>/dev/null || true

zip="$output/Prinvesta-$version-macos-$arch.zip"
ditto -c -k --sequesterRsrc --keepParent "$app" "$zip"

dmg="$output/Prinvesta-$version-macos-$arch.dmg"
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
ditto "$app" "$stage/Prinvesta.app"
ln -s /Applications "$stage/Applications"
cat >"$stage/LISEZMOI-macOS.txt" <<EOF
Prinvesta $version - macOS ($arch)
==================================

Installation :
1. Ouvrez le fichier .dmg.
2. Glissez Prinvesta dans le dossier Applications.
3. Au premier lancement, cliquez sur Prinvesta avec le bouton droit puis
   « Ouvrir » si macOS affiche un avertissement Gatekeeper.

Cette version est signée ad hoc, pas notariée par Apple. Pour une diffusion
publique, signez avec un certificat Developer ID et notarisez l'application.
Les données restent locales et chiffrées dans le dossier de support de
l'application.
EOF
hdiutil create -volname "Prinvesta $version" -srcfolder "$stage" \
  -ov -format UDZO "$dmg"

(
  cd "$output"
  shasum -a 256 "$(basename "$zip")" "$(basename "$dmg")" >SHA256SUMS-macos.txt
)

echo "Paquets macOS générés :"
ls -lh "$zip" "$dmg"
