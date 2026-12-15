$ErrorActionPreference = "Stop"
$q = [Console]::In.ReadToEnd() | ConvertFrom-Json
$cred = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes("$($q.user):$($q.password)"))
$h = @{ Authorization = "Basic $cred"; Accept = "application/vnd.vmware.vmw.rest-v1+json" }

$ip = ""
$end = (Get-Date).AddSeconds(300)
while ((Get-Date) -lt $end) {
    try {
        $r = Invoke-RestMethod -Uri "$($q.endpoint)/vms/$($q.id)/ip" -Headers $h
        if ($r.ip -match '^\d+\.\d+\.\d+\.\d+$' -and $r.ip -notlike '169.254.*') { $ip = $r.ip; break }
    } catch { }
    Start-Sleep -Seconds 5
}
if (-not $ip) { [Console]::Error.WriteLine("IP introuvable pour la VM $($q.id)"); exit 1 }
@{ ip = $ip } | ConvertTo-Json -Compress