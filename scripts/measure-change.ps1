param(
    [Parameter(Mandatory = $true)]
    [ValidateSet("5", "3")]
    [string]$DesiredReplicas,

    [Parameter(Mandatory = $false)]
    [string]$ChangeName = "git-change"
)

$deployment = "gitops-nginx"
$namespace = "exp10"
$context = "kind-exp10-gitops"
$start = Get-Date

$deadline = (Get-Date).AddSeconds(300)
while ((Get-Date) -lt $deadline) {
    $spec = [int](kubectl --context $context get deployment/$deployment -n $namespace -o jsonpath='{.spec.replicas}')
    $ready = [int](kubectl --context $context get deployment/$deployment -n $namespace -o jsonpath='{.status.readyReplicas}')
    if ($spec -eq [int]$DesiredReplicas -and $ready -eq [int]$DesiredReplicas) {
        [pscustomobject]@{
            ChangeName = $ChangeName
            DesiredReplicas = [int]$DesiredReplicas
            StartUtc = $start.ToUniversalTime().ToString("o")
            SyncedAtUtc = (Get-Date).ToUniversalTime().ToString("o")
            SyncSeconds = [math]::Round(((Get-Date) - $start).TotalSeconds, 2)
        } | ConvertTo-Json
        exit 0
    }
    Start-Sleep -Seconds 2
}
Write-Error "Deployment did not reach $DesiredReplicas replicas within 300 seconds."
