# Script PowerShell pour tagger et pousser l'image Docker du backend FastAPI

param(
    [string]$Registry = "docker.io",
    [string]$Username = "",
    [string]$ImageName = "epidemiological-backend",
    [string]$Branch = "fastapi",
    [string]$Version = "latest"
)

Write-Host "Tagging et preparation pour push de l'image Docker..." -ForegroundColor Cyan

# Verifier si Docker est disponible
try {
    docker --version | Out-Null
    Write-Host "[OK] Docker est disponible" -ForegroundColor Green
} catch {
    Write-Host "[ERREUR] Docker n'est pas disponible." -ForegroundColor Red
    exit 1
}

# Verifier si l'image locale existe
$localImage = docker images "${ImageName}:latest" -q
if (-not $localImage) {
    Write-Host "[ERREUR] L'image '${ImageName}:latest' n'existe pas localement." -ForegroundColor Red
    Write-Host "   Veuillez d'abord executer: .\build-docker.ps1" -ForegroundColor Yellow
    exit 1
}

# Determiner le nom complet de l'image
if ($Registry -eq "docker.io") {
    if ($Username) {
        $fullImageName = "${Username}/${ImageName}"
    } else {
        Write-Host "[ATTENTION] Docker Hub necessite un nom d'utilisateur." -ForegroundColor Yellow
        $Username = Read-Host "Entrez votre nom d'utilisateur Docker Hub"
        $fullImageName = "${Username}/${ImageName}"
    }
} else {
    $fullImageName = "${Registry}/${ImageName}"
}

# Tags a creer
$tags = @(
    "${fullImageName}:${Version}",
    "${fullImageName}:${Branch}",
    "${fullImageName}:${Branch}-${Version}",
    "${fullImageName}:$(Get-Date -Format 'yyyyMMdd-HHmmss')"
)

Write-Host ""
Write-Host "Creation des tags pour l'image..." -ForegroundColor Cyan
Write-Host "   Image source: ${ImageName}:latest" -ForegroundColor Gray
Write-Host "   Registry: $Registry" -ForegroundColor Gray
Write-Host "   Image complete: $fullImageName" -ForegroundColor Gray
Write-Host ""

foreach ($tag in $tags) {
    Write-Host "   Tagging: $tag" -ForegroundColor Yellow
    docker tag "${ImageName}:latest" $tag
    if ($LASTEXITCODE -eq 0) {
        Write-Host "   [OK] Tag cree: $tag" -ForegroundColor Green
    } else {
        Write-Host "   [ERREUR] Echec du tagging: $tag" -ForegroundColor Red
        exit 1
    }
}

Write-Host ""
Write-Host "[OK] Tous les tags ont ete crees avec succes!" -ForegroundColor Green
Write-Host ""
Write-Host "Images taggees:" -ForegroundColor Cyan
docker images "${fullImageName}" --format "table {{.Repository}}\t{{.Tag}}\t{{.ID}}\t{{.CreatedAt}}"

Write-Host ""
Write-Host "Pour pousser l'image vers le registre:" -ForegroundColor Cyan
Write-Host "   1. Se connecter au registre:" -ForegroundColor Yellow
if ($Registry -eq "docker.io") {
    Write-Host "      docker login" -ForegroundColor White
} else {
    Write-Host "      docker login $Registry" -ForegroundColor White
}
Write-Host ""
Write-Host "   2. Pousser toutes les images taggees:" -ForegroundColor Yellow
foreach ($tag in $tags) {
    Write-Host "      docker push $tag" -ForegroundColor White
}
Write-Host ""
Write-Host "   Ou pousser uniquement la version latest:" -ForegroundColor Yellow
Write-Host "      docker push ${fullImageName}:${Version}" -ForegroundColor White
Write-Host ""
Write-Host "   Ou pousser uniquement la branche:" -ForegroundColor Yellow
Write-Host "      docker push ${fullImageName}:${Branch}" -ForegroundColor White

