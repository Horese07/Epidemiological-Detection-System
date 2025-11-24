"""
Contact Aggregator Service
Agrège les pings bruts pour identifier les contacts réels (≥2 min continus).
"""

import json
from datetime import datetime, timedelta
from typing import List, Dict, Tuple
from collections import defaultdict
import logging

logger = logging.getLogger(__name__)

class ContactAggregator:
    """
    Agrège les pings bruts pour identifier les contacts réels (≥2 min continus).
    """
    
    def __init__(self, contacts_db_path: str = 'contacts_db.json', time_gap_sec: int = 60):
        """
        Args:
            contacts_db_path: chemin du fichier JSON avec tous les pings
            time_gap_sec: intervalle max entre 2 pings pour les considérer comme continus (default: 60 sec)
        """
        self.contacts_db_path = contacts_db_path
        self.time_gap_sec = time_gap_sec
        self.contacts_db = self.load_contacts()
        self.real_contacts = self.aggregate_contacts()
    
    def load_contacts(self) -> List[Dict]:
        """Charger tous les pings bruts."""
        try:
            with open(self.contacts_db_path, 'r', encoding='utf-8') as f:
                return json.load(f)
        except FileNotFoundError:
            logger.error(f"Contacts DB not found: {self.contacts_db_path}")
            return []
    
    def parse_datetime(self, dt_str: str) -> datetime:
        """Parser une chaîne datetime."""
        try:
            # Format: "2025-11-16 19:59:56.687213" ou ISO
            if 'T' in dt_str:
                return datetime.fromisoformat(dt_str.replace('Z', '+00:00'))
            else:
                return datetime.strptime(dt_str, '%Y-%m-%d %H:%M:%S.%f')
        except:
            try:
                return datetime.strptime(dt_str[:19], '%Y-%m-%d %H:%M:%S')
            except:
                logger.warning(f"Could not parse datetime: {dt_str}")
                return datetime.utcnow()
    
    def aggregate_contacts(self) -> List[Dict]:
        """
        Agréger les pings bruts en contacts réels.
        
        Logique:
        1. Grouper par paire (from_hash, to_hash)
        2. Trier par timestamp
        3. Identifier les séquences contiguës (gap < time_gap_sec)
        4. Si durée ≥ 2 min, c'est un contact réel
        
        Returns:
            Liste des contacts réels avec durée, start/end times, avg distance
        """
        
        # Grouper par paire (from_hash, to_hash)
        pairs = defaultdict(list)
        for ping in self.contacts_db:
            from_hash = ping.get('from_hash')
            to_hash = ping.get('to_hash')
            # Créer une clé normalisée (ordre min/max pour éviter doublons)
            pair_key = (from_hash, to_hash)
            pairs[pair_key].append(ping)
        
        real_contacts = []
        contact_id = 1
        
        for pair_key, pings in pairs.items():
            # Trier par timestamp
            pings_sorted = sorted(pings, key=lambda p: self.parse_datetime(p.get('detected_at', '')))
            
            # Identifier les séquences contiguës
            sequences = self._identify_sequences(pings_sorted)
            
            # Filtrer les séquences ≥2 min et créer des contacts réels
            for seq in sequences:
                duration_min = seq['duration_sec'] / 60
                
                if duration_min >= 2.0:  # Seuil: 2 minutes
                    real_contact = {
                        'real_contact_id': contact_id,
                        'from_hash': seq['from_hash'],
                        'to_hash': seq['to_hash'],
                        'start_time': seq['start_time'],
                        'end_time': seq['end_time'],
                        'duration_sec': seq['duration_sec'],
                        'duration_min': duration_min,
                        'ping_count': seq['ping_count'],
                        'avg_distance_m': seq['avg_distance_m'],
                        'min_distance_m': seq['min_distance_m'],
                        'max_distance_m': seq['max_distance_m'],
                        'zone_id': seq['zone_id'],
                        'created_at': datetime.utcnow().isoformat()
                    }
                    real_contacts.append(real_contact)
                    contact_id += 1
                    
                    logger.info(
                        f"Real contact: {seq['from_hash'][:8]}... <-> {seq['to_hash'][:8]}... "
                        f"({duration_min:.1f} min, {seq['ping_count']} pings, avg dist: {seq['avg_distance_m']:.2f}m)"
                    )
        
        logger.info(f"Total real contacts identified: {len(real_contacts)}")
        return real_contacts
    
    def _identify_sequences(self, pings: List[Dict]) -> List[Dict]:
        """
        Identifier les séquences contiguës de pings pour une paire.
        Une séquence se termine si le gap entre 2 pings > time_gap_sec.
        """
        sequences = []
        
        if not pings:
            return sequences
        
        current_seq = {
            'from_hash': pings[0].get('from_hash'),
            'to_hash': pings[0].get('to_hash'),
            'start_time': pings[0].get('detected_at'),
            'pings': [pings[0]],
        }
        
        for i in range(1, len(pings)):
            prev_ping = pings[i - 1]
            curr_ping = pings[i]
            
            prev_time = self.parse_datetime(prev_ping.get('detected_at', ''))
            curr_time = self.parse_datetime(curr_ping.get('detected_at', ''))
            gap_sec = (curr_time - prev_time).total_seconds()
            
            if gap_sec <= self.time_gap_sec:
                # Ping appartient à la séquence courante
                current_seq['pings'].append(curr_ping)
            else:
                # Gap trop grand → fin de séquence
                sequences.append(self._finalize_sequence(current_seq))
                
                # Démarrer une nouvelle séquence
                current_seq = {
                    'from_hash': curr_ping.get('from_hash'),
                    'to_hash': curr_ping.get('to_hash'),
                    'start_time': curr_ping.get('detected_at'),
                    'pings': [curr_ping],
                }
        
        # Finaliser la dernière séquence
        sequences.append(self._finalize_sequence(current_seq))
        
        return sequences
    
    def _finalize_sequence(self, seq: Dict) -> Dict:
        """Calculer les stats d'une séquence de pings."""
        pings = seq['pings']
        
        start_time = self.parse_datetime(seq['start_time'])
        end_time = self.parse_datetime(pings[-1].get('detected_at', seq['start_time']))
        duration_sec = (end_time - start_time).total_seconds()
        
        distances = [float(p.get('distance_meters', 0)) for p in pings]
        avg_distance = sum(distances) / len(distances) if distances else 0
        min_distance = min(distances) if distances else 0
        max_distance = max(distances) if distances else 0
        
        return {
            'from_hash': seq['from_hash'],
            'to_hash': seq['to_hash'],
            'start_time': start_time.isoformat(),
            'end_time': end_time.isoformat(),
            'duration_sec': duration_sec,
            'ping_count': len(pings),
            'avg_distance_m': avg_distance,
            'min_distance_m': min_distance,
            'max_distance_m': max_distance,
            'zone_id': pings[0].get('pos_id', 1),
        }
    
    def get_real_contacts_for_hash(self, from_hash: str) -> List[Dict]:
        """Récupérer tous les contacts réels d'une personne (infectée)."""
        return [c for c in self.real_contacts if c['from_hash'] == from_hash]
    
    def get_exposed_contacts(self, from_hash: str) -> List[Dict]:
        """
        Récupérer toutes les personnes exposées à from_hash.
        (Le to_hash de chaque contact réel)
        """
        contacts = self.get_real_contacts_for_hash(from_hash)
        exposed = list(set([c['to_hash'] for c in contacts]))
        return [
            {
                'to_hash': to_hash,
                'contacts': [c for c in contacts if c['to_hash'] == to_hash]
            }
            for to_hash in exposed
        ]
    
    def save_real_contacts(self, filename: str = 'real_contacts.json') -> None:
        """Sauvegarder les contacts réels en JSON."""
        with open(filename, 'w', encoding='utf-8') as f:
            json.dump(self.real_contacts, f, indent=2)
        logger.info(f"Saved {len(self.real_contacts)} real contacts to {filename}")

# Singleton instance
_aggregator = None

def get_contact_aggregator():
    """Obtenir l'instance singleton du ContactAggregator."""
    global _aggregator
    if _aggregator is None:
        _aggregator = ContactAggregator()
    return _aggregator
