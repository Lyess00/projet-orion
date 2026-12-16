# Rôle `haproxy`

Installe HAProxy, le load balancer qui est le point d'entrée de l'infrastructure (groupe `lb`).

## Ce que fait le rôle

- installe HAProxy ;
- génère `haproxy.cfg` : **une ligne `server` par machine du groupe `web`** (adresses lues dans l'inventaire) ;
- teste la configuration avant de l'installer (`validate: haproxy -c -f %s`) : une configuration invalide n'est jamais déployée ;
- recharge HAProxy sans coupure si la configuration a changé (handler) ;
- active la vérification de santé : HAProxy interroge `/health.php` et retire un web qui ne répond plus ;
- expose une page de statistiques ;
- envoie des requêtes de test (2 par serveur web) et vérifie que **tous** les web ont répondu.

## Variables (`defaults/main.yml`)

| Variable | Défaut | Rôle |
|---|---|---|
| `haproxy_port` | `80` | port d'écoute pour les visiteurs |
| `haproxy_backend_port` | `80` | port des serveurs web (doit être égal à `nginx_port`) |
| `haproxy_stats_port` | `8404` | port de la page de statistiques |
| `haproxy_balance` | `roundrobin` | algorithme de répartition (chacun son tour) |

## Prérequis

- Groupe `web` non vide dans l'inventaire ; applications déployées (page `/health.php`).

## Utilisation

`ansible-playbook site.yml --tags haproxy`

## Vérification

- `curl http://<IP du lb>/` plusieurs fois : le serveur affiché change.
- Page de statistiques : `http://<IP du lb>:8404/stats` (sans authentification, adaptée à un laboratoire).