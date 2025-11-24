import 'package:json_annotation/json_annotation.dart';

part 'air_quality.g.dart';

@JsonSerializable()
class AirQuality {
  final String id;
  final String location; // Ex: 'Terrain', 'Busway', 'Amphi 5'
  final double latitude;
  final double longitude;
  final int aqi; // Air Quality Index (0-500)
  final double pm25; // PM2.5 en µg/m³
  final double pm10; // PM10 en µg/m³
  final double o3; // Ozone en ppb
  final double no2; // Dioxyde d'azote en ppb
  final double temperature; // Température en °C
  final double humidity; // Humidité en %
  final DateTime timestamp;
  final String? description;

  AirQuality({
    required this.id,
    required this.location,
    required this.latitude,
    required this.longitude,
    required this.aqi,
    required this.pm25,
    required this.pm10,
    required this.o3,
    required this.no2,
    required this.temperature,
    required this.humidity,
    required this.timestamp,
    this.description,
  });

  factory AirQuality.fromJson(Map<String, dynamic> json) => _$AirQualityFromJson(json);
  Map<String, dynamic> toJson() => _$AirQualityToJson(this);

  /// Retourne le niveau de qualité de l'air basé sur l'indice AQI
  String get aqiLevel {
    if (aqi <= 50) return 'Excellent';
    if (aqi <= 100) return 'Bon';
    if (aqi <= 150) return 'Modéré';
    if (aqi <= 200) return 'Mauvais';
    if (aqi <= 300) return 'Très mauvais';
    return 'Dangereux';
  }

  /// Retourne une icône basée sur l'indice AQI
  String get aqiIcon {
    if (aqi <= 50) return '🟢'; // Vert - Excellent
    if (aqi <= 100) return '🟡'; // Jaune - Bon
    if (aqi <= 150) return '🟠'; // Orange - Modéré
    if (aqi <= 200) return '🔴'; // Rouge - Mauvais
    if (aqi <= 300) return '🟣'; // Violet - Très mauvais
    return '⛔'; // Interdit - Dangereux
  }

  /// Retourne une couleur hexadécimale basée sur l'indice AQI
  String get aqiColor {
    if (aqi <= 50) return '#00E400'; // Vert
    if (aqi <= 100) return '#FFFF00'; // Jaune
    if (aqi <= 150) return '#FF7E00'; // Orange
    if (aqi <= 200) return '#FF0000'; // Rouge
    if (aqi <= 300) return '#8F3F97'; // Violet
    return '#7E0023'; // Marron foncé
  }

  /// Recommandation basée sur l'AQI
  String get recommendation {
    if (aqi <= 50) return 'Qualité de l\'air excellente. Aucune restriction.';
    if (aqi <= 100) return 'Bonne qualité de l\'air. Vous pouvez profiter de vos activités.';
    if (aqi <= 150) return 'Qualité modérée. Les personnes sensibles peuvent ressentir des effets.';
    if (aqi <= 200) return 'Mauvaise qualité. Limitez vos activités extérieures.';
    if (aqi <= 300) return 'Très mauvaise. Évitez les activités extérieures si possible.';
    return 'Dangereux. Restez à l\'intérieur et portez un masque N95 si vous devez sortir.';
  }
}
