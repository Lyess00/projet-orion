# Rôle `mariadb`

Installe et configure la base de données de l'application (groupe `db`).

## Ce que fait le rôle

- installe MariaDB et le connecteur Python nécessaire à Ansible ;
- dépose un fichier de configuration (`/etc/mysql/mariadb.conf.d/99-orion.cnf`) ;
- redémarre MariaDB **uniquement si cette configuration a changé** (handler) ;
- crée la base de l'application ;
- crée l'utilisateur de l'application, **un par serveur web** (adresses lues dans l'inventaire), avec tous les droits sur cette base seulement ;
- vérifie que le port est ouvert.

## Variables (`defaults/main.yml`)

| Variable | Rôle |
|---|---|
| `mariadb_packages` | paquets installés |
| `mariadb_allowed_hosts` | adresses autorisées à se connecter : les IP du groupe `web` |
| `mariadb_db_name` | nom de la base (vient de `db_name`) |

Autres réglages : adresse d'écoute, port, utilisateur et mot de passe (de `db_user` et `db_password`).

## Prérequis

- Variables d'environnement : `db_name`, `db_user`, `db_password` (`group_vars/all/vars.yml`).
- `db_password` vient du Vault (`vault_db_password`) ; les tâches concernées utilisent `no_log: true`.
- Collection `community.mysql`.

## Utilisation

`ansible-playbook site.yml --tags mariadb`

## Vérification

La tâche finale attend que le port soit ouvert. Une 2e exécution donne `changed=0`.