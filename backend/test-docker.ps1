# Script PowerShell pour tester l'image Docker du backend FastAPI localement

Write-Host "Test de l'image Docker du backend FastAPI..." -ForegroundColor Cyan

# Verifier si Docker est disponible
try {
    docker --version | Out-Null
    Write-Host "[OK] Docker est disponible" -ForegroundColor Green
} catch {
    Write-Host "[ERREUR] Docker n'est pas disponible. Veuillez demarrer Docker Desktop." -ForegroundColor Red
    exit 1
}

# Arreter et supprimer le conteneur de test s'il existe
Write-Host "Nettoyage des anciens conteneurs de test..." -ForegroundColor Yellow
docker stop test-backend 2>$null
docker rm test-backend 2>$null

# Verifier si l'image existe
$imageExists = docker images epidemiological-backend:latest -q
if (-not $imageExists) {
    Write-Host "[ERREUR] L'image 'epidemiological-backend:latest' n'existe pas." -ForegroundColor Red
    Write-Host "   Veuillez d'abord executer: .\build-docker.ps1" -ForegroundColor Yellow
    exit 1
}

# Demarrer le conteneur de test
Write-Host "Demarrage du conteneur de test..." -ForegroundColor Cyan
Write-Host "   Port: 8000" -ForegroundColor Gray
Write-Host "   Image: epidemiological-backend:latest" -ForegroundColor Gray
Write-Host ""

docker run -d `
    --name test-backend `
    -p 8000:8000 `
    -e DATABASE_URL="postgresql://iotuser:iotpass@host.docker.internal:5432/iotdb" `
    epidemiological-backend:latest

if ($LASTEXITCODE -eq 0) {
    Write-Host "[OK] Conteneur demarre avec succes!" -ForegroundColor Green
    Write-Host ""
    Write-Host "Attente du demarrage de l'application (5 secondes)..." -ForegroundColor Yellow
    Start-Sleep -Seconds 5
    
    Write-Host ""
    Write-Host "Verification de l'etat du conteneur:" -ForegroundColor Cyan
    docker ps --filter "name=test-backend" --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
    
    Write-Host ""
    Write-Host "Test de l'endpoint de sante:" -ForegroundColor Cyan
    try {
        $response = Invoke-WebRequest -Uri "http://localhost:8000/" -UseBasicParsing -TimeoutSec 5
        Write-Host "[OK] API repond: $($response.StatusCode)" -ForegroundColor Green
        Write-Host "   Reponse: $($response.Content)" -ForegroundColor Gray
    } catch {
        Write-Host "[ATTENTION] L'API ne repond pas encore. Verifiez les logs:" -ForegroundColor Yellow
        Write-Host "   docker logs test-backend" -ForegroundColor Gray
    }
    
    Write-Host ""
    Write-Host "Commandes utiles:" -ForegroundColor Cyan
    Write-Host "   Voir les logs:        docker logs -f test-backend" -ForegroundColor Yellow
    Write-Host "   Arreter le conteneur: docker stop test-backend" -ForegroundColor Yellow
    Write-Host "   Supprimer le conteneur: docker rm test-backend" -ForegroundColor Yellow
    Write-Host "   Acceder a l'API:      http://localhost:8000" -ForegroundColor Yellow
    Write-Host "   Documentation API:    http://localhost:8000/docs" -ForegroundColor Yellow
} else {
    Write-Host "[ERREUR] Erreur lors du demarrage du conteneur" -ForegroundColor Red
    Write-Host "   Verifiez les logs: docker logs test-backend" -ForegroundColor Yellow
    exit 1
}
