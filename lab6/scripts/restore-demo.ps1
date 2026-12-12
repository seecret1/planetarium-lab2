param(
    [string]$Database = 'lab6_restore_demo',
    [string]$DumpFile = 'lab6.dump'
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true

if ($Database -notmatch '^[A-Za-z_][A-Za-z0-9_]*$') {
    throw 'Имя базы может содержать только латинские буквы, цифры и подчёркивание.'
}

if ($DumpFile -notmatch '^[A-Za-z0-9_.-]+\.dump$') {
    throw 'Имя архива должно быть простым именем файла с расширением .dump.'
}

$labRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$dumpPath = Join-Path (Join-Path $labRoot 'backup') $DumpFile
if (-not (Test-Path -LiteralPath $dumpPath)) {
    throw "Архив не найден: $dumpPath"
}

$containerDumpPath = '/backup/{0}' -f $DumpFile

docker exec planetarium-lab6-db psql -U postgres -d postgres -v ON_ERROR_STOP=1 -c "DROP DATABASE IF EXISTS $Database WITH (FORCE)"
docker exec planetarium-lab6-db psql -U postgres -d postgres -v ON_ERROR_STOP=1 -c "CREATE DATABASE $Database OWNER postgres"
docker exec planetarium-lab6-db pg_restore -U postgres -d $Database --exit-on-error $containerDumpPath
docker exec planetarium-lab6-db psql -U postgres -d $Database -c 'SELECT current_database() AS db, id, name FROM public.lab6_control ORDER BY id'
