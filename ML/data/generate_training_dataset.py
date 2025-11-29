# generate_training_dataset.py
# Dataset d'entraînement fidèle au projet Master Agadir 2025
# Fonctionne SANS pyarrow → sauvegarde en CSV uniquement

import pandas as pd
import numpy as np
import hashlib
import random
from datetime import datetime, timedelta
from tqdm import tqdm

# ===================================================================
# PARAMÈTRES DU PROJET (comme dans le mémoire)
# ===================================================================
N_PERSONS = 1200
N_DAYS = 7
ZONES = ["Stade Principal", "Village Olympique", "Zone VIP", "Entrée Nord", "Food Court", "Tribune A", "Tribune B"]
PATHOGENS = ["SARS-CoV-2", "Influenza", "Measles", "Tuberculosis"]
Q_VALUES = {"SARS-CoV-2": 35, "Influenza": 18, "Measles": 320, "Tuberculosis": 12}

def generate_uuid_hash(person_id: int, seed: int = 42):
    """UUID anonyme comme dans le projet (from_hash / to_hash)"""
    random.seed(person_id + seed)
    return hashlib.sha256(f"bracelet_{person_id}_{random.randint(0, 10**9)}".encode()).hexdigest()

# ===================================================================
# FONCTION WELLS-RILEY (exactement comme dans le rapport)
# ===================================================================
def wells_riley_risk(q, duration_min, distance_m, co2_ppm, humidity):
    t = duration_min / 60.0
    dist_factor = max(0.1, 1.0 / (distance_m ** 1.8))
    vent_factor = max(0.3, 800.0 / co2_ppm)
    hum_factor = 1.6 if humidity < 40 else 1.0
    p_breathing = 0.5
    Q_room = 8.0
    risk = 1 - np.exp(-q * dist_factor * vent_factor * hum_factor * p_breathing * t / Q_room)
    return min(0.999, risk)

# ===================================================================
# GÉNÉRATION DU DATASET
# ===================================================================
print("Génération du dataset d'entraînement (1200 personnes, 7 jours)...")

records = []

# Création des hashs anonymes
person_hashes = [generate_uuid_hash(i) for i in range(N_PERSONS)]

# Simulation d'un seul cas index par jour
for day in tqdm(range(N_DAYS), desc="Jours"):
    index_case_id = random.randint(0, N_PERSONS-1)
    index_hash = person_hashes[index_case_id]
    pathogen = random.choice(PATHOGENS)

    n_contacts_today = random.randint(200, 500)

    for _ in range(n_contacts_today):
        a_id = random.randint(0, N_PERSONS-1)
        b_id = random.randint(0, N_PERSONS-1)
        if a_id == b_id:
            continue

        from_hash = person_hashes[a_id]
        to_hash = person_hashes[b_id]

        distance_avg = round(random.uniform(0.5, 4.5), 2)
        distance_min = round(distance_avg - random.uniform(0.1, 0.8), 2)
        distance_max = round(distance_avg + random.uniform(0.1, 0.8), 2)
        duration_total = random.randint(120, 1800)
        frequency = random.randint(1, 15)
        duration_avg = duration_total / frequency

        co2_avg = round(random.uniform(380, 1800), 1)
        temperature_avg = round(random.uniform(18, 34), 1)
        humidity_avg = round(random.uniform(25, 85), 1)
        zone = random.choice(ZONES)

        true_risk = 0.0
        risk_level = "Très faible"
        is_positive_contact = False

        if a_id == index_case_id or b_id == index_case_id:
            true_risk = wells_riley_risk(
                Q_VALUES[pathogen],
                duration_total / 60.0,
                distance_avg,
                co2_avg,
                humidity_avg
            )
            is_positive_contact = True

            if true_risk > 0.5:
                risk_level = "Élevé"
            elif true_risk > 0.2:
                risk_level = "Modéré"
            elif true_risk > 0.05:
                risk_level = "Faible"
            else:
                risk_level = "Très faible"

        start_ts = datetime(2025, 7, 15 + day, 8, 0) + timedelta(minutes=random.randint(0, 12*60))
        end_ts = start_ts + timedelta(seconds=duration_total)

        record = {
            "from_hash": from_hash,
            "to_hash": to_hash,
            "distance_avg": distance_avg,
            "distance_min": max(0.3, distance_min),
            "distance_max": distance_max,
            "duration_total": duration_total,
            "duration_avg": round(duration_avg, 1),
            "co2_avg": co2_avg,
            "temperature_avg": temperature_avg,
            "humidity_avg": humidity_avg,
            "frequency": frequency,
            "zone": zone,
            "timestamp_start": start_ts.isoformat(),
            "timestamp_end": end_ts.isoformat(),
            "risk_score": round(true_risk, 5),
            "risk_level": risk_level,
            "is_positive_contact": is_positive_contact,
            "pathogen_type": pathogen if is_positive_contact else "None",
            "index_case_hash": index_hash if is_positive_contact else None
        }

        records.append(record)

# ===================================================================
# SAUVEGARDE EN CSV (SANS PARQUET)
# ===================================================================
df = pd.DataFrame(records)

# Sauvegarde CSV uniquement
csv_path = "training_dataset_agadir2025.csv"
df.to_csv(csv_path, index=False)

print("\n" + "="*60)
print("DATASET GÉNÉRÉ – FIDÈLE AU MÉMOIRE MASTER AGADIR 2025")
print("="*60)
print(f"Nombre total de contacts réels : {len(df):,}")
print(f"Nombre de cas positifs simulés  : {df['is_positive_contact'].sum()}")
print(f"Répartition risque :")
print(df['risk_level'].value_counts().to_string())
print(f"Fichier CSV sauvegardé → {csv_path}")
print("="*60)