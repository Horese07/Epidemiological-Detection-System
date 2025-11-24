import 'package:json_annotation/json_annotation.dart';

part 'contact_detail.g.dart';

@JsonSerializable()
class ContactDetail {
  final String contactId;
  final String toHash;
  final String distanceMeters;
  final String? posId;
  final String detectedAt;
  final double? durationMinutes;
  final double? avgDistance;
  final double? minDistance;
  final double? maxDistance;
  final int? zoneId;

  ContactDetail({
    required this.contactId,
    required this.toHash,
    required this.distanceMeters,
    this.posId,
    required this.detectedAt,
    this.durationMinutes,
    this.avgDistance,
    this.minDistance,
    this.maxDistance,
    this.zoneId,
  });

  factory ContactDetail.fromJson(Map<String, dynamic> json) =>
      _$ContactDetailFromJson(json);
  Map<String, dynamic> toJson() => _$ContactDetailToJson(this);
}

@JsonSerializable()
class PatientContactsResponse {
  final String fromHash;
  final int totalContacts;
  final List<ContactDetail> realContacts;
  final List<ContactDetail> allContacts;
  final ContactSummary summary;

  PatientContactsResponse({
    required this.fromHash,
    required this.totalContacts,
    required this.realContacts,
    required this.allContacts,
    required this.summary,
  });

  factory PatientContactsResponse.fromJson(Map<String, dynamic> json) =>
      _$PatientContactsResponseFromJson(json);
  Map<String, dynamic> toJson() => _$PatientContactsResponseToJson(this);
}

@JsonSerializable()
class ContactSummary {
  final int totalRealContacts;
  final int totalAllContacts;
  final int uniqueContacts;
  final double averageDistance;
  final List<int> zonesInvolved;

  ContactSummary({
    required this.totalRealContacts,
    required this.totalAllContacts,
    required this.uniqueContacts,
    required this.averageDistance,
    required this.zonesInvolved,
  });

  factory ContactSummary.fromJson(Map<String, dynamic> json) =>
      _$ContactSummaryFromJson(json);
  Map<String, dynamic> toJson() => _$ContactSummaryToJson(this);
}

