// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

User _$UserFromJson(Map<String, dynamic> json) => User(
      publicToken: json['publicToken'] as String,
      privateKey: json['privateKey'] as String,
      deviceId: json['deviceId'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      isAnonymous: json['isAnonymous'] as bool? ?? true,
      isInvisible: json['isInvisible'] as bool? ?? false,
    );

Map<String, dynamic> _$UserToJson(User instance) => <String, dynamic>{
      'publicToken': instance.publicToken,
      'privateKey': instance.privateKey,
      'deviceId': instance.deviceId,
      'createdAt': instance.createdAt.toIso8601String(),
      'isAnonymous': instance.isAnonymous,
      'isInvisible': instance.isInvisible,
    };
