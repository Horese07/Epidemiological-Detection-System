from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from api.bracelet import router as bracelet_router
from api.epidemic import router as epidemic_router
from api.notifications import router as notifications_router
from api.admin import router as admin_router
from api.v1 import router as v1_router
from core.database import init_db_pool, test_connection
from services.ml_service import get_ml_predictor

app = FastAPI(
    title="IoT Epidemic Tracker API",
    description="Epidemiological Detection System with QR scanning and contact tracing",
    version="1.0.0"
)

# CORS middleware - Configuration pour permettre les requêtes depuis le navigateur
app.add_middleware(
    CORSMiddleware,
    allow_origins=[
        "http://localhost:*",
        "http://127.0.0.1:*",
        "http://localhost:50000",
        "http://127.0.0.1:50000",
        "*"  # Pour le développement, autoriser toutes les origines
    ],
    allow_credentials=True,
    allow_methods=["GET", "POST", "PUT", "DELETE", "OPTIONS", "PATCH"],
    allow_headers=["*"],
    expose_headers=["*"],
)

# Include routers
app.include_router(bracelet_router)
app.include_router(epidemic_router)
app.include_router(notifications_router)
app.include_router(admin_router)
app.include_router(v1_router)  # API v1 endpoints for backward compatibility


@app.on_event("startup")
async def startup_event():
    """Initialiser la connexion PostgreSQL et le modèle ML au démarrage."""
    print("🔧 Initialisation de la connexion PostgreSQL...")
    if init_db_pool():
        if test_connection():
            print("✅ PostgreSQL connecté avec succès")
        else:
            print("⚠️ PostgreSQL non accessible, utilisation des données JSON")
    else:
        print("⚠️ Impossible d'initialiser PostgreSQL, utilisation des données JSON")

    print("\n🤖 Initialisation du modèle Machine Learning...")
    ml_predictor = get_ml_predictor()
    if ml_predictor.is_loaded:
        print("✅ Modèle ML chargé avec succès - Prêt pour les prédictions de risque")
    else:
        print("⚠️ Modèle ML non disponible - Utilisation du mode fallback")


@app.get("/")
def home():
    return {
        "message": "Epidemic Detection System API",
        "version": "1.0.0",
        "routes": {
            "bracelet_scan": "/api/bracelet/scan",
            "epidemic_report": "/api/epidemic/case/report",
            "alerts": "/api/epidemic/alerts/active",
            "docs": "/docs"
        }
    }
