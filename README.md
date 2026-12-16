# OrionLogistics : Infrastructure as Code (Terraform + Ansible)

Projet de fin de module : déploiement automatisé d'une application web PHP
derrière un load balancer, sur deux environnements (staging et production)

- **Terraform** crée les machines virtuelles (VMware Workstation) et génère l'inventaire Ansible.
- **Ansible** configure les machines : système, base de données, serveurs web, load balancer, application via un systeme de role.

Auteur(s) : Boufaden Lyess &  Chedeme Eunock

---


## 2. Structure du dépôt

```
.
├── README.md
├── docs/                     preuves d'exécution (voir section 8)
├── terraform/
│   ├── versions.tf           fournisseurs et variables de connexion
│   ├── variables.tf          variables typées et décrites
│   ├── main.tf               VM (count), récupération des IP, inventaire
│   ├── outputs.tf            IP du lb, des web et de la db
│   ├── staging.tfvars        valeurs du staging (2 web)
│   ├── production.tfvars     valeurs de la production (3 web)
│   ├── scripts/get-vm-ip.py  lit l'IP d'une VM via l'API vmrest
│   └── templates/inventory.tpl
└── ansible/
    ├── ansible.cfg
    ├── site.yml              playbook principal (common, db, web, lb)
    ├── requirements.yml      collections Ansible nécessaires
    ├── inventories/{staging,production}/
    │   ├── hosts.ini         GÉNÉRÉ par Terraform
    │   └── group_vars/all/   vars.yml + vault.yml (chiffré)
    └── roles/                common, mariadb, nginx, php, app, haproxy
```

## 3. Prérequis

| Outil | Version utilisée | Rôle |
|---|---|---|
| Windows 11 | | machine hôte |
| VMware Workstation Pro | 17.0.0 (build 20800274) | hyperviseur |
| Terraform | 1.15.6 | création des VM |
| Python (Windows) | 3.13.2 | script `get-vm-ip.py` |
| WSL2 (Ubuntu) | | exécute Ansible |


Fournisseurs Terraform : `elsudano/vmworkstation` **1.1.6** (version fixée, voir section 7),
`hashicorp/external` ~> 2.3 et `hashicorp/local` ~> 2.5.

Ressources : 16 Go de RAM sur l'hôte. 

## 4. Mise en place initiale (une seule fois)

### 4.1 Machine modèle (template)

Les VM sont des clones d'une VM modèle Ubuntu 24.04, éteinte, qui contient déjà
la clé SSH publique du projet. Elle a été construite à partir de la boîte Vagrant
`bento/ubuntu-24.04` (Vagrant ne sert qu'à fabriquer le modèle).

Le modèle est référencé par son identifiant `vmrest` (variable `template_id`).

### 4.2 Réseau VMware

Dans le Virtual Network Editor, VMnet8 en NAT sur `192.168.52.0/24`. L'hôte doit avoir
l'adresse fixe `192.168.52.1` sur la carte « VMware Network Adapter VMnet8 »
(elle peut se réinitialiser après un redémarrage, voir section 7).

### 4.3 Dossier des VM

Le fournisseur écrit les VM dans le dossier par défaut de Workstation. Pour les placer
sur un autre disque, on utilise une jonction :

```powershell
mklink /J "C:\Users\<utilisateur>\Documents\Virtual Machines" "D:\orion\vms"
```

### 4.4 API `vmrest`

Terraform pilote VMware via l'API REST `vmrest` (`http://127.0.0.1:8697/api`).

```powershell
vmrest -C        # une seule fois : définir un utilisateur et un mot de passe
vmrest           # à laisser OUVERT pendant tout plan / apply / destroy
```

Ne jamais arrêter `vmrest` pendant qu'une opération Terraform tourne.

### 4.5 Secrets Terraform

Créer `terraform/secrets.auto.tfvars` (**ignoré par Git**) :

```hcl
vmws_user     = "terraform"
vmws_password = "<mot de passe vmrest>"
```

### 4.6 Clé SSH (côté WSL)

La clé privée correspondant à la clé publique du modèle est copiée  :

```bash
mkdir -p ~/.ssh && cp /chemin/vers/orion_ed25519 ~/.ssh/ && chmod 600 ~/.ssh/orion_ed25519
```

### 4.7 Ansible dans WSL

```bash
sudo apt install -y pipx && pipx ensurepath
pipx install --include-deps ansible
pipx install ansible-lint
cd ansible && ansible-galaxy collection install -r requirements.yml
```

Le dépôt étant sur `/mnt/d` (dossier « world-writable » pour Linux), Ansible ignore
`ansible.cfg`. On le force une fois :

```bash
echo 'export ANSIBLE_CONFIG=/mnt/d/orion/projet-orion/ansible/ansible.cfg' >> ~/.bashrc
```

### 4.8 Mot de passe du Vault

Il n'est jamais dans le dépôt. Créer le fichier dans le répertoire personnel WSL :

```bash
echo 'LE_MOT_DE_PASSE_DU_VAULT' > ~/.vault_pass_orion && chmod 600 ~/.vault_pass_orion
```

`ansible.cfg` y fait référence (`vault_password_file`). Le fichier doit rester hors de
`/mnt/d`, où tous les fichiers apparaissent comme exécutables et sont refusés.

## 5. Déploiement d'un environnement

### 5.1 Terraform (PowerShell)

```powershell
cd terraform
terraform init
terraform workspace new staging          # première fois ; ensuite : terraform workspace select staging
terraform plan "-var-file=staging.tfvars"
terraform apply -parallelism=1 "-var-file=staging.tfvars"
```

Pour la production, remplacer `staging` par `production`. Les guillemets autour de
`-var-file=...` sont obligatoires sous PowerShell. `-parallelism=1` clone les VM une par une.

`apply` crée les VM, attend leurs adresses IP et écrit
`ansible/inventories/<environnement>/hosts.ini`.

### 5.2 Ansible (WSL)

```bash
cd ansible
ansible all -m ansible.builtin.ping                                   # staging (inventaire par défaut)
ansible-playbook site.yml
ansible-playbook site.yml                                             # 2e passage : changed=0 attendu
ansible-playbook -i inventories/production/hosts.ini site.yml         # production
```

Exécution partielle : `--tags haproxy`, `--tags nginx,php`, `--limit staging-web-1`.

### 5.3 Vérification

```bash
curl http://<IP du lb>/                  # page de l'application, avec le nom du serveur web
http://<IP du lb>:8404/stats             # état des serveurs web (navigateur)
```

Rechargée plusieurs fois, la page change de serveur. Les rôles `app` et `haproxy`
exécutent aussi leurs propres contrôles (`uri` + `assert`).

### 5.4 Destruction

```powershell
terraform destroy "-var-file=staging.tfvars"
```

## 6. Choix techniques et justifications

- **Un environnement à la fois.** Avec 16 Go de RAM, staging (4 VM) et production (5 VM) ne
  tournent pas ensemble confortablement. On détruit l'un avant de créer l'autre ; c'est
  rendu possible par le fait que tout se reconstruit depuis le code.

- **Même code, deux environnements.** Seuls `*.tfvars` (Terraform) et `group_vars/` (Ansible)
  diffèrent : nombre de web, `env_name`, mot de passe de la base.


- **Inventaire généré.** Terraform écrit `hosts.ini` via `templatefile` + `local_file` ;
  Ansible n'a aucune IP écrite à la main. Le groupe `web` pilote aussi HAProxy
  (une ligne `server` par web) et les droits MariaDB (un utilisateur par IP de web).


- **Récupération des IP par script.** Le fournisseur ne renseigne jamais l'IP des VM. Une source
  `external` appelle `get-vm-ip.py`, qui interroge `vmrest` jusqu'à obtenir une adresse (max. 300 s).
  Python plutôt que PowerShell : portable, sans dépendance.


- **Variables.** Réglages d'un rôle dans `defaults/` (préfixés par le nom du rôle) ; valeurs
  propres à un environnement dans `group_vars/` ; pas de `vars/` dans les rôles.


- **Secrets.** `db_password: "{{ vault_db_password }}"` ; `vault_db_password` est chiffré avec
  Ansible Vault, **différent** en staging et en production. Les tâches qui manipulent ce
  mot de passe utilisent `no_log: true`.


- **Handlers.** Rechargement ou redémarrage d'un service seulement si sa configuration a changé,
  avec `meta: flush_handlers` quand une vérification suit immédiatement.
- **Validation avant déploiement.** `validate: haproxy -c -f %s` : une configuration HAProxy
  invalide n'est jamais installée.


- **Haute disponibilité.** HAProxy teste `/health.php` sur chaque web et retire ceux qui
  ne répondent plus. Les couches lb et db restent des points uniques de défaillance (section 9).


- **Idempotence.** Aucune tâche `shell`/`command` : uniquement des modules Ansible.
  Une 2e exécution donne `changed=0`.

## 7. Difficultés rencontrées et contournements

| Problème | Solution |
|---|---|
| Boîte Vagrant incompatible avec Workstation 17 (matériel virtuel) | `virtualhw.version = 16` dans le modèle |
| Fournisseur `elsudano/vmworkstation` 2.0.1 : échec au démarrage des VM | version **1.1.6** fixée dans `versions.tf` |
| VMnet8 sans adresse (APIPA `169.254.x.x`) | IP fixe `192.168.52.1/24` sur la carte de l'hôte |
| VM créées sur le disque C: | jonction vers `D:\orion\vms` |
| Le fournisseur ne remplit jamais l'IP | source `external` + `get-vm-ip.py` |
| `plan` proposait de modifier les VM à chaque fois | `lifecycle { ignore_changes = [denomination, description] }` |
| Arrêt de `vmrest` = plantage du fournisseur | `vmrest` reste ouvert pendant toute opération |
| Les clones gardent le nom `orion-template` | le rôle `common` fixe le nom d'hôte |
| `ansible.cfg` ignoré sur `/mnt/d` | variable `ANSIBLE_CONFIG` |
| Fichier de mot de passe Vault refusé (« Exec format error ») | placé dans `~/.vault_pass_orion` |
| Fins de ligne CRLF (Windows) / LF (Linux) | `.gitattributes` (`* text=auto eol=lf`) |
| Configuration HAProxy refusée : « Missing LF on last line » | ligne vide finale dans le modèle |
| HAProxy jamais rechargé avant le contrôle de port | `meta: flush_handlers` |
| `ansible-lint` ne trouve pas `community.*` | `requirements.yml` + `ansible-galaxy collection install` |
| `fqcn[canonical]` suggère un module inexistant (`ansible.mysql.*`) | `# noqa: fqcn[canonical]` ciblé, vérifié avec `ansible-doc` |

Sécurité volontairement allégée (laboratoire) : `host_key_checking = False`, clé SSH unique.

## 8. Preuves d'exécution (`docs/`)

| Fichier | Contenu |
|---|---|
| `terraform-staging-cycle.txt` | destroy, plan et apply du staging |
| `staging-run1.txt` / `staging-run2.txt` | 1re exécution, puis 2e à `changed=0` |
| `staging-lint.txt` | `ansible-lint` sans erreur |
| `ha-*.txt` + capture des stats | un web arrêté : le site continue de répondre |


## 9. Limites connues

- Le load balancer et la base de données sont des points uniques de défaillance.
- La page de statistiques HAProxy (`:8404`) n'a pas d'authentification.
- Pas de HTTPS. 
- Réduire le nombre de web n'efface pas l'utilisateur MariaDB créé pour l'IP supprimée.
- Un mot de passe de Vault unique protège les deux environnements.

## 10. Sources externes

- Documentation Terraform et fournisseur `elsudano/vmworkstation` (registre Terraform).
- Documentation Ansible (modules `ansible.builtin`, `community.general`, `community.mysql`), `ansible-lint`.
- Documentation HAProxy 2.8, Nginx, PHP-FPM, MariaDB.
- Boîte Vagrant `bento/ubuntu-24.04` (construction du modèle uniquement).
- Documentation de l'API REST VMware Workstation (`vmrest`).
- Un assistant IA (Claude, Anthropic) a servi de guide et de relecture pendant le projet ;
  chaque fichier a été relu, compris et testé par l'auteur.