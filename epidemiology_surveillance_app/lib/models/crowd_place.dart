import 'package:json_annotation/json_annotation.dart';

part 'crowd_place.g.dart';

@JsonSerializable()
class CrowdPlace {
  final String id;
  final String name;
  final String location; // Ex: 'Terrain', 'Busway', 'Amphi 5'
  final double latitude;
  final double longitude;
  final int maxCapacity; // Capacité maximale
  final int currentCount; // Nombre de personnes actuellement
  final String crowdLevel; // 'low', 'medium', 'high', 'dangerous'
  final double crowdPercentage; // Pourcentage (0-100%)
  final DateTime timestamp;
  final String? description;

  CrowdPlace({
    required this.id,
    required this.name,
    required this.location,
    required this.latitude,
    required this.longitude,
    required this.maxCapacity,
    required this.currentCount,
    required this.crowdLevel,
    required this.crowdPercentage,
    required this.timestamp,
    this.description,
  });

  factory CrowdPlace.fromJson(Map<String, dynamic> json) => _$CrowdPlaceFromJson(json);
  Map<String, dynamic> toJson() => _$CrowdPlaceToJson(this);

  /// Retourne une couleur basée sur le niveau de foule
  String get crowdIcon {
    switch (crowdLevel) {
      case 'low':
        return '🟢'; // Vert - peu foule
      case 'medium':
        return '🟡'; // Orange - modérément foule
      case 'high':
        return '🔴'; // Rouge - très foule
      case 'dangerous':
        return '⛔'; // Interdit - dangereux
      default:
        return '⚪'; // Gris - inconnu
    }
  }

  /// Retourne une description lisible du niveau de foule
  String get crowdDescription {
    switch (crowdLevel) {
      case 'low':
        return 'Peu foule - ${crowdPercentage.toStringAsFixed(1)}%';
      case 'medium':
        return 'Modérément foule - ${crowdPercentage.toStringAsFixed(1)}%';
      case 'high':
        return 'Très foule - ${crowdPercentage.toStringAsFixed(1)}%';
      case 'dangerous':
        return 'Dangereux - ${crowdPercentage.toStringAsFixed(1)}%';
      default:
        return 'Inconnu - ${crowdPercentage.toStringAsFixed(1)}%';
    }
  }
}
