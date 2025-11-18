import 'package:json_annotation/json_annotation.dart';
import 'package:latlong2/latlong.dart';

part 'health_service.g.dart';

@JsonSerializable()
class HealthService {
  final String id;
  final String name;
  final String type;
  final String address;
  final double latitude;
  final double longitude;
  final String? phone;
  final String? hours;
  final double? distance;

  HealthService({
    required this.id,
    required this.name,
    required this.type,
    required this.address,
    required this.latitude,
    required this.longitude,
    this.phone,
    this.hours,
    this.distance,
  });

  factory HealthService.fromJson(Map<String, dynamic> json) => _$HealthServiceFromJson(json);
  Map<String, dynamic> toJson() => _$HealthServiceToJson(this);

  LatLng get location => LatLng(latitude, longitude);

  String get typeIcon {
    switch (type) {
      case 'hospital':
        return '🏥';
      case 'emergency':
        return '🚑';
      case 'laboratory':
        return '🧪';
      case 'pharmacy':
        return '💊';
      case 'disinfection':
        return '🧼';
      default:
        return '🏥';
    }
  }

  String get typeLabel {
    switch (type) {
      case 'hospital':
        return 'Hôpital';
      case 'emergency':
        return 'Urgences';
      case 'laboratory':
        return 'Laboratoire';
      case 'pharmacy':
        return 'Pharmacie';
      case 'disinfection':
        return 'Désinfection';
      default:
        return 'Service de santé';
    }
  }
}