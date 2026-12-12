param(
    [string]$Database = 'planetarium_lab6',
    [string]$Table = 'public.lab6_control',
    [string]$OutputFile = 'lab6.dump'
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true

if ($Database -notmatch '^[A-Za-z_][A-Za-z0-9_]*$') {
    throw 'Имя базы может содержать только латинские буквы, цифры и подчёркивание.'
}

if ($Table -notmatch '^[A-Za-z_][A-Za-z0-9_]*\.[A-Za-z_][A-Za-z0-9_]*$') {
    throw 'Таблица должна быть указана в формате schema.table.'
}

if ($OutputFile -notmatch '^[A-Za-z0-9_.-]+\.dump$') {
    throw 'Имя архива должно быть простым именем файла с расширением .dump.'
}

$labRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$composeFile = Join-Path $labRoot 'docker-compose.yml'
$backupDir = Join-Path $labRoot 'backup'
$dumpPath = Join-Path $backupDir $OutputFile
$temporaryName = 'lab6.{0}.tmp' -f [guid]::NewGuid().ToString('N')
$temporaryPath = Join-Path $backupDir $temporaryName
$containerTemporaryPath = '/backup/{0}' -f $temporaryName

New-Item -ItemType Directory -Path $backupDir -Force | Out-Null
docker compose -f $composeFile config --quiet
docker compose -f $composeFile up -d --wait

$tableExists = docker exec planetarium-lab6-db psql `
    --username postgres `
    --dbname $Database `
    --tuples-only `
    --no-align `
    --command "SELECT to_regclass('$Table') IS NOT NULL"

if ($tableExists.Trim() -ne 't') {
    throw "Таблица $Table не найдена в базе $Database."
}

try {
    docker exec planetarium-lab6-db pg_dump `
        --username postgres `
        --dbname $Database `
        --format custom `
        --table $Table `
        --file $containerTemporaryPath

    # Проверяем временный архив до замены предыдущей рабочей копии.
    docker exec planetarium-lab6-db pg_restore `
        --list `
        $containerTemporaryPath | Out-Null

    Move-Item -LiteralPath $temporaryPath -Destination $dumpPath -Force
}
finally {
    if (Test-Path -LiteralPath $temporaryPath) {
        Remove-Item -LiteralPath $temporaryPath -Force
    }
}

$dump = Get-Item -LiteralPath $dumpPath
$hash = Get-FileHash -Algorithm SHA256 -LiteralPath $dumpPath

Write-Host ''
Write-Host 'Резервная копия успешно создана и проверена.'
Write-Host "База: $Database"
Write-Host "Таблица: $Table"
Write-Host "Файл: $($dump.FullName)"
Write-Host "Размер: $($dump.Length) байт"
Write-Host "SHA-256: $($hash.Hash)"

