output "lb_ip" {
  description = "IP du load balancer"
  value       = data.external.lb_ip.result.ip
}

output "web_ips" {
  description = "IPs des serveurs web"
  value       = [for d in data.external.web_ip : d.result.ip]
}

output "db_ip" {
  description = "IP de la base de données"
  value       = data.external.db_ip.result.ip
}