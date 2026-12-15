variable "environment" {
  type        = string
  description = "Nom de l'environnement (staging ou production)"
  validation {
    condition     = contains(["staging", "production"], var.environment)
    error_message = "environment doit valoir staging ou production."
  }
}

variable "web_count" {
  type        = number
  description = "Nombre de serveurs web (Nginx + PHP-FPM)"
  validation {
    condition     = var.web_count >= 1
    error_message = "Il faut au moins un serveur web."
  }
}

variable "template_id" {
  type        = string
  description = "Identifiant vmrest de la VM template Ubuntu 24.04"
}

variable "vm_dir" {
  type        = string
  description = "Dossier de stockage des VMs sur le disque D:"
  default     = "D:\\orion\\vms"
}

variable "vm_cpus" {
  type        = number
  description = "Nombre de vCPU par VM"
  default     = 1
}

variable "vm_memory" {
  type        = number
  description = "Mémoire par VM en Mo"
  default     = 1024
}

variable "ssh_user" {
  type        = string
  description = "Utilisateur SSH présent dans le template"
  default     = "vagrant"
}

variable "ssh_private_key_path" {
  type        = string
  description = "Chemin de la clé privée SSH, vu depuis la machine qui lance Ansible (WSL)"
  default     = "~/.ssh/orion_ed25519"
}