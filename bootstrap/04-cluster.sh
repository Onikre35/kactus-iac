#!/usr/bin/env bash
# =============================================================================
# 04-cluster.sh — Crée (ou redémarre) le cluster minikube
# Projet Kactus IaC — phase 0.4 (amorçage, commandes manuelles autorisées)
#
# Cahier : "Minikube ... démarré avec la seule option de mémoire, sans aucune autre option".
#   - Mémoire du cluster = mémoire de la VM − 2 Go → VM 6 Go → --memory=4g (DECISIONS D01).
#   - Pas de --cni : le CNI par défaut (kindnet) applique les NetworkPolicy,
#     vérifié par test le 2026-12-07 (DECISIONS D05).
# Résultat attendu (minikube v1.39.0) : Kubernetes v1.37.0, containerd, kindnet,
#   nœud "minikube" en 192.168.49.2, limite mémoire 4294967296 octets.
#
# Lancement SANS sudo (utilisateur du groupe docker) : bash bootstrap/04-cluster.sh
# =============================================================================
set -euo pipefail

if [[ $EUID -eq 0 ]]; then
  echo "Ne pas lancer en root : minikube refuse le driver docker avec les droits root." >&2
  exit 1
fi

minikube start --memory=4g

echo "== Vérifications"
minikube status
kubectl get nodes -o wide
docker inspect minikube --format 'Limite mémoire du nœud : {{.HostConfig.Memory}} octets'
