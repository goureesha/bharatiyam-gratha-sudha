import 'package:cloud_firestore/cloud_firestore.dart';

DateTime? _parseTs(dynamic value) {
  if (value == null) return null;
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
  if (value is String) return DateTime.tryParse(value);
  return null;
}

List<String> _parseStringList(dynamic value) {
  if (value is List) {
    return value.map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
  }
  return const [];
}

class PurohitSevaConfig {
  final String adminPhone;
  final int maxWorkDistricts;
  final int urgentHours;
  final int phoneRetentionDays;
  final int logRetentionDays;
  final int dailyDirectoryPhoneViews;
  final List<String> adminInboxUids;

  const PurohitSevaConfig({
    this.adminPhone = '',
    this.maxWorkDistricts = 5,
    this.urgentHours = 48,
    this.phoneRetentionDays = 7,
    this.logRetentionDays = 90,
    this.dailyDirectoryPhoneViews = 30,
    this.adminInboxUids = const [],
  });

  factory PurohitSevaConfig.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const PurohitSevaConfig();
    return PurohitSevaConfig(
      adminPhone: (map['adminPhone'] ?? '').toString().trim(),
      maxWorkDistricts: (map['maxWorkDistricts'] as num?)?.toInt() ?? 5,
      urgentHours: (map['urgentHours'] as num?)?.toInt() ?? 48,
      phoneRetentionDays: (map['phoneRetentionDays'] as num?)?.toInt() ?? 7,
      logRetentionDays: (map['logRetentionDays'] as num?)?.toInt() ?? 90,
      dailyDirectoryPhoneViews:
          (map['dailyDirectoryPhoneViews'] as num?)?.toInt() ?? 30,
      adminInboxUids: _parseStringList(map['adminInboxUids']),
    );
  }

  Map<String, dynamic> toMap() => {
        'adminPhone': adminPhone,
        'maxWorkDistricts': maxWorkDistricts.clamp(1, 5),
        'urgentHours': urgentHours,
        'phoneRetentionDays': phoneRetentionDays,
        'logRetentionDays': logRetentionDays,
        'dailyDirectoryPhoneViews': dailyDirectoryPhoneViews,
        if (adminInboxUids.isNotEmpty) 'adminInboxUids': adminInboxUids,
        'updatedAt': FieldValue.serverTimestamp(),
      };
}

class PurohitProfile {
  final String uid;
  final String email;
  final String name;
  final String phone;
  final String? photoUrl;
  final String homeDistrict;
  final List<String> workDistricts;
  final String town;
  final String shakha;
  final List<String> languages;
  final List<String> poojas;
  final bool online;
  final int experienceYears;
  final String bio;
  final String status; // pending | active | suspended
  final bool phoneConsent;
  final int ratingSum;
  final int ratingCount;
  final int jobsDone;
  final int cancellations;
  final int peerRatingSum;
  final int peerRatingCount;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const PurohitProfile({
    required this.uid,
    required this.email,
    required this.name,
    required this.phone,
    this.photoUrl,
    required this.homeDistrict,
    required this.workDistricts,
    this.town = '',
    this.shakha = 'RIGVEDA',
    this.languages = const ['kn'],
    this.poojas = const [],
    this.online = false,
    this.experienceYears = 0,
    this.bio = '',
    this.status = 'pending',
    this.phoneConsent = true,
    this.ratingSum = 0,
    this.ratingCount = 0,
    this.jobsDone = 0,
    this.cancellations = 0,
    this.peerRatingSum = 0,
    this.peerRatingCount = 0,
    this.createdAt,
    this.updatedAt,
  });

  double get avgRating => ratingCount == 0 ? 0.0 : ratingSum / ratingCount;

  double get bayesianRating => (ratingSum + 12.0) / (ratingCount + 3);

  double get peerAvgRating =>
      peerRatingCount == 0 ? 0.0 : peerRatingSum / peerRatingCount;

  double get rankingScore {
    final cappedJobs = jobsDone > 50 ? 50 : jobsDone;
    return (bayesianRating * 20.0) + cappedJobs - (15.0 * cancellations);
  }

  bool get isActive => status == 'active';
  bool get isPending => status == 'pending';
  bool get isSuspended => status == 'suspended';

  bool coversJob(ClientJob job) {
    if (job.isOnline && online) return true;
    return workDistricts.contains(job.district);
  }

  bool coversDistrict(String district) => workDistricts.contains(district);

  factory PurohitProfile.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return PurohitProfile(
      uid: doc.id,
      email: (d['email'] ?? '').toString().toLowerCase(),
      name: (d['name'] ?? '').toString(),
      phone: (d['phone'] ?? '').toString(),
      photoUrl: d['photoUrl'] as String?,
      homeDistrict: (d['homeDistrict'] ?? '').toString(),
      workDistricts: _parseStringList(d['workDistricts']),
      town: (d['town'] ?? '').toString(),
      shakha: (d['shakha'] ?? 'RIGVEDA').toString(),
      languages: _parseStringList(d['languages']),
      poojas: _parseStringList(d['poojas']),
      online: d['online'] == true,
      experienceYears: (d['experienceYears'] as num?)?.toInt() ?? 0,
      bio: (d['bio'] ?? '').toString(),
      status: (d['status'] ?? 'pending').toString(),
      phoneConsent: d['phoneConsent'] == true,
      ratingSum: (d['ratingSum'] as num?)?.toInt() ?? 0,
      ratingCount: (d['ratingCount'] as num?)?.toInt() ?? 0,
      jobsDone: (d['jobsDone'] as num?)?.toInt() ?? 0,
      cancellations: (d['cancellations'] as num?)?.toInt() ?? 0,
      peerRatingSum: (d['peerRatingSum'] as num?)?.toInt() ?? 0,
      peerRatingCount: (d['peerRatingCount'] as num?)?.toInt() ?? 0,
      createdAt: _parseTs(d['createdAt']),
      updatedAt: _parseTs(d['updatedAt']),
    );
  }

  Map<String, dynamic> toBackupJson() => {
        'uid': uid,
        'email': email,
        'name': name,
        'phone': phone,
        'homeDistrict': homeDistrict,
        'workDistricts': workDistricts,
        'town': town,
        'shakha': shakha,
        'languages': languages,
        'poojas': poojas,
        'online': online,
        'experienceYears': experienceYears,
        'bio': bio,
        'status': status,
        'jobsDone': jobsDone,
        'avgRating': avgRating,
        'peerAvgRating': peerAvgRating,
      };
}

class ClientJob {
  final String id;
  final String clientUid;
  final String clientName;
  final String poojaCode;
  final String otherText;
  final String mode; // in_person | online
  final DateTime poojaDate;
  final String timeLabel;
  final bool urgent;
  final String district;
  final String town;
  final int purohitsNeeded;
  final String preferredLang;
  final String notes;
  final String status; // open | filled | cancelled | expired
  final String? filledBy;
  final String? filledByName;
  final bool purohitCancelled;
  final bool rated;
  final DateTime? createdAt;

  const ClientJob({
    required this.id,
    required this.clientUid,
    required this.clientName,
    required this.poojaCode,
    this.otherText = '',
    this.mode = 'in_person',
    required this.poojaDate,
    this.timeLabel = '',
    this.urgent = false,
    required this.district,
    this.town = '',
    this.purohitsNeeded = 1,
    this.preferredLang = 'kn',
    this.notes = '',
    this.status = 'open',
    this.filledBy,
    this.filledByName,
    this.purohitCancelled = false,
    this.rated = false,
    this.createdAt,
  });

  bool get isOnline => mode == 'online';
  bool get isOpen => status == 'open';

  bool get isPastDate {
    final endOfPoojaDay = DateTime(
      poojaDate.year,
      poojaDate.month,
      poojaDate.day,
      23,
      59,
      59,
    );
    return DateTime.now().isAfter(endOfPoojaDay);
  }

  factory ClientJob.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return ClientJob(
      id: doc.id,
      clientUid: (d['clientUid'] ?? '').toString(),
      clientName: (d['clientName'] ?? '').toString(),
      poojaCode: (d['poojaCode'] ?? 'OTHER').toString(),
      otherText: (d['otherText'] ?? '').toString(),
      mode: (d['mode'] ?? 'in_person').toString(),
      poojaDate: _parseTs(d['poojaDate']) ?? DateTime.now(),
      timeLabel: (d['timeLabel'] ?? '').toString(),
      urgent: d['urgent'] == true,
      district: (d['district'] ?? '').toString(),
      town: (d['town'] ?? '').toString(),
      purohitsNeeded: (d['purohitsNeeded'] as num?)?.toInt() ?? 1,
      preferredLang: (d['preferredLang'] ?? 'kn').toString(),
      notes: (d['notes'] ?? '').toString(),
      status: (d['status'] ?? 'open').toString(),
      filledBy: d['filledBy'] as String?,
      filledByName: d['filledByName'] as String?,
      purohitCancelled: d['purohitCancelled'] == true,
      rated: d['rated'] == true,
      createdAt: _parseTs(d['createdAt']),
    );
  }

  Map<String, dynamic> toBackupJson() => {
        'id': id,
        'poojaCode': poojaCode,
        'otherText': otherText,
        'mode': mode,
        'poojaDate': poojaDate.toIso8601String(),
        'district': district,
        'town': town,
        'urgent': urgent,
        'status': status,
        'filledByName': filledByName,
      };
}

class JobPrivateDetails {
  final String jobId;
  final String clientUid;
  final String clientName;
  final String phone;
  final String address;
  final DateTime deleteAfter;

  const JobPrivateDetails({
    required this.jobId,
    required this.clientUid,
    required this.clientName,
    required this.phone,
    this.address = '',
    required this.deleteAfter,
  });

  factory JobPrivateDetails.fromDoc(
      DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return JobPrivateDetails(
      jobId: doc.id,
      clientUid: (d['clientUid'] ?? '').toString(),
      clientName: (d['clientName'] ?? '').toString(),
      phone: (d['phone'] ?? '').toString(),
      address: (d['address'] ?? '').toString(),
      deleteAfter:
          _parseTs(d['deleteAfter']) ?? DateTime.now().add(const Duration(days: 7)),
    );
  }
}

class JobContactRecord {
  final String purohitUid;
  final String purohitName;
  final String purohitEmail;
  final String type; // call | whatsapp
  final DateTime? at;

  const JobContactRecord({
    required this.purohitUid,
    required this.purohitName,
    this.purohitEmail = '',
    required this.type,
    this.at,
  });

  factory JobContactRecord.fromDoc(
      DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return JobContactRecord(
      purohitUid: doc.id,
      purohitName: (d['purohitName'] ?? '').toString(),
      purohitEmail: (d['purohitEmail'] ?? '').toString(),
      type: (d['type'] ?? 'call').toString(),
      at: _parseTs(d['at']),
    );
  }
}

class PurohitReview {
  final String id;
  final String jobId;
  final String fromUid;
  final String fromName;
  final String toUid;
  final int stars;
  final String text;
  final String type; // client | peer
  final DateTime? createdAt;

  const PurohitReview({
    required this.id,
    required this.jobId,
    required this.fromUid,
    required this.fromName,
    required this.toUid,
    required this.stars,
    this.text = '',
    this.type = 'client',
    this.createdAt,
  });

  factory PurohitReview.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return PurohitReview(
      id: doc.id,
      jobId: (d['jobId'] ?? '').toString(),
      fromUid: (d['fromUid'] ?? '').toString(),
      fromName: (d['fromName'] ?? '').toString(),
      toUid: (d['toUid'] ?? '').toString(),
      stars: (d['stars'] as num?)?.toInt() ?? 5,
      text: (d['text'] ?? '').toString(),
      type: (d['type'] ?? 'client').toString(),
      createdAt: _parseTs(d['createdAt']),
    );
  }
}

class ClientFlag {
  final String id;
  final String clientUid;
  final String clientName;
  final String byPurohitUid;
  final String byPurohitName;
  final String jobId;
  final String reason;
  final String note;
  final bool removed;
  final DateTime? createdAt;

  const ClientFlag({
    required this.id,
    required this.clientUid,
    this.clientName = '',
    required this.byPurohitUid,
    required this.byPurohitName,
    required this.jobId,
    required this.reason,
    this.note = '',
    this.removed = false,
    this.createdAt,
  });

  factory ClientFlag.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return ClientFlag(
      id: doc.id,
      clientUid: (d['clientUid'] ?? '').toString(),
      clientName: (d['clientName'] ?? '').toString(),
      byPurohitUid: (d['byPurohitUid'] ?? '').toString(),
      byPurohitName: (d['byPurohitName'] ?? '').toString(),
      jobId: (d['jobId'] ?? '').toString(),
      reason: (d['reason'] ?? '').toString(),
      note: (d['note'] ?? '').toString(),
      removed: d['removed'] == true,
      createdAt: _parseTs(d['createdAt']),
    );
  }
}

class AvailabilitySlot {
  final String id;
  final String purohitUid;
  final String purohitName;
  final DateTime start;
  final DateTime end;
  final String district;
  final int travelKm;
  final bool online;
  final String state; // free | booked | blocked
  final String? refId;
  final String? refTitle;

  const AvailabilitySlot({
    required this.id,
    required this.purohitUid,
    this.purohitName = '',
    required this.start,
    required this.end,
    required this.district,
    this.travelKm = 30,
    this.online = false,
    this.state = 'free',
    this.refId,
    this.refTitle,
  });

  factory AvailabilitySlot.fromDoc(
      DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return AvailabilitySlot(
      id: doc.id,
      purohitUid: (d['purohitUid'] ?? '').toString(),
      purohitName: (d['purohitName'] ?? '').toString(),
      start: _parseTs(d['start']) ?? DateTime.now(),
      end: _parseTs(d['end']) ?? DateTime.now().add(const Duration(hours: 3)),
      district: (d['district'] ?? '').toString(),
      travelKm: (d['travelKm'] as num?)?.toInt() ?? 30,
      online: d['online'] == true,
      state: (d['state'] ?? 'free').toString(),
      refId: d['refId'] as String?,
      refTitle: d['refTitle'] as String?,
    );
  }

  Map<String, dynamic> toBackupJson() => {
        'start': start.toIso8601String(),
        'end': end.toIso8601String(),
        'district': district,
        'travelKm': travelKm,
        'online': online,
        'state': state,
        'refTitle': refTitle,
      };
}

class PeerRequest {
  final String id;
  final String posterUid;
  final String posterName;
  final String poojaCode;
  final String otherText;
  final String skillsNeeded;
  final int positions;
  final int approvedCount;
  final String district;
  final String town;
  final String venue;
  final DateTime start;
  final DateTime end;
  final String payPerPerson;
  final String travelFood;
  final String notes;
  final bool urgent;
  final String status; // open | filled | expired
  final DateTime? createdAt;

  const PeerRequest({
    required this.id,
    required this.posterUid,
    required this.posterName,
    required this.poojaCode,
    this.otherText = '',
    this.skillsNeeded = '',
    required this.positions,
    this.approvedCount = 0,
    required this.district,
    this.town = '',
    this.venue = '',
    required this.start,
    required this.end,
    this.payPerPerson = '',
    this.travelFood = '',
    this.notes = '',
    this.urgent = false,
    this.status = 'open',
    this.createdAt,
  });

  bool get isOpen => status == 'open' && approvedCount < positions;
  int get remainingPositions =>
      (positions - approvedCount).clamp(0, positions);

  factory PeerRequest.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return PeerRequest(
      id: doc.id,
      posterUid: (d['posterUid'] ?? '').toString(),
      posterName: (d['posterName'] ?? '').toString(),
      poojaCode: (d['poojaCode'] ?? 'OTHER').toString(),
      otherText: (d['otherText'] ?? '').toString(),
      skillsNeeded: (d['skillsNeeded'] ?? '').toString(),
      positions: (d['positions'] as num?)?.toInt() ?? 1,
      approvedCount: (d['approvedCount'] as num?)?.toInt() ?? 0,
      district: (d['district'] ?? '').toString(),
      town: (d['town'] ?? '').toString(),
      venue: (d['venue'] ?? '').toString(),
      start: _parseTs(d['start']) ?? DateTime.now(),
      end: _parseTs(d['end']) ?? DateTime.now().add(const Duration(hours: 3)),
      payPerPerson: (d['payPerPerson'] ?? '').toString(),
      travelFood: (d['travelFood'] ?? '').toString(),
      notes: (d['notes'] ?? '').toString(),
      urgent: d['urgent'] == true,
      status: (d['status'] ?? 'open').toString(),
      createdAt: _parseTs(d['createdAt']),
    );
  }
}

class PeerResponse {
  final String purohitUid;
  final String purohitName;
  final String purohitEmail;
  final String shakha;
  final String district;
  final double peerRatingAvg;
  final int jobsDone;
  final String message;
  final String status; // interested | approved | not_selected | withdrawn
  final DateTime? createdAt;
  final DateTime? approvedAt;

  const PeerResponse({
    required this.purohitUid,
    required this.purohitName,
    this.purohitEmail = '',
    this.shakha = '',
    this.district = '',
    this.peerRatingAvg = 0.0,
    this.jobsDone = 0,
    this.message = '',
    this.status = 'interested',
    this.createdAt,
    this.approvedAt,
  });

  bool get isApproved => status == 'approved';

  factory PeerResponse.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return PeerResponse(
      purohitUid: doc.id,
      purohitName: (d['purohitName'] ?? '').toString(),
      purohitEmail: (d['purohitEmail'] ?? '').toString(),
      shakha: (d['shakha'] ?? '').toString(),
      district: (d['district'] ?? '').toString(),
      peerRatingAvg: (d['peerRatingAvg'] as num?)?.toDouble() ?? 0.0,
      jobsDone: (d['jobsDone'] as num?)?.toInt() ?? 0,
      message: (d['message'] ?? '').toString(),
      status: (d['status'] ?? 'interested').toString(),
      createdAt: _parseTs(d['createdAt']),
      approvedAt: _parseTs(d['approvedAt']),
    );
  }
}

class InboxNotification {
  final String id;
  final String title;
  final String body;
  final String type;
  final String? refId;
  final bool read;
  final DateTime? createdAt;

  const InboxNotification({
    required this.id,
    required this.title,
    required this.body,
    this.type = 'general',
    this.refId,
    this.read = false,
    this.createdAt,
  });

  factory InboxNotification.fromDoc(
      DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return InboxNotification(
      id: doc.id,
      title: (d['title'] ?? '').toString(),
      body: (d['body'] ?? '').toString(),
      type: (d['type'] ?? 'general').toString(),
      refId: d['refId'] as String?,
      read: d['read'] == true,
      createdAt: _parseTs(d['createdAt']),
    );
  }
}

class AdminRecord {
  final String uid;
  final String email;
  final String name;
  final String role; // super | admin
  final String addedBy;
  final DateTime? addedAt;

  const AdminRecord({
    required this.uid,
    required this.email,
    this.name = '',
    this.role = 'admin',
    this.addedBy = '',
    this.addedAt,
  });

  factory AdminRecord.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return AdminRecord(
      uid: doc.id,
      email: (d['email'] ?? '').toString(),
      name: (d['name'] ?? '').toString(),
      role: (d['role'] ?? 'admin').toString(),
      addedBy: (d['addedBy'] ?? '').toString(),
      addedAt: _parseTs(d['addedAt']),
    );
  }
}

class ApprovedPurohitRecord {
  final String email;
  final String status; // active | suspended
  final String approvedBy;
  final String note;
  final DateTime? approvedAt;

  const ApprovedPurohitRecord({
    required this.email,
    required this.status,
    this.approvedBy = '',
    this.note = '',
    this.approvedAt,
  });

  factory ApprovedPurohitRecord.fromDoc(
      DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return ApprovedPurohitRecord(
      email: doc.id,
      status: (d['status'] ?? 'active').toString(),
      approvedBy: (d['approvedBy'] ?? '').toString(),
      note: (d['note'] ?? '').toString(),
      approvedAt: _parseTs(d['approvedAt']),
    );
  }
}

class AuditLogEntry {
  final String id;
  final String adminUid;
  final String adminEmail;
  final String action;
  final String target;
  final String details;
  final DateTime? at;

  const AuditLogEntry({
    required this.id,
    required this.adminUid,
    required this.adminEmail,
    required this.action,
    required this.target,
    this.details = '',
    this.at,
  });

  factory AuditLogEntry.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return AuditLogEntry(
      id: doc.id,
      adminUid: (d['adminUid'] ?? '').toString(),
      adminEmail: (d['adminEmail'] ?? '').toString(),
      action: (d['action'] ?? '').toString(),
      target: (d['target'] ?? '').toString(),
      details: (d['details'] ?? '').toString(),
      at: _parseTs(d['at']),
    );
  }
}
