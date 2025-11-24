# Script PowerShell pour démarrer les tests rapidement
# Usage: .\start_tests.ps1 [--backend] [--app] [--all]

param(
    [switch]$Backend,
    [switch]$App,
    [switch]$All,
    [switch]$Help
)

function Show-Help {
    Write-Host ""
    Write-Host "🚀 Script de démarrage des tests" -ForegroundColor Green
    Write-Host ""
    Write-Host "Usage:" -ForegroundColor Yellow
    Write-Host "  .\start_tests.ps1 [options]"
    Write-Host ""
    Write-Host "Options:" -ForegroundColor Yellow
    Write-Host "  --backend    Démarrer uniquement le backend API"
    Write-Host "  --app        Démarrer uniquement l'application Flutter"
    Write-Host "  --all        Démarrer le backend ET l'application (2 terminaux)"
    Write-Host "  --help       Afficher cette aide"
    Write-Host ""
    Write-Host "Exemples:" -ForegroundColor Yellow
    Write-Host "  .\start_tests.ps1 --backend    # Démarrer le backend"
    Write-Host "  .\start_tests.ps1 --app        # Démarrer l'app"
    Write-Host "  .\start_tests.ps1 --all        # Démarrer tout"
    Write-Host ""
}

if ($Help) {
    Show-Help
    exit 0
}

# Si aucune option n'est spécifiée, afficher l'aide
if (-not $Backend -and -not $App -and -not $All) {
    Show-Help
    Write-Host ""
    Write-Host "Que voulez-vous faire ?" -ForegroundColor Cyan
    Write-Host "  1) Démarrer le backend API"
    Write-Host "  2) Démarrer l'application Flutter"
    Write-Host "  3) Démarrer les deux (recommandé)"
    Write-Host ""
    $choice = Read-Host "Votre choix (1/2/3)"
    
    switch ($choice) {
        "1" { $Backend = $true }
        "2" { $App = $true }
        "3" { $All = $true }
        default {
            Write-Host "❌ Choix invalide" -ForegroundColor Red
            exit 1
        }
    }
}

# Fonction pour démarrer le backend
function Start-Backend {
    Write-Host ""
    Write-Host "🚀 Démarrage du backend API..." -ForegroundColor Green
    Write-Host ""
    
    $backendPath = "..\..\..\backend\api\Epidemiological-Detection-System-fastapi"
    
    if (-not (Test-Path $backendPath)) {
        Write-Host "❌ Chemin backend introuvable: $backendPath" -ForegroundColor Red
        Write-Host "   Assurez-vous d'exécuter ce script depuis le dossier de l'application" -ForegroundColor Yellow
        exit 1
    }
    
    Push-Location $backendPath
    
    if (Test-Path "start_backend.ps1") {
        Write-Host "✅ Script de démarrage trouvé" -ForegroundColor Green
        & .\start_backend.ps1
    } else {
        Write-Host "⚠️ Script start_backend.ps1 non trouvé, démarrage manuel..." -ForegroundColor Yellow
        Write-Host "   Vérifiez que Python est installé et que vous êtes dans le bon dossier" -ForegroundColor Yellow
    }
    
    Pop-Location
}

# Fonction pour démarrer l'application
function Start-App {
    Write-Host ""
    Write-Host "📱 Démarrage de l'application Flutter..." -ForegroundColor Green
    Write-Host ""
    
    # Vérifier que Flutter est installé
    try {
        $flutterVersion = flutter --version 2>&1 | Select-String "Flutter" | Select-Object -First 1
        Write-Host "✅ Flutter trouvé: $flutterVersion" -ForegroundColor Green
    } catch {
        Write-Host "❌ Flutter n'est pas installé ou n'est pas dans le PATH" -ForegroundColor Red
        exit 1
    }
    
    # Vérifier les appareils
    Write-Host ""
    Write-Host "📱 Appareils disponibles:" -ForegroundColor Cyan
    flutter devices
    
    Write-Host ""
    Write-Host "🚀 Lancement de l'application..." -ForegroundColor Green
    Write-Host "   Appuyez sur 'r' pour hot reload, 'R' pour hot restart, 'q' pour quitter" -ForegroundColor Yellow
    Write-Host ""
    
    flutter run
}

# Exécuter selon les options
if ($All) {
    Write-Host ""
    Write-Host "🎯 Démarrage du backend ET de l'application" -ForegroundColor Green
    Write-Host ""
    Write-Host "Le backend sera démarré dans ce terminal." -ForegroundColor Yellow
    Write-Host "Ouvrez un NOUVEAU terminal et exécutez:" -ForegroundColor Yellow
    Write-Host "  cd mobile_app/flutter_epidemiology_surveillance/epidemiology_surveillance_app" -ForegroundColor Cyan
    Write-Host "  flutter run" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "Appuyez sur une touche pour démarrer le backend..." -ForegroundColor Yellow
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
    
    Start-Backend
} elseif ($Backend) {
    Start-Backend
} elseif ($App) {
    Start-App
}

