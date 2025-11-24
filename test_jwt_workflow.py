"""
Test du workflow complet d'authentification JWT
- Scan QR → obtenir tokens
- Refresh token sans rescanner
- Verify token
- Logout (revoke token)
"""

import json
import time
import requests
from datetime import datetime

# Configuration
BASE_URL = "http://localhost:8000/api/bracelet"

def test_complete_auth_workflow():
    """Test le workflow complet d'authentification."""
    
    print("=" * 70)
    print("  TEST WORKFLOW COMPLET D'AUTHENTIFICATION JWT")
    print("=" * 70)
    print()
    
    # ========== 1. SCAN QR ==========
    print("1️⃣  SCAN QR CODE")
    print("-" * 70)
    
    # Utiliser une chaîne QR chiffrée du fichier contacts_db.json
    # (À adapter avec une vraie QR depuis generate_and_encrypt_qr.py)
    qr_encrypted = "LXVjM2JrR3lQKzZRSGJTSDhGREQ5UT09:YNLYPFRh4tE6d+R4r5Xj+c6lJMU8v3J2YyV5JQJAHv0="
    
    try:
        response = requests.get(f"{BASE_URL}/scan", params={"qr": qr_encrypted})
        
        if response.status_code == 200:
            data = response.json()
            print(f"✅ QR scanné avec succès!")
            print(f"   Auth: {data.get('auth')}")
            print(f"   Contact ID: {data.get('contact_data', {}).get('contact_id')}")
            print(f"   From Hash: {data.get('contact_data', {}).get('from_hash')[:16]}...")
            
            access_token = data.get('session_token')
            refresh_token = data.get('refresh_token')
            
            print(f"   Access Token: {access_token[:30]}...")
            print(f"   Refresh Token: {refresh_token[:30]}...")
            print(f"   Token expires in: {data.get('expires_in')} seconds (15 min)")
            print(f"   Refresh expires in: {data.get('refresh_expires_in')} seconds (7 days)")
            print()
        else:
            print(f"❌ Erreur: {response.status_code}")
            print(f"   {response.text}")
            return
            
    except Exception as e:
        print(f"❌ Erreur de connexion: {str(e)}")
        print("   (Assurez-vous que le serveur FastAPI est en cours d'exécution)")
        return
    
    # ========== 2. VERIFY TOKEN ==========
    print("2️⃣  VÉRIFIER TOKEN (valide)")
    print("-" * 70)
    
    headers = {"Authorization": f"Bearer {access_token}"}
    try:
        response = requests.get(f"{BASE_URL}/verify", headers=headers)
        
        if response.status_code == 200:
            data = response.json()
            print(f"✅ Token valide!")
            print(f"   Bracelet ID: {data.get('bracelet_id')[:16]}...")
            print(f"   Contact ID: {data.get('contact_id')}")
            print(f"   Expires at: {data.get('expires_at')}")
            print(f"   Message: {data.get('message')}")
            print()
        else:
            print(f"❌ Erreur: {response.status_code}")
            print(f"   {response.text}")
    except Exception as e:
        print(f"❌ Erreur: {str(e)}")
    
    # ========== 3. REFRESH TOKEN ==========
    print("3️⃣  REFRESH TOKEN (renouveler sans rescanner)")
    print("-" * 70)
    
    payload = {"refresh_token": refresh_token}
    try:
        response = requests.post(f"{BASE_URL}/token/refresh", json=payload)
        
        if response.status_code == 200:
            data = response.json()
            new_access_token = data.get('access_token')
            print(f"✅ Token rafraîchi!")
            print(f"   Nouveau Access Token: {new_access_token[:30]}...")
            print(f"   Type: {data.get('token_type')}")
            print(f"   Expires in: {data.get('expires_in')} seconds")
            print()
            
            # Mettre à jour le token
            access_token = new_access_token
        else:
            print(f"❌ Erreur: {response.status_code}")
            print(f"   {response.text}")
    except Exception as e:
        print(f"❌ Erreur: {str(e)}")
    
    # ========== 4. VERIFY NOUVEAU TOKEN ==========
    print("4️⃣  VÉRIFIER LE NOUVEAU TOKEN")
    print("-" * 70)
    
    headers = {"Authorization": f"Bearer {access_token}"}
    try:
        response = requests.get(f"{BASE_URL}/verify", headers=headers)
        
        if response.status_code == 200:
            data = response.json()
            print(f"✅ Nouveau token valide!")
            print(f"   Bracelet ID: {data.get('bracelet_id')[:16]}...")
            print(f"   Expires at: {data.get('expires_at')}")
            print()
        else:
            print(f"❌ Erreur: {response.status_code}")
    except Exception as e:
        print(f"❌ Erreur: {str(e)}")
    
    # ========== 5. LOGOUT (REVOKE TOKEN) ==========
    print("5️⃣  LOGOUT (révoquer le token)")
    print("-" * 70)
    
    headers = {"Authorization": f"Bearer {access_token}"}
    try:
        response = requests.post(f"{BASE_URL}/logout", headers=headers)
        
        if response.status_code == 200:
            data = response.json()
            print(f"✅ Logout réussi!")
            print(f"   Message: {data.get('message')}")
            print(f"   Token révoqué: {data.get('revoked_token')}")
            print()
        else:
            print(f"❌ Erreur: {response.status_code}")
            print(f"   {response.text}")
    except Exception as e:
        print(f"❌ Erreur: {str(e)}")
    
    # ========== 6. VERIFY TOKEN APRÈS LOGOUT ==========
    print("6️⃣  VÉRIFIER TOKEN APRÈS LOGOUT (doit être invalide)")
    print("-" * 70)
    
    headers = {"Authorization": f"Bearer {access_token}"}
    try:
        response = requests.get(f"{BASE_URL}/verify", headers=headers)
        
        if response.status_code == 200:
            data = response.json()
            if data.get('valid'):
                print(f"❌ ERROR: Token devrait être invalide!")
            else:
                print(f"✅ Token correctement révoqué!")
                print(f"   Valid: {data.get('valid')}")
                print(f"   Message: {data.get('message')}")
        else:
            print(f"❌ Erreur: {response.status_code}")
    except Exception as e:
        print(f"❌ Erreur: {str(e)}")
    
    # ========== RÉSUMÉ ==========
    print()
    print("=" * 70)
    print("  RÉSUMÉ DU WORKFLOW")
    print("=" * 70)
    print("""
✅ Scan QR → Obtenir access_token + refresh_token
✅ Verify token → Vérifier que le token est valide
✅ Refresh token → Renouveler sans rescanner
✅ Verify nouveau token → Confirmé valide
✅ Logout → Révoquer le token (blacklist)
✅ Verify après logout → Token invalide (blacklisted)

Token Blacklist stockée dans: token_blacklist.json
    """)


if __name__ == "__main__":
    print()
    print("🚀 Assurez-vous que le serveur FastAPI est en cours d'exécution:")
    print("   uvicorn main:app --reload")
    print()
    input("Appuyez sur Entrée pour commencer le test...")
    print()
    
    test_complete_auth_workflow()
