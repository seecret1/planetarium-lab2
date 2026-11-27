param(
    [ValidateSet('direct', 'pgbouncer')]
    [string]$Route = 'direct',

    [ValidateSet(1, 4, 8)]
    [int]$Clients = 1,

    [int]$Repeats = 3
)

$ErrorActionPreference = 'Stop'
$projectRoot = Resolve-Path (Join-Path $PSScriptRoot '..\..')
$resultDirectory = Join-Path $projectRoot 'results\lab3'
New-Item -ItemType Directory -Force -Path $resultDirectory | Out-Null

$hostName = if ($Route -eq 'direct') { 'localhost' } else { 'pgbouncer' }
$port = if ($Route -eq 'direct') { '5432' } else { '5432' }
$resultRows = @()

for ($repeat = 1; $repeat -le $Repeats; $repeat++) {
    $stopwatch = [System.Diagnostics.Stopwatch]::StartNew()
    $jobs = foreach ($client in 1..$Clients) {
        Start-Job -ArgumentList $hostName, $port, $client -ScriptBlock {
            param($DatabaseHost, $DatabasePort, $ClientNumber)
            $PSNativeCommandUseErrorActionPreference = $false
            docker exec `
                -e PGPASSWORD=planetarium_pass `
                planetarium-postgres-lab2 `
                psql `
                -h $DatabaseHost `
                -p $DatabasePort `
                -U planetarium_owner `
                -d planetarium_lab3 `
                -v ON_ERROR_STOP=1 `
                -Atc "SELECT pg_backend_pid(), pg_sleep(10), $ClientNumber;" 2>&1
        }
    }

    $jobs | Wait-Job | Out-Null
    $outputs = $jobs | Receive-Job
    $jobs | Remove-Job
    $stopwatch.Stop()

    $resultRows += [pscustomobject]@{
        route = $Route
        clients = $Clients
        repeat = $repeat
        elapsed_seconds = [Math]::Round($stopwatch.Elapsed.TotalSeconds, 3)
        backend_results = ($outputs -join '; ')
    }
}

$timestamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$resultPath = Join-Path $resultDirectory "connections-$Route-$Clients-$timestamp.csv"
$resultRows | Export-Csv -NoTypeInformation -Encoding UTF8 -Path $resultPath
$resultRows | Format-Table -AutoSize
Write-Host "Результат сохранён: $resultPath"

