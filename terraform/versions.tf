terraform {
  required_version = ">= 1.5.0"

  required_providers {
    vmworkstation = {
      source  = "elsudano/vmworkstation"
      version = "1.1.6"
    }
    external = {
      source  = "hashicorp/external"
      version = "~> 2.3"
    }
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

provider "vmworkstation" {
  user     = var.vmws_user
  password = var.vmws_password
  url      = var.vmws_endpoint
  https    = false
}

variable "vmws_user" {
  type        = string
  description = "Utilisateur de l'API REST vmrest de VMware Workstation"
}

variable "vmws_password" {
  type        = string
  description = "Mot de passe de l'API REST vmrest"
  sensitive   = true
}

variable "vmws_endpoint" {
  type        = string
  description = "URL de l'API vmrest"
  default     = "http://127.0.0.1:8697/api"
}
