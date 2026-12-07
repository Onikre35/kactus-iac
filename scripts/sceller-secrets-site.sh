#!/usr/bin/env bash
# =============================================================================
# sceller-secrets-site.sh — Génère les secrets du site et les SCELLE (Sealed Secrets)
# Projet Kactus IaC — phase 1.3 (décision D07)
#
# Produit deux fichiers CHIFFRÉS, sans danger dans un dépôt public :
#   k8s/site/mariadb-sealedsecret.yaml    mots de passe root et applicatif de MariaDB
#   k8s/site/wordpress-sealedsecret.yaml  8 clés et sels de WordPress
# Les valeurs sont tirées au hasard (openssl). Elles ne sont jamais affichées ni écrites
# en clair sur le disque : elles n'existent qu'en mémoire, le temps du chiffrement.
#
# ATTENTION : le script refuse d'écraser des fichiers existants. Un nouveau mot de passe
# dans le Secret ne change PAS celui déjà enregistré dans la base : MariaDB ne lit
# MARIADB_PASSWORD qu'à sa toute première initialisation. Changer un mot de passe
# est une procédure à part (ALTER USER dans la base, puis nouveau Secret scellé).
#
# Prérequis : contrôleur Sealed Secrets en marche, kubeseal installé.
# Lancement, depuis la racine du dépôt et sans sudo : bash scripts/sceller-secrets-site.sh
# =============================================================================
set -euo pipefail

NS=kactus-ka                          # le SealedSecret ne sera déchiffrable que dans ce namespace
DSI="dsi.kactus/dossier=KCT-2026-1911" # annotation DSI, reportée sur le Secret créé par le contrôleur
DOSSIER=k8s/site

for f in "$DOSSIER/mariadb-sealedsecret.yaml" "$DOSSIER/wordpress-sealedsecret.yaml"; do
  if [[ -e "$f" ]]; then
    echo "ERREUR : $f existe déjà, je ne l'écrase pas (voir l'avertissement en tête du script)." >&2
    exit 1
  fi
done
trap 'rm -f "$DOSSIER"/*.tmp' EXIT    # en cas d'erreur, aucun fichier à moitié écrit ne reste

aleatoire() { openssl rand -base64 "$1" | tr -d '\n'; }   # $1 octets aléatoires, encodés en texte

sceller() {   # lit un Secret (YAML) sur l'entrée standard, ajoute l'annotation DSI, le chiffre
  kubectl annotate --local -f - "$DSI" -o yaml | kubeseal --format yaml
}

echo "== 1/2 Secrets de MariaDB (mot de passe root + mot de passe de l'utilisateur wordpress)"
kubectl -n "$NS" create secret generic mariadb-secrets \
  --from-literal=MARIADB_ROOT_PASSWORD="$(aleatoire 32)" \
  --from-literal=MARIADB_PASSWORD="$(aleatoire 32)" \
  --dry-run=client -o yaml | sceller > "$DOSSIER/mariadb-sealedsecret.yaml.tmp"
mv "$DOSSIER/mariadb-sealedsecret.yaml.tmp" "$DOSSIER/mariadb-sealedsecret.yaml"

echo "== 2/2 Clés et sels de WordPress (identiques pour les 2 réplicas)"
args=()
for k in AUTH_KEY SECURE_AUTH_KEY LOGGED_IN_KEY NONCE_KEY AUTH_SALT SECURE_AUTH_SALT LOGGED_IN_SALT NONCE_SALT; do
  args+=(--from-literal="WORDPRESS_${k}=$(aleatoire 48)")
done
kubectl -n "$NS" create secret generic wordpress-secrets "${args[@]}" \
  --dry-run=client -o yaml | sceller > "$DOSSIER/wordpress-sealedsecret.yaml.tmp"
mv "$DOSSIER/wordpress-sealedsecret.yaml.tmp" "$DOSSIER/wordpress-sealedsecret.yaml"
unset args

echo "== Vérification : chaque fichier est un SealedSecret avec des données chiffrées"
grep -H '^kind:' "$DOSSIER"/*-sealedsecret.yaml
grep -c 'encryptedData' "$DOSSIER"/*-sealedsecret.yaml
echo "OK. Relire avec git diff avant de commiter. Ne jamais commiter de 'kind: Secret' non scellé."
