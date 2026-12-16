# Rôle `app`

Déploie l'application PHP d'Orion (groupe `web`).

## Ce que fait le rôle

- crée le dossier de configuration `/etc/orion` (droits restreints) ;
- génère `config.php` avec les paramètres de connexion à la base, **mot de passe masqué dans les logs** (`no_log: true`) ;
- dépose la page d'accueil `index.php` : elle affiche le serveur, l'environnement et l'état de la connexion à la base ;
- dépose `health.php`, la page de santé interrogée par HAProxy ;
- teste l'application avec `uri` (`/health.php` et la page d'accueil) puis `assert`.

## Variables (`defaults/main.yml`)

| Variable | Rôle |
|---|---|
| `app_root` | dossier de l'application (`web_root`) |
| `app_config_path` | chemin du fichier de configuration |
| `app_db_host` | adresse de la base (IP du premier hôte du groupe `db`) |
| `app_db_name`, `app_db_user`, `app_db_password` | accès à la base (viennent de `db_*`) |
| `app_env` | nom de l'environnement affiché (`env_name`) |

## Prérequis

- Rôles `nginx` et `php` appliqués ; base MariaDB prête et accessible depuis le web.
- Variables `db_*` et `env_name` définies, `db_password` fourni par le Vault.

## Utilisation

`ansible-playbook site.yml --tags app`

## Vérification

Le rôle vérifie lui-même que `/health.php` répond `OK` et que la page d'accueil indique `connectée`.
À la main : `curl http://<IP du web>/`.