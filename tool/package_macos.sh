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
binary="$app/Contents/MacOS/Prinvesta"
if [[ ! -d "$app" || ! -f "$binary" ]]; then
  echo "Application macOS introuvable : $app" >&2
  echo "Lancez d'abord : flutter build macos --release" >&2
  exit 1
fi

# Déduit l'architecture réelle du binaire, pas celle de la machine du runner.
archs="$(lipo -archs "$binary" 2>/dev/null || true)"
arch="universal"
description="Apple Silicon + Intel (universel)"
if [[ "$archs" != *"arm64"* || "$archs" != *"x86_64"* ]]; then
  case "$archs" in
    *arm64*) arch="arm64"; description="Apple Silicon" ;;
    *x86_64*) arch="x64"; description="Intel" ;;
    *)
      arch="$(uname -m)"
      case "$arch" in
        x86_64 | amd64) arch="x64" ;;
        arm64 | aarch64) arch="arm64" ;;
      esac
      description="architecture $arch"
      ;;
  esac
fi

mkdir -p "$output"
rm -f "$output/Prinvesta-$version-macos-$arch.zip" \
  "$output/Prinvesta-$version-macos-$arch.dmg" \
  "$output/SHA256SUMS-macos.txt"

signed_note="signature ad hoc (non notariée)"
entitlements="$root/macos/Runner/Release.entitlements"

if [[ -n "${MACOS_SIGN_IDENTITY:-}" ]]; then
  if [[ ! -f "$entitlements" ]]; then
    echo "Droits macOS introuvables : $entitlements" >&2
    exit 1
  fi
  resolved="$(mktemp)"
  sed "s/\$(AppIdentifierPrefix)/${MACOS_TEAM_ID:-}/g" "$entitlements" >"$resolved"
  echo "Signature Developer ID : $MACOS_SIGN_IDENTITY"
  codesign --force --deep --options runtime --timestamp \
    --sign "$MACOS_SIGN_IDENTITY" --entitlements "$resolved" "$app"
  rm -f "$resolved"
  signed_note="signée Developer ID"
else
  # Ne jamais refaire un « codesign --deep --force --sign - » sans droits :
  # cela efface le bac à sable et l'accès aux fichiers choisis par l'utilisateur.
  if ! codesign --verify --deep --strict "$app" >/dev/null 2>&1; then
    echo "Signature Xcode absente ou invalide : signature ad hoc avec les droits Release."
    resolved="$(mktemp)"
    sed "s/\$(AppIdentifierPrefix)/${MACOS_TEAM_ID:-}/g" "$entitlements" >"$resolved"
    codesign --force --deep --sign - --entitlements "$resolved" "$app"
    rm -f "$resolved"
  fi
fi
codesign --verify --deep --strict "$app"

notarize_args=()
notarized=false
notary_team="${MACOS_NOTARY_TEAM_ID:-${MACOS_TEAM_ID:-}}"
if [[ -n "${MACOS_NOTARY_APPLE_ID:-}" &&
      -n "$notary_team" &&
      -n "${MACOS_NOTARY_PASSWORD:-}" ]]; then
  notarize_args=(
    --apple-id "$MACOS_NOTARY_APPLE_ID"
    --team-id "$notary_team"
    --password "$MACOS_NOTARY_PASSWORD"
  )
  if [[ -n "${MACOS_SIGN_IDENTITY:-}" ]]; then
    echo "Notarisation Apple de l'application..."
    pre_stage="$(mktemp -d)"
    ditto -c -k --sequesterRsrc --keepParent "$app" "$pre_stage/Prinvesta.zip"
    xcrun notarytool submit "$pre_stage/Prinvesta.zip" "${notarize_args[@]}" --wait
    xcrun stapler staple "$app"
    rm -rf "$pre_stage"
    notarized=true
    signed_note="signée Developer ID et notariée par Apple"
  fi
fi

zip="$output/Prinvesta-$version-macos-$arch.zip"
ditto -c -k --sequesterRsrc --keepParent "$app" "$zip"

dmg="$output/Prinvesta-$version-macos-$arch.dmg"
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT
ditto "$app" "$stage/Prinvesta.app"
ln -s /Applications "$stage/Applications"

cat >"$stage/Installer Prinvesta.command" <<'EOF'
#!/bin/bash
set -euo pipefail
dir="$(cd "$(dirname "$0")" && pwd)"
source_app="$dir/Prinvesta.app"
dest_dir="/Applications"
if [[ ! -w "$dest_dir" ]]; then
  dest_dir="$HOME/Applications"
  mkdir -p "$dest_dir"
fi
dest_app="$dest_dir/Prinvesta.app"
osascript -e 'quit app "Prinvesta"' >/dev/null 2>&1 || true
rm -rf "$dest_app"
ditto "$source_app" "$dest_app"
# L'utilitaire retire uniquement la quarantaine du dossier téléchargé.
xattr -dr com.apple.quarantine "$dest_app" >/dev/null 2>&1 || true
open "$dest_app"
EOF
chmod +x "$stage/Installer Prinvesta.command"

cat >"$stage/LISEZMOI-macOS.txt" <<EOF
Prinvesta $version - macOS $description
================================================

Installation la plus simple :
1. Ouvrez le fichier .dmg.
2. Double-cliquez sur « Installer Prinvesta.command ».
   (Si macOS demande confirmation : clic droit > Ouvrir.)
   Le script copie l'application dans Applications, retire la quarantaine
   et lance Prinvesta.

Installation manuelle :
1. Glissez Prinvesta dans le dossier Applications.
2. Au premier lancement, faites un clic droit sur Prinvesta puis « Ouvrir »
   si Gatekeeper affiche un avertissement.

État de cette build : $signed_note.
Architecture détectée : $archs ($description).
Les données restent locales et chiffrées dans le dossier de support de
l'application.
EOF

if [[ -n "${MACOS_SIGN_IDENTITY:-}" ]]; then
  if [[ "$notarized" == true ]]; then
    cat >>"$stage/LISEZMOI-macOS.txt" <<'EOF'
Cette build est signée avec un certificat Developer ID Apple et notariée :
elle se lance normalement par simple double-clic.
EOF
  else
    cat >>"$stage/LISEZMOI-macOS.txt" <<'EOF'
Cette build est signée Developer ID mais pas encore notariée : configurez
les secrets Apple Notary dans le runner pour supprimer l'avertissement.
EOF
  fi
else
  cat >>"$stage/LISEZMOI-macOS.txt" <<'EOF'
Build de test signée ad hoc : macOS peut demander une confirmation au premier
lancement. Pour une diffusion publique sans avertissement, ajoutez les secrets
Developer ID et Notary dans GitHub Actions (voir docs/INSTALLATION.md).
EOF
fi

hdiutil create -volname "Prinvesta $version" -srcfolder "$stage" \
  -ov -format UDZO "$dmg"

if [[ "$notarized" == true ]]; then
  echo "Notarisation Apple de l'image disque..."
  xcrun notarytool submit "$dmg" "${notarize_args[@]}" --wait
  xcrun stapler staple "$dmg"
fi

(
  cd "$output"
  shasum -a 256 "$(basename "$zip")" "$(basename "$dmg")" >SHA256SUMS-macos.txt
)

echo "Paquets macOS générés ($description, $signed_note) :"
ls -lh "$zip" "$dmg"
