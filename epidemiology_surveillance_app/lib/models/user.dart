import 'package:json_annotation/json_annotation.dart';

part 'user.g.dart';

@JsonSerializable()
class User {
  final String publicToken;
  final String privateKey;
  final String deviceId;
  final DateTime createdAt;
  final bool isAnonymous;
  final bool isInvisible;

  User({
    required this.publicToken,
    required this.privateKey,
    required this.deviceId,
    required this.createdAt,
    this.isAnonymous = true,
    this.isInvisible = false,
  });

  factory User.fromJson(Map<String, dynamic> json) => _$UserFromJson(json);
  Map<String, dynamic> toJson() => _$UserToJson(this);

  String get displayToken => publicToken.substring(0, 8);
}