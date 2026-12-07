# =============================================================================
# Image web Kactus : WordPress officiel + affichage de la version de l'image.
#
# Version de l'image = initiales + numéro (ka1, ka2...), passée à la construction :
#   docker build --build-arg KACTUS_VERSION=ka1 \
#                --build-arg GIT_SHA=$(git rev-parse --short HEAD) \
#                -t onikr3/kactus-wordpress:ka1 app/web
#
# Base : image officielle WordPress 7.1, PHP 8.3 (variante par défaut), Apache.
# Épinglée par son empreinte (digest) : on sait exactement sur quoi on construit.
# =============================================================================
FROM wordpress:7.1-php8.3-apache@sha256:5514072bf6fadd563e98959724880fbc0afb99455a8644e878d373aabf7706d5

ARG KACTUS_VERSION=dev
ARG GIT_SHA=inconnu

# Traçabilité : étiquettes standard OCI, lisibles avec "docker inspect".
LABEL org.opencontainers.image.title="kactus-wordpress" \
      org.opencontainers.image.version="${KACTUS_VERSION}" \
      org.opencontainers.image.revision="${GIT_SHA}" \
      org.opencontainers.image.source="https://github.com/Onikre35/kactus-iac"

# La version est GRAVÉE dans l'image (un fichier), pas saisie dans WordPress :
# elle prouve quelle image tourne, quel que soit le contenu de la base.
# Le script de démarrage officiel copie /usr/src/wordpress dans /var/www/html.
RUN echo "${KACTUS_VERSION}" > /usr/src/wordpress/kactus-version.txt
COPY mu-plugins/kactus-version.php /usr/src/wordpress/wp-content/mu-plugins/kactus-version.php
