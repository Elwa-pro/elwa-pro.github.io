# elwa-pro.github.io

[![Tests du site](https://github.com/Elwa-pro/elwa-pro.github.io/actions/workflows/tests.yml/badge.svg)](https://github.com/Elwa-pro/elwa-pro.github.io/actions/workflows/tests.yml)

Mon portfolio : https://elwa-pro.github.io (aussi en [anglais](https://elwa-pro.github.io/en/) et en [arabe](https://elwa-pro.github.io/ar/))

C'est une baie serveur en 3D. On choisit un port du switch et on suit le câble jusqu'à la section. Pour aller vite, tout tient sur [une page](https://elwa-pro.github.io/essentiel.html).

La langue s'adapte au visiteur, avec les CV qui vont avec : le script regarde les langues du navigateur et le fuseau horaire. L'adresse IP n'est envoyée à aucun service de localisation. Un clic sur une autre langue est retenu dans le navigateur.

La 3D tourne avec Three.js (`app.js`). Sur téléphone, ou si le navigateur ne gère pas la 3D, c'est `simple.html` qui s'affiche.

## Sécurité

- Une CSP sur chaque page : seuls les scripts du site tournent, reconnus par leur empreinte SHA-256.
- Aucun script extérieur, aucun cookie. Le site lit une seule adresse, l'API de GitHub pour le voyant. Les visites sont comptées par une image de GoatCounter.
- Les tests tournent à chaque mise en ligne et une fois par jour : secrets dans l'historique, CSP, liens, HTTPS, certificat.
- Le voyant de l'écran d'accueil affiche leur dernier résultat, même s'il est rouge.

GitHub Pages ne permet pas de régler les en-têtes HTTP. La CSP est donc dans une balise `meta`, qui ne sait pas interdire l'affichage dans un cadre : un script s'en charge.

Une faille ? Voir [security.txt](https://elwa-pro.github.io/.well-known/security.txt).

Licences : Three.js (MIT), polices Barlow et Cairo (OFL).
