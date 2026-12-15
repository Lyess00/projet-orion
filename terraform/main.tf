locals {
  prefix = "orion-${var.environment}"

  ip_query = {
    user     = var.vmws_user
    password = var.vmws_password
    endpoint = var.vmws_endpoint
  }
  ip_script = ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", "${path.module}/scripts/get-vm-ip.ps1"]
}

resource "vmworkstation_vm" "lb" {
  sourceid     = var.template_id
  denomination = "${local.prefix}-lb"
  description  = "Load balancer HAProxy (${var.environment})"
  path         = "${var.vm_dir}\\${local.prefix}-lb"
  processors   = var.vm_cpus
  memory       = var.vm_memory
  state        = "on"
  lifecycle {
    ignore_changes = [denomination, description]
  }
}

resource "vmworkstation_vm" "web" {
  count        = var.web_count
  sourceid     = var.template_id
  denomination = "${local.prefix}-web-${count.index + 1}"
  description  = "Serveur web Nginx + PHP-FPM (${var.environment})"
  path         = "${var.vm_dir}\\${local.prefix}-web-${count.index + 1}"
  processors   = var.vm_cpus
  memory       = var.vm_memory
  state        = "on"
  lifecycle {
    ignore_changes = [denomination, description]
  }
}

resource "vmworkstation_vm" "db" {
  sourceid     = var.template_id
  denomination = "${local.prefix}-db"
  description  = "Base de données MariaDB (${var.environment})"
  path         = "${var.vm_dir}\\${local.prefix}-db"
  processors   = var.vm_cpus
  memory       = var.vm_memory
  state        = "on"
  lifecycle {
    ignore_changes = [denomination, description]
  }
}

data "external" "lb_ip" {
  program = local.ip_script
  query   = merge(local.ip_query, { id = vmworkstation_vm.lb.id })
}

data "external" "web_ip" {
  count   = var.web_count
  program = local.ip_script
  query   = merge(local.ip_query, { id = vmworkstation_vm.web[count.index].id })
}

data "external" "db_ip" {
  program = local.ip_script
  query   = merge(local.ip_query, { id = vmworkstation_vm.db.id })
}

resource "local_file" "inventory" {
  filename = "${path.module}/../ansible/inventories/${var.environment}/hosts.ini"
  content = templatefile("${path.module}/templates/inventory.tpl", {
    env      = var.environment
    lb_ip    = data.external.lb_ip.result.ip
    web_ips  = [for d in data.external.web_ip : d.result.ip]
    db_ip    = data.external.db_ip.result.ip
    ssh_user = var.ssh_user
    ssh_key  = var.ssh_private_key_path
  })
}