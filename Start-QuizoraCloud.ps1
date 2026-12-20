# Windows PowerShell 5.1+. Save beside Quizora's backend folder.
# Example: .\Start-QuizoraCloud.ps1
# For a provider-specific CA: .\Start-QuizoraCloud.ps1 -CaFile 'C:\path\provider-ca.pem'
[CmdletBinding()]
param([string]$CaFile)

$ErrorActionPreference = 'Stop'
$backend = Join-Path $PSScriptRoot 'backend'
if (!(Test-Path -LiteralPath (Join-Path $backend 'mvnw.cmd') -PathType Leaf)) {
    throw 'Save this script in the Quizora folder, beside the backend folder.'
}

# Accept only the usual PostgreSQL connection URI and known parameters.
# Keep user info out of JDBC URLs and Maven arguments.
$secret = Read-Host 'Paste the PostgreSQL URI (hidden) and press Enter' -AsSecureString
try {
    $raw = [System.Net.NetworkCredential]::new('', $secret).Password.Trim()
    $db = $null
    if (![Uri]::TryCreate($raw, [UriKind]::Absolute, [ref]$db) -or
        $db.Scheme -notin @('postgresql','postgres') -or !$db.Host -or
        $db.Fragment -or $db.AbsolutePath -notmatch '^/[^/]+$' -or
        $db.UserInfo -notmatch '^[^:]+:.+$' -or $raw -match '[\s\\]' -or
        $raw -match '%(?![0-9a-fA-F]{2})' -or $db.Port -eq 0) {
        throw 'Expected postgresql://USER:PASSWORD@HOST:PORT/DATABASE. Use the URL-encoded URI from your provider.'
    }
    $login = $db.UserInfo -split ':', 2
    $username = [Uri]::UnescapeDataString($login[0])
    $password = [Uri]::UnescapeDataString($login[1])
    $options = @('sslmode=verify-full')
    if ($CaFile) {
        $ca = Get-Item -LiteralPath $CaFile
        if ($ca.PSIsContainer) { throw 'Specify a CA certificate file.' }
        $options += 'sslrootcert=' + [Uri]::EscapeDataString($ca.FullName)
    } else {
        $options += 'sslfactory=org.postgresql.ssl.DefaultJavaSSLFactory'
    }
    foreach ($part in ($db.Query.TrimStart('?') -split '&')) {
        if (!$part -or $part -match '^sslmode=(require|verify-ca|verify-full|prefer)$' -or $part -eq 'ssl=true') { continue }
        if ($part -match '^channel_?binding=(require|prefer|disable)$') {
            $options += 'channelBinding=' + $Matches[1].ToLowerInvariant()
        } elseif ($part -match '^connect_timeout=([0-9]+)$') {
            $options += 'connectTimeout=' + $Matches[1]
        } else {
            throw 'Unsupported connection parameter. Use a direct PostgreSQL URI. Share only parameter names when asking for help.'
        }
    }
    $jdbc = 'jdbc:postgresql://' + $db.Authority + $db.AbsolutePath + '?' + ($options -join '&')
} finally {
    $secret.Dispose()
    $raw = $login = $db = $null
}

$settings = @{
    SPRING_DATASOURCE_URL = $jdbc
    SPRING_DATASOURCE_USERNAME = $username
    SPRING_DATASOURCE_PASSWORD = $password
    QUIZORA_DEMO_PASSWORD = $null
}
if ([string]::IsNullOrWhiteSpace($env:QUIZORA_JWT_SECRET)) {
    $random = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    $key = [byte[]]::new(48)
    try { $random.GetBytes($key) } finally { $random.Dispose() }
    $settings['QUIZORA_JWT_SECRET'] = [Convert]::ToBase64String($key)
    Write-Host 'Using a temporary JWT key. Sign in again after restarting the backend.'
} elseif ([Text.Encoding]::UTF8.GetByteCount($env:QUIZORA_JWT_SECRET) -lt 32) {
    throw 'QUIZORA_JWT_SECRET must contain at least 32 UTF-8 bytes.'
}

# Restore the caller's environment when the backend stops.
$previous = @{}
Push-Location -LiteralPath $backend
try {
    foreach ($name in $settings.Keys) {
        $previous[$name] = [Environment]::GetEnvironmentVariable($name, 'Process')
        [Environment]::SetEnvironmentVariable($name, $settings[$name], 'Process')
    }
    Write-Host 'Starting Quizora with cloud PostgreSQL. Flyway will apply pending migrations.'
    & .\mvnw.cmd spring-boot:run
    if ($LASTEXITCODE -ne 0) { throw 'Backend exited with an error. See the Spring Boot log above.' }
} finally {
    foreach ($name in $previous.Keys) {
        [Environment]::SetEnvironmentVariable($name, $previous[$name], 'Process')
    }
    Pop-Location
}
