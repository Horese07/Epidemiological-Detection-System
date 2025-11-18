import 'package:json_annotation/json_annotation.dart';

part 'alert.g.dart';

@JsonSerializable()
class Alert {
  final String id;
  final String type;
  final String title;
  final String message;
  final DateTime timestamp;
  final Map<String, dynamic> metadata;
  bool isRead;
  bool isFalsePositive;

  Alert({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.timestamp,
    required this.metadata,
    this.isRead = false,
    this.isFalsePositive = false,
  });

  factory Alert.fromJson(Map<String, dynamic> json) => _$AlertFromJson(json);
  Map<String, dynamic> toJson() => _$AlertToJson(this);

  String get formattedTimestamp {
    return '${timestamp.day.toString().padLeft(2, '0')}/${timestamp.month.toString().padLeft(2, '0')}/${timestamp.year} à ${timestamp.hour.toString().padLeft(2, '0')}h${timestamp.minute.toString().padLeft(2, '0')}';
  }
}

@JsonSerializable()
class EncryptedAlert {
  final String iv;
  final String ct;
  final String ts;

  EncryptedAlert({
    required this.iv,
    required this.ct,
    required this.ts,
  });

  factory EncryptedAlert.fromJson(Map<String, dynamic> json) => _$EncryptedAlertFromJson(json);
  Map<String, dynamic> toJson() => _$EncryptedAlertToJson(this);
}