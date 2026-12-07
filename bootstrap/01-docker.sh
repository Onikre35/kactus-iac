#!/usr/bin/env bash
# =============================================================================
# 01-docker.sh — Installe Docker Engine (dépôt officiel Docker) sur Ubuntu 24.04
# Projet Kactus IaC — phase 0 (amorçage de la VM, commandes manuelles autorisées)
#
# Pourquoi le dépôt officiel et pas "apt install docker.io" ni le snap ?
#   - le cahier impose "Docker Engine" ;
#   - docker.io (paquet Ubuntu) est souvent en retard de versions ;
#   - le snap docker pose des problèmes de droits/chemins avec minikube.
#
# Lancement :  sudo bash ~/kactus-bootstrap/01-docker.sh
# Source de la procédure : https://docs.docker.com/engine/install/ubuntu/
# =============================================================================
set -euo pipefail   # arrêter le script à la première erreur

# Le script doit tourner en root (sudo), mais on retient l'utilisateur réel
if [[ $EUID -ne 0 ]]; then echo "Lance-moi avec sudo" >&2; exit 1; fi
REAL_USER="${SUDO_USER:-kactus}"

echo "== 1/6 Retirer d'éventuels paquets Docker non officiels (sans erreur s'ils sont absents)"
for pkg in docker.io docker-doc docker-compose docker-compose-v2 podman-docker containerd runc; do
  apt-get remove -y "$pkg" >/dev/null 2>&1 || true
done

echo "== 2/6 Outils nécessaires pour ajouter un dépôt signé"
apt-get update
apt-get install -y ca-certificates curl

echo "== 3/6 Clé GPG de Docker : apt vérifiera que les paquets viennent bien de Docker"
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
chmod a+r /etc/apt/keyrings/docker.asc

echo "== 4/6 Déclaration du dépôt Docker (architecture arm64, version Ubuntu 'noble')"
ARCH="$(dpkg --print-architecture)"
CODENAME="$(. /etc/os-release && echo "${UBUNTU_CODENAME:-$VERSION_CODENAME}")"
echo "deb [arch=${ARCH} signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu ${CODENAME} stable" \
  > /etc/apt/sources.list.d/docker.list

echo "== 5/6 Installation de Docker Engine + buildx (images multi-architecture)"
apt-get update
apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
systemctl enable --now docker

echo "== 6/6 Ajout de ${REAL_USER} au groupe docker (utiliser docker sans sudo)"
# ATTENTION sécurité : être dans le groupe docker = être root de fait sur la VM.
# Acceptable sur une VM de TP mono-utilisateur ; à noter dans le journal.
usermod -aG docker "$REAL_USER"

echo
docker --version
docker buildx version
echo "OK. Déconnecte-toi puis reconnecte-toi (exit, puis ssh) pour que le groupe docker soit pris en compte."
