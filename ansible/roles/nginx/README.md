# Rôle `nginx`

Installe Nginx et le configure pour servir une application PHP (groupe `web`).

## Ce que fait le rôle

- installe Nginx et supprime le site par défaut ;
- crée le dossier racine du site ;
- déploie le site `orion.conf` (modèle Jinja) qui envoie les pages `.php` à PHP-FPM ;
- ajoute un en-tête `X-Served-By` qui indique le serveur ayant répondu (utile pour vérifier la répartition de charge) ;
- recharge Nginx **seulement si la configuration a changé** (handler) ;
- vérifie que le port est ouvert.

## Variables (`defaults/main.yml`)

| Variable | Défaut | Rôle |
|---|---|---|
| `nginx_port` | `80` | port d'écoute |
| `nginx_root` | `{{ web_root }}` | dossier du site |
| `nginx_php_version` | `{{ php_version }}` | version de PHP-FPM utilisée |

## Prérequis

- `web_root` et `php_version` dans `group_vars/all/vars.yml`.
- Le rôle `php` doit être appliqué (socket PHP-FPM).

## Utilisation

`ansible-playbook site.yml --tags nginx`

## Vérification

`curl -I http://<IP du web>/` : l'en-tête `X-Served-By` affiche le nom de la machine.
Avant le déploiement de l'application, un dossier vide donne `403` ; une fois l'application déployée, `200`.