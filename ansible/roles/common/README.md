# Rôle `common`

Préparation de base appliquée à **toutes** les machines (lb, web, db).

## Ce que fait le rôle

- fixe le nom d'hôte de la machine sur son nom d'inventaire (`staging-web-1`, …) et empêche cloud-init de le remettre à `orion-template` ;
- ajoute ce nom dans `/etc/hosts` ;
- met à jour le cache des paquets ;
- installe les paquets de base ;
- règle le fuseau horaire.

## Variables (`defaults/main.yml`)

| Variable | Défaut | Rôle |
|---|---|---|
| `common_packages` | `curl`, `vim`, `ca-certificates` | paquets installés sur toutes les machines |
| `common_timezone` | `Europe/Paris` | fuseau horaire |

## Prérequis

- Ubuntu 24.04, accès SSH et `become: true`.
- Collection `community.general` (module `timezone`).

## Utilisation

`ansible-playbook site.yml --tags common`

## Vérification

Le rôle est idempotent : une 2e exécution affiche `changed=0`.
Contrôle manuel : `ansible all -m ansible.builtin.command -a hostname`.