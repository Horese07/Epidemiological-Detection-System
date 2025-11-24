"""
MQTT Broadcast Service
Service pour diffuser des alertes chiffrées via MQTT
"""

import json
import paho.mqtt.client as mqtt
import os
from typing import Dict

MQTT_BROKER = os.getenv("MQTT_BROKER", "test.mosquitto.org")
MQTT_PORT = int(os.getenv("MQTT_PORT", "1883"))
MQTT_TOPIC_ALERTS = "epidemic/alerts/encrypted"

_client = None

def get_mqtt_client():
    """Get or create MQTT client."""
    global _client
    if _client is None:
        _client = mqtt.Client(client_id="admin_broadcast_service")
        _client.connect(MQTT_BROKER, MQTT_PORT, 60)
    return _client

def broadcast_encrypted_alert(alert_payload: Dict):
    """
    Diffuser une alerte chiffrée via MQTT.
    
    Le topic est 'epidemic/alerts/encrypted' pour que toutes les applications
    puissent le recevoir, mais seules celles avec le bon to_hash peuvent
    déchiffrer le contenu.
    """
    try:
        client = get_mqtt_client()
        
        # Publier sur le topic général
        # Toutes les applications reçoivent le message
        # Mais seules celles avec le bon to_hash peuvent déchiffrer
        message = json.dumps(alert_payload)
        result = client.publish(MQTT_TOPIC_ALERTS, message, qos=1)
        
        if result.rc == mqtt.MQTT_ERR_SUCCESS:
            print(f"✅ Alerte chiffrée diffusée sur {MQTT_TOPIC_ALERTS}")
            return True
        else:
            print(f"❌ Erreur lors de la diffusion MQTT: {result.rc}")
            return False
    except Exception as e:
        print(f"❌ Erreur MQTT broadcast: {e}")
        return False

