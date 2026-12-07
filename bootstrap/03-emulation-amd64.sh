#!/usr/bin/env bash
# =============================================================================
# 03-emulation-amd64.sh — Lancer des images amd64 sur la VM ARM64 (émulation QEMU)
# Projet Kactus IaC — phase 0.3 (amorçage de la VM, commandes manuelles autorisées)
#
# Pourquoi :
#   - l'image polinux/stress de l'annexe A n'existe qu'en amd64 ; sur notre VM
#     ARM64 elle échoue avec "exec format error" (constaté le 2026-12-07) ;
#   - on enregistre un traducteur QEMU dans le noyau (binfmt_misc) : le manifeste
#     de l'éditeur reste "tel quel", l'écart est porté par la VM (DECISIONS.md D04).
# Drapeau F (fix-binary) : le noyau garde le traducteur en mémoire dès
#   l'enregistrement. Indispensable pour que l'émulation marche DANS les
#   conteneurs (Docker, nœud minikube), qui ne voient pas les fichiers de la VM.
# Versions non épinglées : paquets de l'archive Ubuntu, signés et maintenus
#   (correctifs de sécurité). Versions testées le 2026-12-07 :
#   qemu-user-static 1:8.2.2+ds-0ubuntu1.20, binfmt-support 2.2.2-7.
#
# Lancement : sudo bash ~/kactus-bootstrap/03-emulation-amd64.sh
# =============================================================================
set -euo pipefail

if [[ $EUID -ne 0 ]]; then echo "Lance-moi avec sudo" >&2; exit 1; fi

echo "== 1/2 Installation du traducteur QEMU et de l'outil d'enregistrement"
apt-get update
apt-get install -y qemu-user-static binfmt-support

echo "== 2/2 Vérification : traducteur x86_64 actif, avec le drapeau F"
ENTRY=/proc/sys/fs/binfmt_misc/qemu-x86_64
if [[ -f "$ENTRY" ]] && grep -q '^enabled' "$ENTRY" && grep -Eq '^flags: .*F' "$ENTRY"; then
  cat "$ENTRY"
  echo "OK. Test : docker run --rm --platform linux/amd64 --entrypoint stress polinux/stress --version"
else
  echo "ERREUR : traducteur x86_64 absent, désactivé ou sans drapeau F" >&2
  exit 1
fi
