# Rôle `php`

Installe PHP-FPM et ses extensions pour exécuter l'application (groupe `web`).

## Ce que fait le rôle

- installe PHP-FPM, la ligne de commande PHP et l'extension MySQL ;
- dépose un fichier de réglages (`99-orion.ini`) : limite mémoire, fuseau horaire, masquage de la version de PHP ;
- recharge PHP-FPM **seulement si ce fichier a changé** (handler) ;
- vérifie que le socket de PHP-FPM existe, c'est ce socket que Nginx utilise.

## Variables (`defaults/main.yml`)

| Variable | Défaut | Rôle |
|---|---|---|
| `php_packages` | `php<version>-fpm`, `-cli`, `-mysql` | paquets installés |
| `php_service` | `php<version>-fpm` | nom du service |
| `php_socket` | `/run/php/php<version>-fpm.sock` | socket utilisé par Nginx |
| `php_memory_limit` | `128M` | mémoire maximale d'un script |
| `php_expose` | `"Off"` | masque la version de PHP (entre guillemets : sans eux YAML lit `Off` comme un booléen) |
| `php_timezone` | `Europe/Paris` | fuseau horaire de PHP |

## Prérequis

- `php_version` dans `group_vars/all/vars.yml` (`"8.3"` pour Ubuntu 24.04).

## Utilisation

`ansible-playbook site.yml --tags php`

## Vérification

Sur un web : `php -v` et `systemctl status php8.3-fpm`. Une 2e exécution donne `changed=0`.