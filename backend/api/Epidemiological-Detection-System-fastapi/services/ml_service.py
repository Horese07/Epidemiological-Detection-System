"""
Machine Learning Service for Risk Prediction
Intègre le modèle Random Forest entraîné pour prédire les niveaux de risque
"""

import joblib
import numpy as np
import pandas as pd
from typing import Dict, List, Tuple, Optional
import os
from datetime import datetime, timedelta
import networkx as nx

class MLRiskPredictor:
    """Service de prédiction du risque utilisant le modèle ML entraîné"""

    def __init__(self):
        self.model = None
        self.scaler = None
        self.is_loaded = False

        # Chemins des modèles (utilisation d'un chemin absolu)
        # Le dossier ML est à la racine du projet
        model_path = r"C:\Users\houcine\Desktop\Bureau\Projets\Epidemiological-surveillance-system\ML\models\risk_model_agadir2025.pkl"
        scaler_path = r"C:\Users\houcine\Desktop\Bureau\Projets\Epidemiological-surveillance-system\ML\models\scaler_agadir2025.pkl"

        try:
            self.model = joblib.load(model_path)
            self.scaler = joblib.load(scaler_path)
            self.is_loaded = True
            print("✅ Modèle ML chargé avec succès")
            print(f"   Modèle: {type(self.model).__name__}")
            print(f"   Scaler: {type(self.scaler).__name__}")
        except Exception as e:
            print(f"⚠️ Impossible de charger le modèle ML: {e}")
            print(f"   Chemin modèle: {model_path}")
            print(f"   Chemin scaler: {scaler_path}")

    def predict_contact_risk(self, contact_data: Dict) -> Tuple[float, str]:
        """
        Prédit le niveau de risque pour un contact donné

        Args:
            contact_data: Dictionnaire avec les features du contact

        Returns:
            Tuple (risk_score, risk_level)
        """
        if not self.is_loaded:
            # Fallback: utiliser une logique simple si le modèle n'est pas chargé
            return self._fallback_risk_prediction(contact_data)

        try:
            # Préparer les features pour le modèle
            features = self._prepare_features(contact_data)

            # Normaliser les features
            features_scaled = self.scaler.transform([features])

            # Faire la prédiction
            risk_score = self.model.predict_proba(features_scaled)[0][1]  # Probabilité de classe positive

            # Convertir en niveau de risque
            risk_level = self._score_to_level(risk_score)

            return risk_score, risk_level

        except Exception as e:
            print(f"❌ Erreur lors de la prédiction: {e}")
            return self._fallback_risk_prediction(contact_data)

    def _prepare_features(self, contact_data: Dict) -> List[float]:
        """
        Prépare les features pour le modèle ML
        Basé sur le dataset d'entraînement training_dataset_agadir2025.csv
        """
        # Extraire les features utilisées dans l'entraînement
        distance_avg = contact_data.get('distance_avg', 2.0)
        distance_min = contact_data.get('distance_min', distance_avg)
        distance_max = contact_data.get('distance_max', distance_avg)
        duration_total = contact_data.get('duration_total', 120)  # secondes
        duration_avg = contact_data.get('duration_avg', 2.0)
        co2_avg = contact_data.get('co2_avg', 400)
        temperature_avg = contact_data.get('temperature_avg', 25)
        humidity_avg = contact_data.get('humidity_avg', 50)
        frequency = contact_data.get('frequency', 60)

        # Encoder la zone (zone est catégorielle dans le dataset)
        zone = contact_data.get('zone', 'Zone inconnue')
        zone_encoded = self._encode_zone(zone)

        # Liste des features dans l'ordre du modèle entraîné
        features = [
            distance_avg,
            distance_min,
            distance_max,
            duration_total,
            duration_avg,
            co2_avg,
            temperature_avg,
            humidity_avg,
            frequency,
            zone_encoded
        ]

        return features

    def _encode_zone(self, zone: str) -> int:
        """Encode la zone en entier (simplifié)"""
        zone_mapping = {
            'Stade Principal': 0,
            'Village Olympique': 1,
            'Zone VIP': 2,
            'Entrée Nord': 3,
            'Food Court': 4,
            'Tribune A': 5,
            'Tribune B': 6
        }
        return zone_mapping.get(zone, 7)  # 7 pour zones inconnues

    def _score_to_level(self, risk_score: float) -> str:
        """Convertit le score de risque en niveau textuel"""
        if risk_score >= 0.7:
            return "Élevé"
        elif risk_score >= 0.3:
            return "Modéré"
        elif risk_score >= 0.1:
            return "Faible"
        else:
            return "Très faible"

    def _fallback_risk_prediction(self, contact_data: Dict) -> Tuple[float, str]:
        """Prédiction de fallback simple si le modèle n'est pas disponible"""
        distance = contact_data.get('distance_avg', 2.0)
        duration = contact_data.get('duration_total', 120) / 60  # en minutes

        # Logique simple: risque augmente avec proximité et durée
        risk_score = min(0.99, (1 / max(distance, 0.5)) * (duration / 15) * 0.1)

        risk_level = self._score_to_level(risk_score)
        return risk_score, risk_level

    def propagate_risk_network(self, positive_hash: str, contacts_df: pd.DataFrame,
                             pathogen_type: str = "SARS-CoV-2") -> Dict:
        """
        Propagation du risque niveau 2 (A → B → C) avec le modèle ML

        Args:
            positive_hash: Hash du patient positif
            contacts_df: DataFrame des contacts des 7 derniers jours
            pathogen_type: Type de pathogène

        Returns:
            Dictionnaire avec les résultats de propagation
        """
        print(f"🔬 Propagation du risque pour {positive_hash[:8]}... avec {len(contacts_df)} contacts")

        # Créer un graphe des contacts
        G = nx.Graph()

        high_risk_persons = []
        medium_risk_persons = []
        low_risk_persons = []

        # Analyser tous les contacts du patient positif
        for _, row in contacts_df.iterrows():
            contact_hash = row['to_hash'] if row['from_hash'] == positive_hash else row['from_hash']
            if contact_hash == positive_hash:
                continue

            # Prédire le risque avec le modèle ML
            risk_score, risk_level = self.predict_contact_risk(row.to_dict())

            # Ajouter au graphe avec le poids du risque
            weight = 2.0 if risk_level == "Élevé" else 1.0 if risk_level == "Modéré" else 0.5
            G.add_edge(positive_hash[:8], contact_hash[:8],
                      risk=risk_score, weight=weight, level=risk_level)

            # Classer les personnes selon le risque
            if risk_level == "Élevé":
                high_risk_persons.append(contact_hash)
            elif risk_level == "Modéré":
                medium_risk_persons.append(contact_hash)
            else:
                low_risk_persons.append(contact_hash)

        # Propagation niveau 2: analyser les contacts des contacts à haut risque
        level2_contacts = []
        if high_risk_persons:
            # Obtenir tous les contacts des personnes à haut risque
            for high_risk_hash in high_risk_persons:
                level2_rows = contacts_df[
                    (contacts_df['from_hash'] == high_risk_hash) |
                    (contacts_df['to_hash'] == high_risk_hash)
                ]

                for _, row in level2_rows.iterrows():
                    contact_hash = row['to_hash'] if row['from_hash'] == high_risk_hash else row['from_hash']
                    # Éviter les doublons et le patient positif
                    if contact_hash not in high_risk_persons and contact_hash != positive_hash:
                        risk_score, risk_level = self.predict_contact_risk(row.to_dict())

                        # Propagation diminue le risque (multiplicateur 0.5)
                        propagated_risk = risk_score * 0.5
                        propagated_level = self._score_to_level(propagated_risk)

                        if propagated_level in ["Élevé", "Modéré"]:
                            level2_contacts.append({
                                'hash': contact_hash,
                                'risk_score': propagated_risk,
                                'risk_level': propagated_level,
                                'source': high_risk_hash[:8],
                                'propagation_level': 2
                            })

        # Résultats finaux
        result = {
            "cas_positif": positive_hash,
            "pathogen_type": pathogen_type,
            "timestamp": datetime.utcnow().isoformat(),
            "personnes_risque_élevé": high_risk_persons,
            "personnes_risque_modéré": medium_risk_persons,
            "personnes_risque_faible": low_risk_persons,
            "propagation_niveau2": level2_contacts,
            "total_alertes_requises": len(high_risk_persons) + len(medium_risk_persons) + len(level2_contacts),
            "analyse_ml": {
                "modele_utilise": "risk_model_agadir2025.pkl" if self.is_loaded else "fallback_simple",
                "confiance_modele": "élevé" if self.is_loaded else "faible",
                "features_utilisees": ["distance", "duration", "co2", "temperature", "humidity", "zone"]
            }
        }

        print(f"✅ Analyse ML terminée: {result['total_alertes_requises']} alertes requises")
        print(f"   Risque élevé: {len(high_risk_persons)}")
        print(f"   Risque modéré: {len(medium_risk_persons)}")
        print(f"   Propagation N2: {len(level2_contacts)}")

        return result


# Instance globale du service ML
ml_predictor = MLRiskPredictor()

def get_ml_predictor() -> MLRiskPredictor:
    """Retourne l'instance globale du prédicteur ML"""
    return ml_predictor
