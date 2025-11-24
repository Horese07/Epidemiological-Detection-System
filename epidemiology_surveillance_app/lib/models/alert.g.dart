// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'alert.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Alert _$AlertFromJson(Map<String, dynamic> json) => Alert(
      id: json['id'] as String,
      type: json['type'] as String,
      title: json['title'] as String,
      message: json['message'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
      metadata: json['metadata'] as Map<String, dynamic>,
      isRead: json['isRead'] as bool? ?? false,
      isFalsePositive: json['isFalsePositive'] as bool? ?? false,
    );

Map<String, dynamic> _$AlertToJson(Alert instance) => <String, dynamic>{
      'id': instance.id,
      'type': instance.type,
      'title': instance.title,
      'message': instance.message,
      'timestamp': instance.timestamp.toIso8601String(),
      'metadata': instance.metadata,
      'isRead': instance.isRead,
      'isFalsePositive': instance.isFalsePositive,
    };

EncryptedAlert _$EncryptedAlertFromJson(Map<String, dynamic> json) =>
    EncryptedAlert(
      iv: json['iv'] as String,
      ct: json['ct'] as String,
      ts: json['ts'] as String,
    );

Map<String, dynamic> _$EncryptedAlertToJson(EncryptedAlert instance) =>
    <String, dynamic>{
      'iv': instance.iv,
      'ct': instance.ct,
      'ts': instance.ts,
    };
