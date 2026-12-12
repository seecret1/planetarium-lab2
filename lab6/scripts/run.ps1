$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true

$labRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$composeFile = Join-Path $labRoot 'docker-compose.yml'
$backupDir = Join-Path $labRoot 'backup'

New-Item -ItemType Directory -Path $backupDir -Force | Out-Null
docker compose -f $composeFile config --quiet
docker compose -f $composeFile up -d --wait

# dblink используется только для контролируемого переноса одной восстановленной строки.
docker exec planetarium-lab6-db psql -U postgres -d planetarium_lab6 -v ON_ERROR_STOP=1 -c 'CREATE EXTENSION IF NOT EXISTS dblink'
docker exec planetarium-lab6-db /bin/bash /scripts/workflow.sh

Write-Host ''
Write-Host 'Лабораторная работа 6 выполнена.'
Write-Host 'Рабочая база: localhost:5460 / planetarium_lab6.'
Write-Host 'Восстановленная база: localhost:5460 / lab6_restore.'
Write-Host 'Архив: lab6/backup/lab6.dump.'
docker exec planetarium-lab6-db psql -U postgres -d planetarium_lab6 -c 'SELECT current_database() AS db, id, name FROM public.lab6_control ORDER BY id'
docker exec planetarium-lab6-db psql -U postgres -d lab6_restore -c 'SELECT current_database() AS db, id, name FROM public.lab6_control ORDER BY id'
