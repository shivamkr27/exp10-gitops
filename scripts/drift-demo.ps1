$ErrorActionPreference = "Stop"
$context = "kind-exp10-gitops"
$namespace = "exp10"
$deployment = "gitops-nginx"

kubectl --context $context get deployment/$deployment -n $namespace | Out-Host

$driftStart = Get-Date
kubectl --context $context scale deployment/$deployment --replicas=1 -n $namespace

$deadline = (Get-Date).AddSeconds(300)
$detectedAt = $null
while ((Get-Date) -lt $deadline) {
    $status = kubectl --context $context get application exp10-gitops-app -n argocd -o json 2>$null | ConvertFrom-Json
    if ($status.status.sync.status -eq "OutOfSync") {
        $detectedAt = Get-Date
        break
    }
    Start-Sleep -Seconds 2
}

$healedDeadline = (Get-Date).AddSeconds(300)
$healedAt = $null
while ((Get-Date) -lt $healedDeadline) {
    kubectl --context $context rollout status deployment/$deployment -n $namespace --timeout=5s *> $null
    $replicas = [int](kubectl --context $context get deployment/$deployment -n $namespace -o jsonpath='{.spec.replicas}')
    $ready = [int](kubectl --context $context get deployment/$deployment -n $namespace -o jsonpath='{.status.readyReplicas}')
    if ($replicas -eq 3 -and $ready -eq 3) {
        $healedAt = Get-Date
        break
    }
    Start-Sleep -Seconds 2
}

if ($detectedAt) {
    [pscustomobject]@{
        DriftStartUtc = $driftStart.ToUniversalTime().ToString("o")
        DetectedAtUtc = $detectedAt.ToUniversalTime().ToString("o")
        DetectionSeconds = [math]::Round(($detectedAt - $driftStart).TotalSeconds, 2)
        HealedAtUtc = $healedAt?.ToUniversalTime().ToString("o")
        CorrectionSeconds = if ($healedAt) { [math]::Round(($healedAt - $driftStart).TotalSeconds, 2) } else { $null }
    } | ConvertTo-Json
} else {
    Write-Error "Argo CD did not detect drift within 300 seconds."
}
