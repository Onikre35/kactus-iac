# kactus-iac

Infrastructure as Code du projet **Kactus** — TP M2 UE3.22 « Administration réseau via une approche DevOps : IaC » (2026-2027).

Ce dépôt est la **source unique de vérité** : le cluster doit correspondre à ce qui est décrit ici.
Après l'installation d'Argo CD, tout changement passe par un commit.

## Contenu

| Élément | Rôle |
|---|---|
| `DECISIONS.md` | Journal de décisions : proposé / retenu / pourquoi |
| `bootstrap/` | Amorçage de la VM et du cluster (seule étape manuelle, avant Argo CD) |
| `app/web/` | Image WordPress Kactus (`Dockerfile` + mu-plugin qui affiche la version) |
| `k8s/plateforme/sealed-secrets/` | Contrôleur Sealed Secrets (manifeste de l'éditeur intact + Kustomize) |
| `k8s/site/` | Site : namespace `kactus-ka`, WordPress ×2, MariaDB ×1, volumes, secrets scellés |
| `scripts/sceller-secrets-site.sh` | Génère et chiffre les secrets du site (refuse d'écraser l'existant) |

## Amorçage (VM Ubuntu 24.04 ARM64)

1. `sudo bash bootstrap/01-docker.sh` — Docker Engine (dépôt officiel)
2. `sudo bash bootstrap/02-kubectl-minikube.sh` — kubectl et minikube, versions épinglées
3. `sudo bash bootstrap/03-emulation-amd64.sh` — émulation amd64 (annexe A)
4. `bash bootstrap/04-cluster.sh` — cluster minikube, 4 Go, aucune autre option
5. `kubectl apply -k k8s/plateforme/sealed-secrets` — contrôleur Sealed Secrets
   (si le cluster est recréé : restaurer d'abord la clé sauvegardée hors dépôt, voir D07)
6. `kubectl apply -k k8s/site` — le site

## Accès au site

Service NodePort `30080` sur le nœud minikube (`192.168.49.2`), joignable depuis la VM.
Depuis le poste : `ssh -N -L 8080:192.168.49.2:30080 kactus-iac`, puis **http://localhost:8080**
(l'adresse enregistrée par WordPress à l'installation).

La version de l'image est visible dans le pied de page et dans l'en-tête HTTP `X-Kactus-Version`.

## Sécurité

Dépôt public : **aucun secret en clair**, ni aujourd'hui ni dans l'historique.
Les secrets sont chiffrés avec Sealed Secrets : seul le cluster peut les déchiffrer.
