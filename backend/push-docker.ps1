# Script PowerShell pour pousser l'image Docker vers le registre

param(
    [string]$Registry = "docker.io",
    [string]$Username = "anir01",
    [string]$ImageName = "epidemiological-backend",
    [string]$Tag = "fastapi",
    [switch]$AllTags = $false
)

Write-Host "Push de l'image Docker vers le registre..." -ForegroundColor Cyan

# Verifier si Docker est disponible
try {
    docker --version | Out-Null
    Write-Host "[OK] Docker est disponible" -ForegroundColor Green
} catch {
    Write-Host "[ERREUR] Docker n'est pas disponible." -ForegroundColor Red
    exit 1
}

# Determiner le nom complet de l'image
if ($Registry -eq "docker.io") {
    $fullImageName = "${Username}/${ImageName}"
} else {
    $fullImageName = "${Registry}/${ImageName}"
}

# Verifier si l'utilisateur est connecte
Write-Host "Verification de la connexion au registre..." -ForegroundColor Yellow
$loginCheck = docker info 2>&1 | Select-String -Pattern "Username"
if (-not $loginCheck) {
    Write-Host "[ATTENTION] Vous n'etes pas connecte au registre Docker." -ForegroundColor Yellow
    Write-Host "Connexion au registre..." -ForegroundColor Cyan
    if ($Registry -eq "docker.io") {
        docker login
    } else {
        docker login $Registry
    }
    
    if ($LASTEXITCODE -ne 0) {
        Write-Host "[ERREUR] Echec de la connexion au registre." -ForegroundColor Red
        exit 1
    }
}

# Pousser l'image
if ($AllTags) {
    Write-Host "Push de toutes les images taggees..." -ForegroundColor Cyan
    $tags = docker images "${fullImageName}" --format "{{.Tag}}"
    foreach ($t in $tags) {
        Write-Host "   Push: ${fullImageName}:${t}" -ForegroundColor Yellow
        docker push "${fullImageName}:${t}"
        if ($LASTEXITCODE -eq 0) {
            Write-Host "   [OK] Image poussee: ${fullImageName}:${t}" -ForegroundColor Green
        } else {
            Write-Host "   [ERREUR] Echec du push: ${fullImageName}:${t}" -ForegroundColor Red
            exit 1
        }
    }
} else {
    Write-Host "Push de l'image: ${fullImageName}:${Tag}" -ForegroundColor Cyan
    docker push "${fullImageName}:${Tag}"
    
    if ($LASTEXITCODE -eq 0) {
        Write-Host "[OK] Image poussee avec succes: ${fullImageName}:${Tag}" -ForegroundColor Green
        Write-Host ""
        Write-Host "L'image est maintenant disponible sur:" -ForegroundColor Cyan
        if ($Registry -eq "docker.io") {
            Write-Host "   https://hub.docker.com/r/${Username}/${ImageName}" -ForegroundColor Yellow
        } else {
            Write-Host "   ${Registry}/${ImageName}" -ForegroundColor Yellow
        }
    } else {
        Write-Host "[ERREUR] Echec du push de l'image" -ForegroundColor Red
        exit 1
    }
}

