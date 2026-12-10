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

bundle="build/linux/x64/release/bundle"
if [[ ! -d "$bundle" ]]; then
  echo "Bundle Linux introuvable : $bundle" >&2
  echo "Lancez d'abord : flutter build linux --release" >&2
  exit 1
fi

arch="$(uname -m)"
case "$arch" in
  x86_64 | amd64) arch="x64" ;;
  aarch64 | arm64) arch="arm64" ;;
esac

mkdir -p "$output"
rm -f "$output/Prinvesta-$version-linux-$arch.tar.gz" \
  "$output/SHA256SUMS-linux.txt"

stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT

cp -a "$bundle" "$stage/Prinvesta"
cat >"$stage/Prinvesta/LISEZMOI-Linux.txt" <<EOF
Prinvesta $version - Linux ($arch)
==================================

Contenu :
- Prinvesta : exécutable principal.
- lib/ et data/ : bibliothèques et ressources nécessaires.
- LISEZMOI-Linux.txt : ce fichier.

Installation :
1. Décompressez l'archive où vous voulez.
2. Rendez l'exécutable lançable si besoin : chmod +x Prinvesta/Prinvesta
3. Lancez : ./Prinvesta/Prinvesta

Prérequis : GTK 3, libsecret et les bibliothèques graphiques habituelles
(paquets de type libgtk-3-0, libsecret-1-0 selon votre distribution).

Cette archive Linux n'est pas signée. Pour une diffusion publique,
accompagnez-la d'une signature ou d'un paquet signé par votre distribution.
EOF

archive="$output/Prinvesta-$version-linux-$arch.tar.gz"
tar -C "$stage" -czf "$archive" Prinvesta

(
  cd "$output"
  sha256sum "$(basename "$archive")" >SHA256SUMS-linux.txt
)

echo "Paquet Linux généré : $archive"
ls -lh "$output"
