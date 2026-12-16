import base64
import json
import re
import sys
import time
import urllib.request

# Terraform envoie les paramètres en JSON sur l'entrée standard
query = json.load(sys.stdin)

token = base64.b64encode(f"{query['user']}:{query['password']}".encode()).decode()
headers = {
    "Authorization": f"Basic {token}",
    "Accept": "application/vnd.vmware.vmw.rest-v1+json",
}
url = f"{query['endpoint']}/vms/{query['id']}/ip"

# Pas de proxy : vmrest est local (127.0.0.1)
opener = urllib.request.build_opener(urllib.request.ProxyHandler({}))

ipv4 = re.compile(r"^\d+\.\d+\.\d+\.\d+$")
deadline = time.time() + 300

while time.time() < deadline:
    try:
        request = urllib.request.Request(url, headers=headers)
        with opener.open(request, timeout=10) as response:
            ip = json.load(response).get("ip", "")
        if ipv4.match(ip) and not ip.startswith("169.254."):
            print(json.dumps({"ip": ip}))
            sys.exit(0)
    except (OSError, ValueError):
        pass  # vmrest n'a pas encore d'IP : on réessaie
    time.sleep(5)

print(f"IP introuvable pour la VM {query['id']}", file=sys.stderr)
sys.exit(1)