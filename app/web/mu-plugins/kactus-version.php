<?php
/**
 * Plugin Name: Kactus - version de l'image
 * Description: Affiche la version de l'image Docker (fixée à la construction)
 *              dans le pied de page et dans l'en-tête HTTP X-Kactus-Version.
 *
 * Extension "must-use" (mu-plugins) : chargée automatiquement par WordPress,
 * impossible à désactiver depuis l'interface d'administration.
 */

defined('ABSPATH') || exit;

/** Lit la version gravée dans l'image (fichier créé par le Dockerfile). */
function kactus_version(): string
{
    $fichier = ABSPATH . 'kactus-version.txt';
    $version = is_readable($fichier) ? trim((string) file_get_contents($fichier)) : '';
    return $version !== '' ? $version : 'inconnue';
}

/** En-tête HTTP : vérifiable avec "curl -I", sans navigateur. */
add_action('send_headers', function () {
    header('X-Kactus-Version: ' . kactus_version());
});

/** Pied de page : visible par un humain sur chaque page du site. */
add_action('wp_footer', function () {
    echo '<p style="text-align:center;font-size:12px;opacity:.7">Kactus · version '
        . esc_html(kactus_version()) . '</p>';
});
