# diag.ps1 - quick container diagnostics (state, restarts, health, logs, events, resources)
param(
    [Parameter(Mandatory = $true)][string]$Container,
    [int]$Tail = 20,
    [string]$Since = '30m'
)

docker inspect $Container *> $null
if ($LASTEXITCODE -ne 0) { Write-Error "Container '$Container' not found"; exit 1 }

$i = (docker inspect $Container | ConvertFrom-Json)[0]
$health = if ($i.State.Health) { $i.State.Health.Status } else { 'none' }

"== State =="
"image        : $($i.Config.Image)"
"status       : $($i.State.Status)"
"exit code    : $($i.State.ExitCode)"
"OOMKilled    : $($i.State.OOMKilled)"
"restarts     : $($i.RestartCount)"
"restart policy: $($i.HostConfig.RestartPolicy.Name)"
"health       : $health"

"== Resources =="
docker stats --no-stream --format "cpu {{.CPUPerc}} | mem {{.MemUsage}} ({{.MemPerc}})" $Container

"== Events (last $Since) =="
$until = [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
docker events --since $Since --until $until --filter "container=$Container" --filter event=start --filter event=die --filter event=oom --filter event=kill --filter event=stop --filter event=health_status --format "{{.Time}} {{.Action}} {{.Actor.Attributes.exitCode}}" | ForEach-Object { ($_ -replace "<no value>", "").TrimEnd() }

"== Logs (last $Tail lines) =="
docker logs --tail $Tail $Container
