// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'crowd_place.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CrowdPlace _$CrowdPlaceFromJson(Map<String, dynamic> json) => CrowdPlace(
      id: json['id'] as String,
      name: json['name'] as String,
      location: json['location'] as String,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      maxCapacity: (json['maxCapacity'] as num).toInt(),
      currentCount: (json['currentCount'] as num).toInt(),
      crowdLevel: json['crowdLevel'] as String,
      crowdPercentage: (json['crowdPercentage'] as num).toDouble(),
      timestamp: DateTime.parse(json['timestamp'] as String),
      description: json['description'] as String?,
    );

Map<String, dynamic> _$CrowdPlaceToJson(CrowdPlace instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'location': instance.location,
      'latitude': instance.latitude,
      'longitude': instance.longitude,
      'maxCapacity': instance.maxCapacity,
      'currentCount': instance.currentCount,
      'crowdLevel': instance.crowdLevel,
      'crowdPercentage': instance.crowdPercentage,
      'timestamp': instance.timestamp.toIso8601String(),
      'description': instance.description,
    };
