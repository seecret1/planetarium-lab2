$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true

$labRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$composeFile = Join-Path $labRoot 'docker-compose.yml'

docker compose -f $composeFile down --volumes --remove-orphans
Write-Host 'Удалены только контейнеры и тома проекта planetarium-lab5.'
