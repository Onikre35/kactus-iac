# kactus-iac

Infrastructure as Code du projet **Kactus** — TP M2 UE3.22 « Administration réseau via une approche DevOps : IaC » (2026-2027).

Ce dépôt est la **source unique de vérité** : le cluster doit correspondre à ce qui est décrit ici.
Après l'installation d'Argo CD, tout changement passe par un commit.

## Contenu

| Élément | Rôle |
|---|---|
| `DECISIONS.md` | Journal de décisions : proposé / retenu / pourquoi |
| `bootstrap/` | Amorçage de la VM et du cluster (seule étape manuelle, avant Argo CD) |

## Amorçage (VM Ubuntu 24.04 ARM64)

1. `sudo bash bootstrap/01-docker.sh` — Docker Engine (dépôt officiel)
2. `sudo bash bootstrap/02-kubectl-minikube.sh` — kubectl et minikube, versions épinglées
3. `sudo bash bootstrap/03-emulation-amd64.sh` — émulation amd64 (annexe A)
4. `bash bootstrap/04-cluster.sh` — cluster minikube, 4 Go, aucune autre option

## Sécurité

Dépôt public : **aucun secret en clair**, ni aujourd'hui ni dans l'historique.
