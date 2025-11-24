// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'contact_detail.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ContactDetail _$ContactDetailFromJson(Map<String, dynamic> json) =>
    ContactDetail(
      contactId: json['contactId'] as String,
      toHash: json['toHash'] as String,
      distanceMeters: json['distanceMeters'] as String,
      posId: json['posId'] as String?,
      detectedAt: json['detectedAt'] as String,
      durationMinutes: (json['durationMinutes'] as num?)?.toDouble(),
      avgDistance: (json['avgDistance'] as num?)?.toDouble(),
      minDistance: (json['minDistance'] as num?)?.toDouble(),
      maxDistance: (json['maxDistance'] as num?)?.toDouble(),
      zoneId: (json['zoneId'] as num?)?.toInt(),
    );

Map<String, dynamic> _$ContactDetailToJson(ContactDetail instance) =>
    <String, dynamic>{
      'contactId': instance.contactId,
      'toHash': instance.toHash,
      'distanceMeters': instance.distanceMeters,
      'posId': instance.posId,
      'detectedAt': instance.detectedAt,
      'durationMinutes': instance.durationMinutes,
      'avgDistance': instance.avgDistance,
      'minDistance': instance.minDistance,
      'maxDistance': instance.maxDistance,
      'zoneId': instance.zoneId,
    };

PatientContactsResponse _$PatientContactsResponseFromJson(
        Map<String, dynamic> json) =>
    PatientContactsResponse(
      fromHash: json['fromHash'] as String,
      totalContacts: (json['totalContacts'] as num).toInt(),
      realContacts: (json['realContacts'] as List<dynamic>)
          .map((e) => ContactDetail.fromJson(e as Map<String, dynamic>))
          .toList(),
      allContacts: (json['allContacts'] as List<dynamic>)
          .map((e) => ContactDetail.fromJson(e as Map<String, dynamic>))
          .toList(),
      summary: ContactSummary.fromJson(json['summary'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$PatientContactsResponseToJson(
        PatientContactsResponse instance) =>
    <String, dynamic>{
      'fromHash': instance.fromHash,
      'totalContacts': instance.totalContacts,
      'realContacts': instance.realContacts,
      'allContacts': instance.allContacts,
      'summary': instance.summary,
    };

ContactSummary _$ContactSummaryFromJson(Map<String, dynamic> json) =>
    ContactSummary(
      totalRealContacts: (json['totalRealContacts'] as num).toInt(),
      totalAllContacts: (json['totalAllContacts'] as num).toInt(),
      uniqueContacts: (json['uniqueContacts'] as num).toInt(),
      averageDistance: (json['averageDistance'] as num).toDouble(),
      zonesInvolved: (json['zonesInvolved'] as List<dynamic>)
          .map((e) => (e as num).toInt())
          .toList(),
    );

Map<String, dynamic> _$ContactSummaryToJson(ContactSummary instance) =>
    <String, dynamic>{
      'totalRealContacts': instance.totalRealContacts,
      'totalAllContacts': instance.totalAllContacts,
      'uniqueContacts': instance.uniqueContacts,
      'averageDistance': instance.averageDistance,
      'zonesInvolved': instance.zonesInvolved,
    };
