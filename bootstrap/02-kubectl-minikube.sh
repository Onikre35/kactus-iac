#!/usr/bin/env bash
# =============================================================================
# 02-kubectl-minikube.sh — Installe kubectl et minikube (binaires officiels)
# Projet Kactus IaC — phase 0.2 (amorçage de la VM, commandes manuelles autorisées)
#
# Pourquoi des versions ÉPINGLÉES (et pas "latest" / "stable") ?
#   - même raison que pour les images : une installation doit être reproductible ;
#     relancer ce script dans 6 mois doit donner exactement le même résultat.
# Pourquoi kubectl v1.37 ?
#   - minikube v1.39.0 démarre Kubernetes v1.37.0 par défaut (on ne passe pas
#     --kubernetes-version : le cahier impose "seulement l'option mémoire") ;
#   - règle de compatibilité : kubectl doit rester à ±1 version mineure du cluster.
# Pourquoi vérifier la somme SHA-256 ?
#   - on contrôle que le fichier téléchargé est intact (lien avec la compromission
#     de Trivy en mars 2026 : la chaîne d'approvisionnement est un risque).
#   - LIMITE : le .sha256 vient du même serveur que le binaire. Il détecte un
#     fichier corrompu, pas un serveur compromis (pour ça : signatures, ex. cosign).
#
# Lancement :  sudo bash ~/kactus-bootstrap/02-kubectl-minikube.sh
# Sources : https://kubernetes.io/docs/tasks/tools/install-kubectl-linux/
#           https://minikube.sigs.k8s.io/docs/start/
#           https://github.com/kubernetes/minikube/releases/tag/v1.39.0
# =============================================================================
set -euo pipefail

if [[ $EUID -ne 0 ]]; then echo "Lance-moi avec sudo" >&2; exit 1; fi

KUBECTL_VERSION="v1.37.3"    # dernier correctif de la branche 1.37 (relevé le 2026-12-07)
MINIKUBE_VERSION="v1.39.0"   # dernière version de minikube (publiée le 2026-09-01)
ARCH="$(dpkg --print-architecture)"   # arm64 sur notre VM UTM (Mac M1)

WORKDIR="$(mktemp -d)"       # dossier temporaire : on ne laisse rien traîner
trap 'rm -rf "$WORKDIR"' EXIT
cd "$WORKDIR"

echo "== 1/3 kubectl ${KUBECTL_VERSION} (${ARCH})"
curl -fsSLO "https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/linux/${ARCH}/kubectl"
curl -fsSLO "https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/linux/${ARCH}/kubectl.sha256"
echo "$(cat kubectl.sha256)  kubectl" | sha256sum --check
install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl

echo "== 2/3 minikube ${MINIKUBE_VERSION} (${ARCH})"
BASE="https://github.com/kubernetes/minikube/releases/download/${MINIKUBE_VERSION}"
curl -fsSLO "${BASE}/minikube-linux-${ARCH}"
curl -fsSLO "${BASE}/minikube-linux-${ARCH}.sha256"
echo "$(cat "minikube-linux-${ARCH}.sha256")  minikube-linux-${ARCH}" | sha256sum --check
install -o root -g root -m 0755 "minikube-linux-${ARCH}" /usr/local/bin/minikube

echo "== 3/3 Vérification"
kubectl version --client
minikube version
echo "OK. Ne pas lancer 'minikube start' tout de suite : d'abord le test d'émulation amd64 (phase 0.3)."
