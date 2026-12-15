[lb]
${env}-lb ansible_host=${lb_ip}

[web]
%{ for i, ip in web_ips ~}
${env}-web-${i + 1} ansible_host=${ip}
%{ endfor ~}

[db]
${env}-db ansible_host=${db_ip}

[all:vars]
ansible_user=${ssh_user}
ansible_ssh_private_key_file=${ssh_key}