# Run this script from Quizora's root in the same PowerShell session as Maven.
# The default host port is 5433. PostgreSQL still uses 5432 inside Docker.
[CmdletBinding()]
param([ValidateRange(1024,65535)][int]$Port = 5433)

$ErrorActionPreference = 'Stop'
if (!(Test-Path -LiteralPath './compose.yaml') -or !(Test-Path -LiteralPath './backend/pom.xml')) {
    throw 'Open PowerShell in the Quizora folder containing compose.yaml and backend, then run this script.'
}
if (!(Get-Command docker -ErrorAction SilentlyContinue)) { throw 'Install Docker Desktop and reopen PowerShell.' }
docker info --format '{{.ServerVersion}}' | Out-Null
if ($LASTEXITCODE -ne 0) { throw 'Start Docker Desktop and wait until the engine is ready.' }

# Use the same environment file and named volume as the repository launcher.
# Never replace an existing .env or reset a database password.
if (!(Test-Path -LiteralPath '.env')) {
    $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    $bytes = [byte[]]::new(48)
    try {
        $rng.GetBytes($bytes)
        $dbPassword = [Convert]::ToBase64String($bytes)
        $rng.GetBytes($bytes)
        $jwtSecret = [Convert]::ToBase64String($bytes)
    } finally { $rng.Dispose() }
    @(
        'POSTGRES_DB=quizora'
        'POSTGRES_USER=quizora'
        "POSTGRES_PASSWORD=$dbPassword"
        "QUIZORA_JWT_SECRET=$jwtSecret"
        'QUIZORA_WEB_PORT=8080'
        'QUIZORA_ALLOWED_ORIGINS=http://localhost:8080,http://127.0.0.1:8080'
        'QUIZORA_DEMO_PASSWORD='
    ) | Out-File -FilePath '.env' -Encoding ascii -NoClobber
    Write-Host 'Created a private .env for local use. Keep this file out of Git.'
}

# Let Compose interpret the .env values. Do not print the resolved secrets.
$configText = docker compose -f compose.yaml config --format json
if ($LASTEXITCODE -ne 0) { throw 'Check POSTGRES_PASSWORD and QUIZORA_JWT_SECRET in .env. Keep existing database credentials.' }
$config = ($configText -join "`n") | ConvertFrom-Json
$db = $config.services.db.environment
$api = $config.services.api.environment
if ([Text.Encoding]::UTF8.GetByteCount([string]$api.QUIZORA_JWT_SECRET) -lt 32) {
    throw 'QUIZORA_JWT_SECRET in .env must contain at least 32 bytes.'
}

# Pass a temporary override on stdin. No tracked Compose file is edited.
$override = @"
services:
  db:
    ports:
      - "127.0.0.1:${Port}:5432"
"@
$override | docker compose -f compose.yaml -f - up -d --no-build --no-deps --wait db
if ($LASTEXITCODE -ne 0) { throw 'PostgreSQL failed to start. Check docker compose logs db and whether the host port is free.' }

# Check actual password authentication using TCP inside the database container.
$probe = 'PGPASSWORD="$POSTGRES_PASSWORD" psql -w -h 127.0.0.1 -U "$POSTGRES_USER" -d "$POSTGRES_DB" -Atc "select current_database(), current_user"'
$probe | docker compose -f compose.yaml exec -T db sh
if ($LASTEXITCODE -ne 0) { throw 'Login failed. If the volume already exists, use its original credentials in .env.' }

# Environment changes live in the current PowerShell process and its children.
$env:SPRING_DATASOURCE_URL = "jdbc:postgresql://127.0.0.1:${Port}/$($db.POSTGRES_DB)"
$env:SPRING_DATASOURCE_USERNAME = $db.POSTGRES_USER
$env:SPRING_DATASOURCE_PASSWORD = $db.POSTGRES_PASSWORD
$env:QUIZORA_JWT_SECRET = $api.QUIZORA_JWT_SECRET
$env:QUIZORA_ALLOWED_ORIGINS = 'http://localhost:3000,http://127.0.0.1:3000'
$env:QUIZORA_DEMO_PASSWORD = $api.QUIZORA_DEMO_PASSWORD
Write-Host "Database ready at 127.0.0.1:$Port. Spring variables are set in this terminal."
Write-Host 'To start Spring Boot here, run:'
Write-Host 'Set-Location backend'
Write-Host '.\mvnw.cmd spring-boot:run'