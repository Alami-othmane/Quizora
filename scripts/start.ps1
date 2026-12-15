param([switch]$PrebuiltWeb)

$ErrorActionPreference = 'Stop'
Push-Location (Join-Path $PSScriptRoot '..')
try {
    if (!(Test-Path -LiteralPath '.env')) {
        $bytes = [byte[]]::new(48)
        $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
        try {
            $rng.GetBytes($bytes)
            $jwt = [Convert]::ToBase64String($bytes)
            $rng.GetBytes($bytes)
            $password = [Convert]::ToBase64String($bytes)
        } finally {
            $rng.Dispose()
        }
        @(
            'POSTGRES_DB=quizora'
            'POSTGRES_USER=quizora'
            "POSTGRES_PASSWORD=$password"
            "QUIZORA_JWT_SECRET=$jwt"
            'QUIZORA_WEB_PORT=8080'
            'QUIZORA_ALLOWED_ORIGINS=http://localhost:8080,http://127.0.0.1:8080'
            'QUIZORA_DEMO_PASSWORD='
        ) | Set-Content -LiteralPath '.env' -Encoding ascii
    }
    $composeFiles = @()
    if ($PrebuiltWeb) {
        Push-Location frontend
        try {
            flutter pub get --enforce-lockfile
            if ($LASTEXITCODE -ne 0) { throw "La résolution des dépendances Flutter a échoué ($LASTEXITCODE)." }
            flutter build web --release --no-pub --no-web-resources-cdn
            if ($LASTEXITCODE -ne 0) { throw "La compilation Web a échoué ($LASTEXITCODE)." }
        } finally {
            Pop-Location
        }
        $composeFiles = @('-f', 'compose.yaml', '-f', 'compose.prebuilt.yaml')
    }
    docker compose @composeFiles up --build --wait
    if ($LASTEXITCODE -ne 0) { throw "Docker Compose a échoué ($LASTEXITCODE)." }
    Write-Output 'Quizora est prêt. Utilisez le port Web défini dans .env.'
} finally {
    Pop-Location
}
