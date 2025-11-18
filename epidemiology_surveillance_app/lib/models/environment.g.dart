// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'environment.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

EnvironmentData _$EnvironmentDataFromJson(Map<String, dynamic> json) =>
    EnvironmentData(
      zoneId: json['zoneId'] as String,
      zoneName: json['zoneName'] as String,
      airQuality: (json['airQuality'] as num).toDouble(),
      temperature: (json['temperature'] as num).toDouble(),
      humidity: (json['humidity'] as num).toDouble(),
      crowdLevel: (json['crowdLevel'] as num).toInt(),
      lastUpdate: DateTime.parse(json['lastUpdate'] as String),
    );

Map<String, dynamic> _$EnvironmentDataToJson(EnvironmentData instance) =>
    <String, dynamic>{
      'zoneId': instance.zoneId,
      'zoneName': instance.zoneName,
      'airQuality': instance.airQuality,
      'temperature': instance.temperature,
      'humidity': instance.humidity,
      'crowdLevel': instance.crowdLevel,
      'lastUpdate': instance.lastUpdate.toIso8601String(),
    };
