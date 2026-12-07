# Journal de décisions — Kactus IaC

Une entrée par écart au cahier des charges ou par choix structurant.
Format : **proposé** (ce que demandait le cahier) · **retenu** (ce que j'ai fait) · **pourquoi**.

> Version de référence : ce fichier, à la racine du dépôt `kactus-iac`. Toute modification passe par un commit.

---

## D01 — Machine : VM Ubuntu Server 24.04 ARM64 sur le Mac (UTM) — 2026-11-18
- **Proposé** : « VM Ubuntu ou Debian, avec accès à Internet ».
- **Retenu** : Ubuntu Server 24.04 LTS ARM64, sans interface graphique, 6 Go de RAM, 4 CPU, sous UTM sur un Mac M1.
- **Pourquoi** : conforme au cahier ; Ubuntu est la distribution la mieux documentée ; sans bureau, la mémoire reste pour le cluster.
- **Conséquences** : cluster de 4 Go seulement (6 − 2) ; architecture ARM64, donc images à vérifier, image web à construire en multi-architecture et annexe A à émuler (D04) ; un seul nœud, donc pas de vraie haute disponibilité.

## D02 — Docker Engine depuis le dépôt officiel de Docker — 2026-11-18
- **Proposé** : « Docker Engine pour construire l'image de l'application web ».
- **Retenu** : paquets `docker-ce` du dépôt officiel de Docker (signé), ni `docker.io` d'Ubuntu ni snap (`bootstrap/01-docker.sh`). L'utilisateur `kactus` est dans le groupe `docker`.
- **Pourquoi** : versions à jour et compatibilité avec minikube. Le groupe `docker` donne de fait les droits root sur la VM : accepté sur une VM de TP mono-utilisateur, à refuser en production.

## D03 — kubectl et minikube : binaires officiels, versions épinglées, empreintes vérifiées — 2026-12-07
- **Proposé** : minikube imposé ; rien sur la manière de l'installer.
- **Retenu** : kubectl v1.37.3 et minikube v1.39.0, téléchargés depuis dl.k8s.io et GitHub, vérifiés par SHA-256 (`bootstrap/02-kubectl-minikube.sh`).
- **Pourquoi** : reproductibilité, même logique que le refus du tag `latest` ; kubectl doit rester à une version mineure près du cluster (Kubernetes v1.37.0 par défaut avec minikube 1.39.0).
- **Limite** : le fichier `.sha256` vient du même serveur que le binaire. Il prouve l'intégrité du téléchargement, pas l'authenticité de la source (il faudrait une signature).

## D04 — Annexe A sur une VM ARM64 : émulation amd64 plutôt que changement d'image — 2026-12-07
- **Proposé** : « Ajoutez-le tel quel » ; l'image `polinux/stress` n'est publiée que pour amd64.
- **Constaté** : sans émulation, `exec format error` (image `linux/amd64`, digest `sha256:b6144f84f9c15dac80deb48d3a646b55c7043ab1d83ea0a697c09097aaad21aa`).
- **Retenu** : émulation QEMU (paquets Ubuntu `qemu-user-static` et `binfmt-support`), enregistrée dans le noyau avec le drapeau F (`bootstrap/03-emulation-amd64.sh`). Le manifeste de l'éditeur reste intact. Test réussi : `stress 1.0.4`, cycle de 64 Mo pendant 10 s.
- **Pourquoi** : respecte « tel quel » ; l'écart porte sur la VM, pas sur le livrable de l'éditeur. L'émulation ralentit le CPU, mais la mémoire allouée est réelle : l'épreuve 7, qui porte sur la pression mémoire, reste significative.
- **Écarté** : remplacer l'image par une image multi-architecture avec Kustomize (on changerait le logiciel livré par l'éditeur) ; image `tonistiigi/binfmt` (conteneur `--privileged` venu de Docker Hub, à relancer après chaque redémarrage).
- **Vérifié** : l'enregistrement survit au redémarrage de la VM (noyau 6.8.0-155) ; l'image tourne aussi dans le cluster (`kubectl run` avec l'image épinglée par son digest → `stress 1.0.4`), car le nœud minikube partage le noyau de la VM.

## D05 — Réseau : minikube sans autre option, le CNI par défaut applique les NetworkPolicy — 2026-12-07
- **Proposé** : minikube « démarré avec la seule option de mémoire, sans aucune autre option » ; « seule l'application web peut joindre la base de données ».
- **Hypothèse de départ** : le CNI par défaut n'applique pas les NetworkPolicy, donc il faudrait `--cni=calico` (écart). La page « Network Policy » de la documentation minikube l'affirme encore.
- **Constaté** (minikube v1.39.0, Kubernetes v1.37.0, containerd 2.3.4, CNI kindnet), dans un namespace de test :
  1. sans règle, un Pod étranger joint la cible ;
  2. avec une règle « tout interdire » en entrée : `download timed out` ;
  3. règle retirée : l'accès revient, la règle était donc bien la cause du blocage ;
  4. interdiction + exception « Pods `app=wordpress`, TCP 80 » : l'attaquant est bloqué, un Pod étiqueté `app=wordpress` passe.
- **Retenu** : `minikube start --memory=4g`, sans autre option. Pas de Calico : le cahier est respecté à la lettre.
- **Pourquoi** : le kindnet récent intègre kube-network-policies et applique les règles standard. Calico consommerait de la mémoire en plus sur un cluster de 4 Go, sans bénéfice pour nos besoins.
- **Limites** : une règle réseau fait confiance aux étiquettes, donc quiconque peut créer un Pod étiqueté `app=wordpress` passe : il faut maîtriser qui crée des Pods (tout par Git et Argo CD, droits RBAC). Le filtrage du trafic sortant n'est pas encore testé (phase 4). Le comportement dépend de la version : à retester à chaque montée de version de minikube. Calico reste le plan B (règles de refus explicites, journalisation).

## D06 — Accès de la VM à GitHub : clé de déploiement SSH durcie — 2026-12-07
- **Proposé** : un dépôt GitHub public `kactus-iac` ; rien sur la manière d'y accéder.
- **Retenu** : une clé SSH ed25519 dédiée, ajoutée comme **clé de déploiement** du seul dépôt `kactus-iac` (avec écriture). Elle est protégée par une phrase de passe et datée dans son titre, puis révoquée en fin de TP. L'empreinte de GitHub est vérifiée au premier contact. La branche `main` est protégée (pas d'écrasement d'historique, pas de suppression). L'identité Git utilise l'adresse noreply de GitHub.
- **Pourquoi** :
  - moindre privilège : la clé ouvre un seul dépôt, alors qu'une clé de compte les ouvre tous ;
  - la phrase de passe rend une clé volée inutilisable ;
  - la branche protégée limite les dégâts à des ajouts traçables ;
  - l'adresse noreply évite de publier une adresse personnelle dans un dépôt public.
- **Écarté** :
  - clé du compte (portée trop large) ;
  - jeton fine-grained en HTTPS (il expire, mais c'est un secret « au porteur », souvent stocké en clair) ;
  - transfert d'agent SSH (root sur la VM peut s'en servir pendant la session) ;
  - clé matérielle FIDO2 (la plus robuste, mais disproportionnée pour le TP) ;
  - GitHub App (trop lourde ici).
- **Limite** : le nom d'auteur d'un commit se falsifie. Seule la signature des commits prouverait l'auteur (approfondissement possible).

## D07 — Secrets versionnés, mais chiffrés avec Sealed Secrets — 2026-12-07
- **Proposé** : « ConfigMaps et Secrets […] tous versionnés dans le dépôt Git ». Le dépôt est public, et la direction veut « tout dans notre dépôt GitHub avec mot de passe ».
- **Problème** : un Secret Kubernetes est seulement **encodé** en base64, pas chiffré. Dans un dépôt public, historique compris, n'importe qui le décode (épreuve 5).
- **Retenu** : on versionne bien tous les secrets, mais **chiffrés** avec Sealed Secrets v0.41.2.
  - Le contrôleur, dans le cluster, garde la clé privée.
  - `kubeseal` chiffre avec la clé publique, et seul le SealedSecret chiffré va dans Git.
  - Le fichier `controller.yaml` de l'éditeur est conservé tel quel ; l'annotation DSI est ajoutée par Kustomize.
  - Le client `kubeseal` est vérifié par SHA-256.
  - L'image du contrôleur est épinglée par son empreinte (`sha256:e63ec6ec…`) grâce à `images:` dans Kustomize. Cet épinglage avait été oublié au premier commit ; la vérification l'a détecté, et il a été corrigé par un commit `fix`.
  - La clé privée du contrôleur est sauvegardée **hors du dépôt**, sur la VM (`~/sauvegardes`, droits 600). On la restaure avant toute réinstallation du contrôleur.
- **Pourquoi** :
  - on respecte l'esprit de l'exigence (tout est dans Git) sans exposer aucun secret ;
  - aucune extension n'est nécessaire dans Argo CD, puisqu'un SealedSecret est un manifeste comme un autre ;
  - le contrôleur est léger.
- **Écarté** :
  - Secret en clair (épreuve 5 perdue, et le mot de passe serait compromis pour toujours) ;
  - SOPS + age (la clé reste chez l'administrateur et on peut déchiffrer hors du cluster, mais Argo CD aurait besoin d'un plugin : plus complexe) ;
  - secrets créés à la main hors de Git (contraire au GitOps).
- **Limites** :
  - la clé privée vit dans le cluster ; sa sauvegarde est elle-même un secret. Celle sur la VM couvre un `minikube delete`, mais pas la perte de la VM : en production, on la placerait dans un coffre-fort de secrets ;
  - un secret déjà commité en clair n'est jamais rattrapé par le chiffrement : il faut changer le mot de passe ;
  - la release fournit aussi des signatures cosign (authenticité), non vérifiées ici (même limite que D03).

## D08 — Image web : version gravée dans l'image, base épinglée, jetons Docker Hub limités — 2026-12-07
- **Proposé** : une « image Docker personnalisée et versionnée » dont le site « affiche son numéro de version » ; des images en `latest` ; un compte Docker Hub gratuit.
- **Retenu** :
  - base `wordpress:7.1-php8.3-apache` épinglée par son empreinte ; tag de notre image = initiales + numéro (`ka1`, `ka2`…), jamais `latest` ;
  - version **gravée à la construction** (`kactus-version.txt`) et affichée par un mu-plugin (pied de page + en-tête HTTP `X-Kactus-Version`) ;
  - étiquettes OCI : version, commit d'origine (`revision`), dépôt source ;
  - `ka1` construite sur la VM, donc en arm64 seulement ; les versions suivantes seront construites par la CI en multi-architecture ;
  - publication avec un jeton Docker Hub « Repo Read & Write » à expiration courte, et `docker logout` après usage. La CI aura son propre jeton.
- **Pourquoi** :
  - une version saisie dans WordPress vivrait dans la base et ne prouverait rien après un retour en arrière de l'image (épreuve 2) ;
  - un mu-plugin ne peut pas être désactivé depuis l'administration ;
  - l'empreinte rend la construction reproductible : WordPress 7.2 sort le 8 décembre 2026, et `latest` change de sens du jour au lendemain ;
  - un jeton par usage, c'est le moindre privilège et la révocation ciblée (leçon de l'attaque contre Trivy en mars 2026).
- **Écarté** :
  - version tapée dans WordPress ;
  - tag `latest` ;
  - mot de passe Docker Hub ;
  - variante `php-fpm-alpine` + nginx (surface d'attaque plus petite, moins de CVE, mais deux conteneurs à orchestrer : argument à reprendre pour l'épreuve 6).
- **Limites** :
  - sur un compte gratuit, le jeton vaut pour tous les dépôts du compte ;
  - `docker login` stocke le jeton en base64 dans `~/.docker/config.json`, d'où le `logout` ;
  - le numéro de version est public (information mineure, exigée par le cahier).

## D09 — Site et base : 1 réplica pour la base, 2 pour WordPress, accès par NodePort et tunnel SSH — 2026-12-07
- **Proposé** : « tous les services, base de données comprise, sont déployés avec 2 réplicas » (objectif 99,99 %) ; « chaque service déployé doit être accessible via les ports adéquats ».
- **Retenu** :
  - **base** : MariaDB 12.3 LTS en StatefulSet à **1 réplica**, volume persistant de 2 Gi, Service *headless* (le port 3306 n'est jamais exposé hors du cluster) ;
  - **WordPress** : Deployment à **2 réplicas**. Le code vient de l'image ; seul `wp-content/uploads` est sur un volume (ReadWriteOnce, partagé car il n'y a qu'un nœud) ;
  - **clés et sels WordPress** : partagés par un Secret scellé. Sans cela, chaque réplica tire les siens au hasard et déconnecte les utilisateurs d'un Pod à l'autre ;
  - **mise à jour progressive** : `maxUnavailable: 0`, `maxSurge: 1` ; `revisionHistoryLimit: 7` sur le Deployment et sur le StatefulSet ;
  - **sondes** (readiness et liveness) : sur un fichier statique du Pod, délai de 3 s ;
  - **accès** : Service NodePort 30080 sur le nœud (192.168.49.2), puis tunnel SSH depuis le Mac vers `http://localhost:8080`, l'adresse enregistrée par WordPress.
- **Pourquoi** :
  - deux Pods MariaDB sur un même volume corrompent les fichiers ; sur deux volumes, les données divergent. Une vraie haute disponibilité de base demande de la réplication (Galera, opérateur) **et** plusieurs nœuds ;
  - sur un seul nœud, 99,99 % (environ 52 min d'arrêt par an) est de toute façon impossible. La note de la direction parle d'ailleurs de 99 % : les deux chiffres sont à clarifier avec la DSI ;
  - le NodePort est déclaratif (décrit dans Git), contrairement à un `kubectl port-forward` ; le tunnel SSH chiffre le trafic jusqu'à la VM.
- **Constaté** (tests du 2026-12-07) :
  - validation par le serveur sans erreur ; 3 Pods prêts ;
  - Secrets déchiffrés par le contrôleur (2 et 8 clés, annotation DSI reportée) ; volumes `Bound` ;
  - version `ka1` visible dans le pied de page et dans l'en-tête `X-Kactus-Version` ;
  - suppression forcée d'un Pod web : remplaçant créé aussitôt, et 20 réponses `200` sur 20 pendant le test.
- **Correctif** (commit `4bbab3e`) : la readiness sur `/` suivait les redirections de WordPress, d'abord vers la page d'installation (qui appelle api.wordpress.org), puis vers l'adresse publique `localhost:8080`. Elle rendait les **deux** Pods « pas prêts » en même temps : site entier injoignable. Elle est désormais recentrée sur un fichier statique du Pod. Une sonde ne vérifie que ce que le Pod maîtrise.
- **Écarté** :
  - base en 2 réplicas (corruption ou divergence des données) ;
  - Ingress (ingress-nginx est retiré depuis mars 2026, et nous n'avons pas de nom de domaine ; la Gateway API serait la piste en production) ;
  - `port-forward` comme accès permanent (processus manuel, hors de Git).
- **Limites** :
  - haute disponibilité du **Pod**, pas du **nœud** (épreuve 3) ;
  - pendant le remplacement, un seul Pod sert : la disponibilité est préservée, pas la capacité ;
  - ne **jamais** forcer la suppression du Pod de la base : un StatefulSet garantit une seule instance par identité, et une suppression forcée peut en faire tourner deux sur le même volume ;
  - base non sauvegardée pour l'instant (approfondissement) ;
  - le site n'est joignable qu'à travers le tunnel, à l'adresse `http://localhost:8080`.
