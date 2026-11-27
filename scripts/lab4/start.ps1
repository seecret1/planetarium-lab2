$ErrorActionPreference = 'Stop'

$composeFile = Join-Path $PSScriptRoot '..\..\lab4\docker-compose.yml'
$composeFile = [System.IO.Path]::GetFullPath($composeFile)

docker compose -f $composeFile config --quiet
docker compose -f $composeFile up -d --wait

Write-Host ''
Write-Host 'Лабораторная работа 4 запущена.'
docker compose -f $composeFile ps
Write-Host ''
Write-Host 'Подключения: C=localhost:5440, A=5441, B=5442, A_replica=5443.'
