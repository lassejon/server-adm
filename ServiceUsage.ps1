param(
    [int]$Top
)

<#
Øvelse 3 – Del 1 (PowerShell / Windows)

1. Henter kørende services
2. Knytter til proces via WMI (Win32_Service)
3. Indsamler ServiceName, CPU, Memory (MB), PID
4. Sorterer efter CPU-forbrug
5. Gemmer resultat i logfil med tidsstempel
6. (Bonus) -Top N
7–10. Brug af Get-Service, Get-Process, Get-WmiObject, Sort-Object, Select-Object
#>

# 1+2. Hent alle kørende services via WMI (Win32_Service)
$wmiServices = Get-WmiObject Win32_Service |
    Where-Object { $_.State -eq 'Running' -and $_.ProcessId -ne 0 }

$result = foreach ($svc in $wmiServices) {

    # 2. Kobl til proces via ProcessId
    $proc = Get-Process -Id $svc.ProcessId -ErrorAction SilentlyContinue
    if (-not $proc) { continue }

    # Brug Get-Service til fx at få status (for at opfylde øvelsens krav)
    $svcCtrl = Get-Service -Name $svc.Name -ErrorAction SilentlyContinue

    # 3. Indsaml info i et objekt
    [PSCustomObject]@{
        ServiceName = $svc.Name
        DisplayName = $svc.DisplayName
        Status      = $svcCtrl.Status
        CPU         = $proc.CPU
        MemoryMB    = [math]::Round($proc.WorkingSet64 / 1MB, 2)
        PID         = $proc.Id
    }
}

# 4. Sortér efter mest ressourcekrævende (CPU)
$result = $result |
    Sort-Object -Property CPU -Descending

if ($Top -gt 0) {
    $result = $result | Select-Object -First $Top
}

# 5. Gem i logfil med tidsstempel
$timestamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$logPath   = "ServiceUsage_$timestamp.log"

$result | Out-File -FilePath $logPath -Encoding UTF8

# 10. Vis i en pæn tabel i konsollen
$result | Format-Table ServiceName, Status, CPU, MemoryMB, PID -AutoSize

Write-Host "Resultat gemt i: $logPath"
