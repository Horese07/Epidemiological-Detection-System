"""
Generate realistic simulation data for the Epidemiological Detection System.
Creates contacts, real contacts, environmental metrics, and zones.
Outputs can be imported into Azure SQL or used directly in Python.
"""

import json
import csv
import random
import hashlib
from datetime import datetime, timedelta
from typing import List, Dict, Tuple

# Configuration
SIMULATION_CONFIG = {
    "num_zones": 5,
    "num_contacts": 100,
    "num_real_contacts": 30,
    "env_metrics_count": 500,
    "date_range_days": 7,
}

# Fixed MAC addresses for zones
ZONE_MACS = [
    "48:e7:29:97:de:f0",
    "48:e7:29:97:de:f1",
    "48:e7:29:97:de:f2",
    "48:e7:29:97:de:f3",
    "48:e7:29:97:de:f4",
]

ZONE_NAMES = [
    "Hall Principal",
    "Zone Quarantaine",
    "Infirmerie",
    "Salle d'Attente",
    "Entrée",
]

LOCATIONS = [
    "Building A, Floor 1",
    "Building B, Floor 2",
    "Outdoor Area",
    "Medical Wing",
    "Entry Gate",
]


def generate_hash(contact_id: int) -> str:
    """Generate a consistent 64-char hex hash from contact ID."""
    return hashlib.sha256(f"contact_{contact_id}".encode()).hexdigest()


def generate_zones() -> List[Dict]:
    """Generate zone records."""
    zones = []
    for i in range(SIMULATION_CONFIG["num_zones"]):
        zones.append({
            "zone_id": i + 1,
            "zone_name": ZONE_NAMES[i],
            "location": LOCATIONS[i],
            "pos_mac": ZONE_MACS[i],
        })
    return zones


def generate_contacts(num_contacts: int) -> List[Dict]:
    """Generate raw contact records (individual pings)."""
    contacts = []
    base_date = datetime.now() - timedelta(days=SIMULATION_CONFIG["date_range_days"])
    
    for i in range(num_contacts):
        from_id = random.randint(1, 1000)
        to_id = random.randint(1, 1000)
        
        # Ensure from != to
        while from_id == to_id:
            to_id = random.randint(1, 1000)
        
        detected_at = base_date + timedelta(
            seconds=random.randint(0, int(SIMULATION_CONFIG["date_range_days"] * 86400))
        )
        
        contacts.append({
            "contact_id": i + 1,
            "from_hash": generate_hash(from_id),
            "to_hash": generate_hash(to_id),
            "distance_meters": round(random.uniform(0.5, 5.0), 2),
            "pos_id": random.randint(1, SIMULATION_CONFIG["num_zones"]),
            "detected_at": detected_at.isoformat(),
        })
    
    return contacts


def generate_real_contacts(num_real_contacts: int) -> List[Dict]:
    """Generate real contact records (≥ 2 min continuous)."""
    real_contacts = []
    base_date = datetime.now() - timedelta(days=SIMULATION_CONFIG["date_range_days"])
    
    for i in range(num_real_contacts):
        from_id = random.randint(1, 1000)
        to_id = random.randint(1, 1000)
        
        while from_id == to_id:
            to_id = random.randint(1, 1000)
        
        start_time = base_date + timedelta(
            seconds=random.randint(0, int(SIMULATION_CONFIG["date_range_days"] * 86400))
        )
        # Duration: 2-30 minutes
        duration_min = random.randint(2, 30)
        end_time = start_time + timedelta(minutes=duration_min)
        
        real_contacts.append({
            "real_contact_id": i + 1,
            "from_hash": generate_hash(from_id),
            "to_hash": generate_hash(to_id),
            "distance_meters": round(random.uniform(0.5, 2.5), 2),
            "pos_id": random.randint(1, SIMULATION_CONFIG["num_zones"]),
            "start_time": start_time.isoformat(),
            "end_time": end_time.isoformat(),
            "contact_duration_min": duration_min,
        })
    
    return real_contacts


def generate_env_metrics(num_metrics: int) -> Tuple[List[Dict], List[Dict]]:
    """Generate raw environmental metrics and their 5-min averages."""
    raw_metrics = []
    base_date = datetime.now() - timedelta(days=SIMULATION_CONFIG["date_range_days"])
    
    # Generate raw metrics
    for i in range(num_metrics):
        measured_at = base_date + timedelta(
            seconds=random.randint(0, int(SIMULATION_CONFIG["date_range_days"] * 86400))
        )
        
        raw_metrics.append({
            "metric_id": i + 1,
            "pos_id": random.randint(1, SIMULATION_CONFIG["num_zones"]),
            "temperature": round(random.uniform(18.0, 28.0), 2),
            "humidity": round(random.uniform(30.0, 80.0), 2),
            "air_quality": random.randint(20, 150),
            "measured_at": measured_at.isoformat(),
        })
    
    # Generate 5-min averages from raw data
    windows = {}
    for metric in raw_metrics:
        pos_id = metric["pos_id"]
        measured = datetime.fromisoformat(metric["measured_at"])
        # Round down to nearest 5-min window
        window_start = measured.replace(minute=(measured.minute // 5) * 5, second=0, microsecond=0)
        window_end = window_start + timedelta(minutes=5)
        
        key = (pos_id, window_start.isoformat())
        if key not in windows:
            windows[key] = {"temps": [], "humids": [], "airs": [], "pos_id": pos_id, "window_start": window_start, "window_end": window_end}
        
        windows[key]["temps"].append(metric["temperature"])
        windows[key]["humids"].append(metric["humidity"])
        windows[key]["airs"].append(metric["air_quality"])
    
    avg_metrics = []
    for idx, (key, data) in enumerate(windows.items(), 1):
        avg_metrics.append({
            "avg_id": idx,
            "pos_id": data["pos_id"],
            "avg_temperature": round(sum(data["temps"]) / len(data["temps"]), 2),
            "avg_humidity": round(sum(data["humids"]) / len(data["humids"]), 2),
            "avg_air_quality": round(sum(data["airs"]) / len(data["airs"]), 2),
            "window_start": data["window_start"].isoformat(),
            "window_end": data["window_end"].isoformat(),
        })
    
    return raw_metrics, avg_metrics


def export_to_json(
    zones: List[Dict],
    contacts: List[Dict],
    real_contacts: List[Dict],
    raw_metrics: List[Dict],
    avg_metrics: List[Dict],
    filename: str = "simulation_data.json"
) -> None:
    """Export all data to JSON."""
    data = {
        "zones": zones,
        "contacts": contacts,
        "real_contacts": real_contacts,
        "env_metrics": raw_metrics,
        "avg_env_metrics": avg_metrics,
        "metadata": {
            "generated_at": datetime.now().isoformat(),
            "total_zones": len(zones),
            "total_contacts": len(contacts),
            "total_real_contacts": len(real_contacts),
            "total_env_metrics": len(raw_metrics),
            "total_avg_metrics": len(avg_metrics),
        }
    }
    
    with open(filename, "w") as f:
        json.dump(data, f, indent=2)
    
    print(f"✓ JSON export: {filename}")


def export_to_csv(
    zones: List[Dict],
    contacts: List[Dict],
    real_contacts: List[Dict],
    raw_metrics: List[Dict],
    avg_metrics: List[Dict],
    prefix: str = "simulation"
) -> None:
    """Export each table to CSV files."""
    
    # Zones
    with open(f"{prefix}_zones.csv", "w", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=["zone_id", "zone_name", "location", "pos_mac"])
        writer.writeheader()
        writer.writerows(zones)
    print(f"✓ CSV export: {prefix}_zones.csv")
    
    # Contacts
    with open(f"{prefix}_contacts.csv", "w", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=["contact_id", "from_hash", "to_hash", "distance_meters", "pos_id", "detected_at"])
        writer.writeheader()
        writer.writerows(contacts)
    print(f"✓ CSV export: {prefix}_contacts.csv")
    
    # Real contacts
    with open(f"{prefix}_real_contacts.csv", "w", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=["real_contact_id", "from_hash", "to_hash", "distance_meters", "pos_id", "start_time", "end_time", "contact_duration_min"])
        writer.writeheader()
        writer.writerows(real_contacts)
    print(f"✓ CSV export: {prefix}_real_contacts.csv")
    
    # Raw env metrics
    with open(f"{prefix}_env_metrics.csv", "w", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=["metric_id", "pos_id", "temperature", "humidity", "air_quality", "measured_at"])
        writer.writeheader()
        writer.writerows(raw_metrics)
    print(f"✓ CSV export: {prefix}_env_metrics.csv")
    
    # Avg env metrics
    with open(f"{prefix}_avg_env_metrics.csv", "w", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=["avg_id", "pos_id", "avg_temperature", "avg_humidity", "avg_air_quality", "window_start", "window_end"])
        writer.writeheader()
        writer.writerows(avg_metrics)
    print(f"✓ CSV export: {prefix}_avg_env_metrics.csv")


def export_to_sql_inserts(
    zones: List[Dict],
    contacts: List[Dict],
    real_contacts: List[Dict],
    raw_metrics: List[Dict],
    avg_metrics: List[Dict],
    filename: str = "simulation_inserts.sql"
) -> None:
    """Export data as SQL INSERT statements (Azure SQL compatible)."""
    
    sql_lines = [
        "-- =====================================================",
        "-- Generated Simulation Data Inserts",
        "-- =====================================================",
        "",
    ]
    
    # Zones
    sql_lines.append("-- ZONES")
    for zone in zones:
        sql_lines.append(
            f"INSERT INTO dbo.zones (zone_name, location, pos_mac) VALUES "
            f"(N'{zone['zone_name']}', N'{zone['location']}', '{zone['pos_mac']}');"
        )
    sql_lines.append("")
    
    # Contacts (disable identity insert for bulk load)
    sql_lines.append("-- CONTACTS")
    sql_lines.append("SET IDENTITY_INSERT dbo.contacts ON;")
    for contact in contacts[:50]:  # Limit to 50 for readability
        sql_lines.append(
            f"INSERT INTO dbo.contacts (contact_id, from_hash, to_hash, distance_meters, pos_id, detected_at) VALUES "
            f"({contact['contact_id']}, '{contact['from_hash']}', '{contact['to_hash']}', {contact['distance_meters']}, "
            f"{contact['pos_id']}, '{contact['detected_at']}');"
        )
    sql_lines.append("SET IDENTITY_INSERT dbo.contacts OFF;")
    sql_lines.append(f"-- ... ({len(contacts) - 50} more contacts in CSV)")
    sql_lines.append("")
    
    # Real Contacts
    sql_lines.append("-- REAL CONTACTS")
    sql_lines.append("SET IDENTITY_INSERT dbo.Real_contacts ON;")
    for rc in real_contacts:
        sql_lines.append(
            f"INSERT INTO dbo.Real_contacts (real_contact_id, from_hash, to_hash, distance_meters, pos_id, "
            f"start_time, end_time, contact_duration_min) VALUES "
            f"({rc['real_contact_id']}, '{rc['from_hash']}', '{rc['to_hash']}', {rc['distance_meters']}, "
            f"{rc['pos_id']}, '{rc['start_time']}', '{rc['end_time']}', {rc['contact_duration_min']});"
        )
    sql_lines.append("SET IDENTITY_INSERT dbo.Real_contacts OFF;")
    sql_lines.append("")
    
    # Env Metrics (sample only)
    sql_lines.append("-- ENV METRICS (sample; use CSV for bulk load)")
    sql_lines.append("SET IDENTITY_INSERT dbo.env_metrics ON;")
    for metric in raw_metrics[:10]:
        sql_lines.append(
            f"INSERT INTO dbo.env_metrics (metric_id, pos_id, temperature, humidity, air_quality, measured_at) VALUES "
            f"({metric['metric_id']}, {metric['pos_id']}, {metric['temperature']}, {metric['humidity']}, "
            f"{metric['air_quality']}, '{metric['measured_at']}');"
        )
    sql_lines.append("SET IDENTITY_INSERT dbo.env_metrics OFF;")
    sql_lines.append(f"-- ... ({len(raw_metrics) - 10} more in CSV)")
    sql_lines.append("")
    
    # Avg Env Metrics (sample only)
    sql_lines.append("-- AVG ENV METRICS (sample; use CSV for bulk load)")
    sql_lines.append("SET IDENTITY_INSERT dbo.avg_env_metrics ON;")
    for avg in avg_metrics[:10]:
        sql_lines.append(
            f"INSERT INTO dbo.avg_env_metrics (avg_id, pos_id, avg_temperature, avg_humidity, avg_air_quality, "
            f"window_start, window_end) VALUES "
            f"({avg['avg_id']}, {avg['pos_id']}, {avg['avg_temperature']}, {avg['avg_humidity']}, "
            f"{avg['avg_air_quality']}, '{avg['window_start']}', '{avg['window_end']}');"
        )
    sql_lines.append("SET IDENTITY_INSERT dbo.avg_env_metrics OFF;")
    sql_lines.append(f"-- ... ({len(avg_metrics) - 10} more in CSV)")
    sql_lines.append("")
    sql_lines.append("PRINT 'Data insertion complete.';")
    
    with open(filename, "w") as f:
        f.write("\n".join(sql_lines))
    
    print(f"✓ SQL export: {filename}")


def main():
    """Main execution."""
    print("=" * 60)
    print("EPIDEMIOLOGICAL DETECTION SYSTEM - SIMULATION DATA GENERATOR")
    print("=" * 60)
    print()
    
    print("Generating simulation data...")
    print(f"  • Zones: {SIMULATION_CONFIG['num_zones']}")
    print(f"  • Raw contacts: {SIMULATION_CONFIG['num_contacts']}")
    print(f"  • Real contacts: {SIMULATION_CONFIG['num_real_contacts']}")
    print(f"  • Env metrics: {SIMULATION_CONFIG['env_metrics_count']}")
    print(f"  • Date range: {SIMULATION_CONFIG['date_range_days']} days back")
    print()
    
    # Generate data
    zones = generate_zones()
    contacts = generate_contacts(SIMULATION_CONFIG["num_contacts"])
    real_contacts = generate_real_contacts(SIMULATION_CONFIG["num_real_contacts"])
    raw_metrics, avg_metrics = generate_env_metrics(SIMULATION_CONFIG["env_metrics_count"])
    
    # Export
    print("Exporting data...")
    print()
    export_to_json(zones, contacts, real_contacts, raw_metrics, avg_metrics)
    export_to_csv(zones, contacts, real_contacts, raw_metrics, avg_metrics)
    export_to_sql_inserts(zones, contacts, real_contacts, raw_metrics, avg_metrics)
    
    print()
    print("=" * 60)
    print("✓ Simulation data generation complete!")
    print("=" * 60)
    print()
    print("Files generated:")
    print("  JSON: simulation_data.json")
    print("  CSV:  simulation_zones.csv")
    print("        simulation_contacts.csv")
    print("        simulation_real_contacts.csv")
    print("        simulation_env_metrics.csv")
    print("        simulation_avg_env_metrics.csv")
    print("  SQL:  simulation_inserts.sql")
    print()
    print("Next steps:")
    print("  1. Import CSV files into Azure SQL using bulk load")
    print("  2. Run SQL inserts script for sample data")
    print("  3. Use JSON for Python/API testing")
    print()


if __name__ == "__main__":
    main()
