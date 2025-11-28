# Script PowerShell pour construire l'image Docker du backend FastAPI

Write-Host "Construction de l'image Docker du backend FastAPI..." -ForegroundColor Cyan

# Verifier si Docker est disponible
try {
    docker --version | Out-Null
    Write-Host "[OK] Docker est disponible" -ForegroundColor Green
} catch {
    Write-Host "[ERREUR] Docker n'est pas disponible. Veuillez demarrer Docker Desktop." -ForegroundColor Red
    exit 1
}

# Nettoyer les anciennes images
Write-Host "Nettoyage des anciennes images..." -ForegroundColor Yellow
docker rmi epidemiological-backend:latest -f 2>$null
docker rmi iot_backend -f 2>$null
docker system prune -f

# Construire la nouvelle image
Write-Host "Construction de l'image..." -ForegroundColor Cyan
$projectRoot = Split-Path -Parent $PSScriptRoot
$contextPath = $projectRoot
$dockerfilePath = Join-Path $projectRoot "infra\docker\backend\Dockerfile"

Write-Host "   Contexte: $contextPath" -ForegroundColor Gray
Write-Host "   Dockerfile: $dockerfilePath" -ForegroundColor Gray

docker build `
    -f $dockerfilePath `
    -t epidemiological-backend:latest `
    -t epidemiological-backend:$(Get-Date -Format "yyyyMMdd-HHmmss") `
    $contextPath

if ($LASTEXITCODE -eq 0) {
    Write-Host "[OK] Image construite avec succes!" -ForegroundColor Green
    Write-Host ""
    Write-Host "Pour tester l'image localement:" -ForegroundColor Cyan
    Write-Host "   docker run -d -p 8000:8000 --name test-backend epidemiological-backend:latest" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "Pour voir les logs:" -ForegroundColor Cyan
    Write-Host "   docker logs -f test-backend" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "Pour arreter le conteneur:" -ForegroundColor Cyan
    Write-Host "   docker stop test-backend" -ForegroundColor Yellow
    Write-Host "   docker rm test-backend" -ForegroundColor Yellow
} else {
    Write-Host "[ERREUR] Erreur lors de la construction de l'image" -ForegroundColor Red
    exit 1
}
