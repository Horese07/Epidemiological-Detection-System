import 'package:flutter/material.dart';
import 'package:json_annotation/json_annotation.dart';

part 'environment.g.dart';

@JsonSerializable()
class EnvironmentData {
  final String zoneId;
  final String zoneName;
  final double airQuality;
  final double temperature;
  final double humidity;
  final int crowdLevel;
  final DateTime lastUpdate;

  EnvironmentData({
    required this.zoneId,
    required this.zoneName,
    required this.airQuality,
    required this.temperature,
    required this.humidity,
    required this.crowdLevel,
    required this.lastUpdate,
  });

  factory EnvironmentData.fromJson(Map<String, dynamic> json) => _$EnvironmentDataFromJson(json);
  Map<String, dynamic> toJson() => _$EnvironmentDataToJson(this);

  String get airQualityStatus {
    if (airQuality < 50) return 'Excellent';
    if (airQuality < 100) return 'Bon';
    if (airQuality < 150) return 'Modéré';
    return 'Mauvais';
  }

  Color get airQualityColor {
    if (airQuality < 50) return Colors.green;
    if (airQuality < 100) return Colors.lightGreen;
    if (airQuality < 150) return Colors.orange;
    return Colors.red;
  }

  String get crowdLevelStatus {
    if (crowdLevel < 10) return 'Faible';
    if (crowdLevel < 30) return 'Modéré';
    return 'Élevé';
  }

  Color get crowdLevelColor {
    if (crowdLevel < 10) return Colors.green;
    if (crowdLevel < 30) return Colors.orange;
    return Colors.red;
  }
}