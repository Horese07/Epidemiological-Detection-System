# Dockerfile pour le backend FastAPI
FROM python:3.11-slim

# Définir le répertoire de travail
WORKDIR /app

# Installer les dépendances système nécessaires
RUN apt-get update && apt-get install -y \
    gcc \
    postgresql-client \
    && rm -rf /var/lib/apt/lists/*

# Copier le fichier requirements.txt
COPY backend/api/Epidemiological-Detection-System-fastapi/requirements.txt /app/requirements.txt

# Installer les dépendances Python
RUN pip install --no-cache-dir -r requirements.txt

# Copier le code de l'application
COPY backend/api/Epidemiological-Detection-System-fastapi/ /app/

# Créer le répertoire pour les QR codes s'il n'existe pas
RUN mkdir -p /app/qr_codes

# Variables d'environnement par défaut
ENV PYTHONUNBUFFERED=1
ENV DATABASE_URL=postgresql://iotuser:iotpass@postgres:5432/iotdb
ENV PORT=8000

# Exposer le port
EXPOSE 8000

# Commande pour démarrer l'application
CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000"]

