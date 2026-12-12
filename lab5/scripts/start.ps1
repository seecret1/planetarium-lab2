$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true

$labRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$composeFile = Join-Path $labRoot 'docker-compose.yml'
$certDir = Join-Path $labRoot 'certs'

New-Item -ItemType Directory -Path $certDir -Force | Out-Null
docker compose -f $composeFile config --quiet
docker compose -f $composeFile up -d --wait
docker cp 'planetarium-lab5-db:/certs/ca.crt' (Join-Path $certDir 'ca.crt')

Write-Host ''
Write-Host 'Лабораторная работа 5 запущена.'
Write-Host 'PostgreSQL: localhost:5450, database=planetarium_lab5.'
Write-Host 'Корневой сертификат клиента: lab5/certs/ca.crt.'
docker compose -f $composeFile ps
