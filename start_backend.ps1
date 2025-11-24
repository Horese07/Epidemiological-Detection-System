# Script PowerShell pour demarrer le backend API en mode developpement
# Usage: .\start_backend.ps1

$ErrorActionPreference = "Stop"

Write-Host "[INFO] Demarrage du backend API..." -ForegroundColor Green
Write-Host ""

# Verifier si Python est installe
try {
    $pythonVersion = python --version 2>&1
    Write-Host "[OK] Python trouve: $pythonVersion" -ForegroundColor Green
} catch {
    Write-Host "[ERREUR] Python n'est pas installe ou n'est pas dans le PATH" -ForegroundColor Red
    exit 1
}

# Verifier si l'environnement virtuel existe
if (Test-Path "venv") {
    Write-Host "[OK] Environnement virtuel trouve" -ForegroundColor Green
    
    # Activer l'environnement virtuel
    Write-Host "[INFO] Activation de l'environnement virtuel..." -ForegroundColor Yellow
    
    if (Test-Path "venv\Scripts\Activate.ps1") {
        & .\venv\Scripts\Activate.ps1
    } else {
        Write-Host "[ERREUR] Le script d'activation n'existe pas" -ForegroundColor Red
        exit 1
    }
    
    # Verifier si les dependances sont installees
    Write-Host "[INFO] Verification des dependances..." -ForegroundColor Yellow
    $deps = & .\venv\Scripts\pip.exe list 2>&1 | Select-String -Pattern "fastapi|uvicorn|pycryptodome"
    if (-not $deps) {
        Write-Host "[INFO] Installation des dependances..." -ForegroundColor Yellow
        & .\venv\Scripts\pip.exe install -r requirements.txt
    } else {
        Write-Host "[OK] Dependances deja installees" -ForegroundColor Green
        # Verifier que python-jose est installe
        $jose = & .\venv\Scripts\pip.exe list 2>&1 | Select-String -Pattern "python-jose"
        if (-not $jose) {
            Write-Host "[INFO] Installation de python-jose..." -ForegroundColor Yellow
            & .\venv\Scripts\pip.exe install "python-jose[cryptography]"
        }
        # Verifier que pycryptodome est installe
        $crypto = & .\venv\Scripts\pip.exe list 2>&1 | Select-String -Pattern "pycryptodome"
        if (-not $crypto) {
            Write-Host "[INFO] Installation de pycryptodome..." -ForegroundColor Yellow
            & .\venv\Scripts\pip.exe install pycryptodome
        }
    }
} else {
    Write-Host "[INFO] Creation de l'environnement virtuel..." -ForegroundColor Yellow
    python -m venv venv
    
    if (Test-Path "venv\Scripts\Activate.ps1") {
        & .\venv\Scripts\Activate.ps1
    } else {
        Write-Host "[ERREUR] Erreur lors de la creation de l'environnement virtuel" -ForegroundColor Red
        exit 1
    }
    
    Write-Host "[INFO] Installation des dependances..." -ForegroundColor Yellow
    & .\venv\Scripts\pip.exe install -r requirements.txt
}

Write-Host ""
Write-Host "[INFO] Demarrage du serveur FastAPI sur http://localhost:8000" -ForegroundColor Cyan
Write-Host "[INFO] Documentation Swagger disponible sur http://localhost:8000/docs" -ForegroundColor Cyan
Write-Host ""
Write-Host "[INFO] Appuyez sur Ctrl+C pour arreter le serveur" -ForegroundColor Yellow
Write-Host ""

# Demarrer le serveur
try {
    # Utiliser Python de l'environnement virtuel si disponible
    if (Test-Path "venv\Scripts\python.exe") {
        & .\venv\Scripts\python.exe -m uvicorn main:app --reload --host 0.0.0.0 --port 8000
    } else {
        python -m uvicorn main:app --reload --host 0.0.0.0 --port 8000
    }
} catch {
    Write-Host "[ERREUR] Erreur lors du demarrage du serveur: $_" -ForegroundColor Red
    exit 1
}

