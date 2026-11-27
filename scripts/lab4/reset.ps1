$ErrorActionPreference = 'Stop'

$composeFile = Join-Path $PSScriptRoot '..\..\lab4\docker-compose.yml'
$composeFile = [System.IO.Path]::GetFullPath($composeFile)
$expectedProjectName = 'planetarium-lab4'

$resolved = Resolve-Path $composeFile
if (-not $resolved.Path.EndsWith('lab4\docker-compose.yml')) {
    throw "Отказ от сброса: неожиданный Compose-файл $($resolved.Path)"
}

Write-Host "Удаляются только контейнеры и именованные тома проекта $expectedProjectName."
docker compose -f $resolved.Path down --volumes --remove-orphans
docker compose -f $resolved.Path up -d --wait
docker compose -f $resolved.Path ps
