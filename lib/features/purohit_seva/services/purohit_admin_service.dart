import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/purohit_models.dart';

class CleanupReport {
  final int expiredJobsClosed;
  final int privatePhonesDeleted;
  final int expiredPeerRequestsClosed;
  final int oldAuditLogsDeleted;

  const CleanupReport({
    required this.expiredJobsClosed,
    required this.privatePhonesDeleted,
    required this.expiredPeerRequestsClosed,
    required this.oldAuditLogsDeleted,
  });
}

class PurohitAdminService {
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  Stream<List<QueryDocumentSnapshot<Map<String, dynamic>>>> streamAllUsers() {
    return _db
        .collection('users')
        .limit(500)
        .snapshots()
        .map((s) => s.docs);
  }

  Stream<List<PurohitProfile>> streamAllPurohits() {
    return _db
        .collection('purohit_profiles')
        .limit(500)
        .snapshots()
        .map((s) => s.docs.map(PurohitProfile.fromDoc).toList());
  }

  Stream<List<ApprovedPurohitRecord>> streamApprovedGmails() {
    return _db
        .collection('approved_purohits')
        .limit(500)
        .snapshots()
        .map((s) => s.docs.map(ApprovedPurohitRecord.fromDoc).toList());
  }

  Stream<List<ClientJob>> streamAllJobs() {
    return _db
        .collection('jobs')
        .orderBy('createdAt', descending: true)
        .limit(200)
        .snapshots()
        .map((s) => s.docs.map(ClientJob.fromDoc).toList());
  }

  Stream<List<PeerRequest>> streamAllPeerRequests() {
    return _db
        .collection('peer_requests')
        .orderBy('createdAt', descending: true)
        .limit(200)
        .snapshots()
        .map((s) => s.docs.map(PeerRequest.fromDoc).toList());
  }

  Stream<List<ClientFlag>> streamAllFlags() {
    return _db
        .collection('client_flags')
        .orderBy('createdAt', descending: true)
        .limit(200)
        .snapshots()
        .map((s) => s.docs.map(ClientFlag.fromDoc).toList());
  }

  Stream<List<AdminRecord>> streamAdmins() {
    return _db
        .collection('admins')
        .snapshots()
        .map((s) => s.docs.map(AdminRecord.fromDoc).toList());
  }

  Stream<List<AuditLogEntry>> streamAuditLogs() {
    return _db
        .collection('audit_logs')
        .orderBy('at', descending: true)
        .limit(150)
        .snapshots()
        .map((s) => s.docs.map(AuditLogEntry.fromDoc).toList());
  }

  Stream<PurohitSevaConfig> streamConfig() {
    return _db
        .collection('config')
        .doc('purohit_seva')
        .snapshots()
        .map((s) => PurohitSevaConfig.fromMap(s.data()));
  }

  Future<void> _logAudit({
    required String adminUid,
    required String adminEmail,
    required String action,
    required String target,
    String details = '',
  }) async {
    try {
      await _db.collection('audit_logs').add({
        'adminUid': adminUid,
        'adminEmail': adminEmail,
        'action': action,
        'target': target,
        'details': details,
        'at': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('⚠️ Audit log failed: $e');
    }
  }

  Future<void> approvePurohit({
    required String adminUid,
    required String adminEmail,
    required String purohitEmail,
    String? purohitUid,
    String note = '',
  }) async {
    final normalized = purohitEmail.trim().toLowerCase();
    if (normalized.isEmpty) return;

    final batch = _db.batch();
    batch.set(
      _db.collection('approved_purohits').doc(normalized),
      {
        'status': 'active',
        'approvedBy': adminEmail,
        'note': note.trim(),
        'approvedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );

    if (purohitUid != null && purohitUid.isNotEmpty) {
      batch.update(_db.collection('purohit_profiles').doc(purohitUid), {
        'status': 'active',
        'updatedAt': FieldValue.serverTimestamp(),
      });
      final inboxRef =
          _db.collection('inbox').doc(purohitUid).collection('items').doc();
      batch.set(inboxRef, {
        'title': '🎉 Purohit Account Approved!',
        'body':
            'Your Gmail ($normalized) has been approved by Admin. You can now view jobs and peer requests in your work area.',
        'type': 'approved',
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    await batch.commit();
    await _logAudit(
      adminUid: adminUid,
      adminEmail: adminEmail,
      action: 'APPROVE_PUROHIT',
      target: normalized,
      details: note,
    );
  }

  Future<void> suspendPurohit({
    required String adminUid,
    required String adminEmail,
    required String purohitEmail,
    String? purohitUid,
    String reason = '',
  }) async {
    final normalized = purohitEmail.trim().toLowerCase();
    final batch = _db.batch();
    batch.set(
      _db.collection('approved_purohits').doc(normalized),
      {
        'status': 'suspended',
        'approvedBy': adminEmail,
        'note': reason.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
    if (purohitUid != null && purohitUid.isNotEmpty) {
      batch.update(_db.collection('purohit_profiles').doc(purohitUid), {
        'status': 'suspended',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
    await _logAudit(
      adminUid: adminUid,
      adminEmail: adminEmail,
      action: 'SUSPEND_PUROHIT',
      target: normalized,
      details: reason,
    );
  }

  Future<void> rejectPendingPurohit({
    required String adminUid,
    required String adminEmail,
    required String purohitUid,
    required String purohitEmail,
    String reason = '',
  }) async {
    await _db.collection('purohit_profiles').doc(purohitUid).update({
      'status': 'suspended',
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await _db.collection('inbox').doc(purohitUid).collection('items').add({
      'title': 'Purohit Application Update',
      'body': reason.isNotEmpty
          ? 'Your application was not approved: $reason. Please contact Admin.'
          : 'Your application was not approved. Please contact Admin.',
      'type': 'rejected',
      'read': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await _logAudit(
      adminUid: adminUid,
      adminEmail: adminEmail,
      action: 'REJECT_PUROHIT',
      target: purohitEmail,
      details: reason,
    );
  }

  Future<void> removeApprovedGmail({
    required String adminUid,
    required String adminEmail,
    required String email,
  }) async {
    final normalized = email.trim().toLowerCase();
    await _db.collection('approved_purohits').doc(normalized).delete();
    await _logAudit(
      adminUid: adminUid,
      adminEmail: adminEmail,
      action: 'REMOVE_APPROVED_GMAIL',
      target: normalized,
    );
  }

  Future<void> removeClientFlag({
    required String adminUid,
    required String adminEmail,
    required String flagId,
  }) async {
    await _db.collection('client_flags').doc(flagId).update({
      'removed': true,
      'removedBy': adminEmail,
      'removedAt': FieldValue.serverTimestamp(),
    });
    await _logAudit(
      adminUid: adminUid,
      adminEmail: adminEmail,
      action: 'REMOVE_CLIENT_FLAG',
      target: flagId,
    );
  }

  Future<void> toggleBlockUser({
    required String adminUid,
    required String adminEmail,
    required String targetUid,
    required String targetEmail,
    required bool block,
  }) async {
    await _db.collection('users').doc(targetUid).set({
      'status': block ? 'blocked' : 'active',
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    await _logAudit(
      adminUid: adminUid,
      adminEmail: adminEmail,
      action: block ? 'BLOCK_USER' : 'UNBLOCK_USER',
      target: '$targetEmail ($targetUid)',
    );
  }

  Future<void> removeFakeJob({
    required String adminUid,
    required String adminEmail,
    required ClientJob job,
  }) async {
    final batch = _db.batch();
    batch.update(_db.collection('jobs').doc(job.id), {
      'status': 'cancelled',
      'removedByAdmin': adminEmail,
    });
    batch.delete(_db.collection('jobs_private').doc(job.id));
    batch.set(
      _db.collection('users').doc(job.clientUid),
      {'openJobId': null},
      SetOptions(merge: true),
    );
    await batch.commit();
    await _logAudit(
      adminUid: adminUid,
      adminEmail: adminEmail,
      action: 'REMOVE_JOB',
      target: job.id,
      details: '${job.poojaCode} by ${job.clientName}',
    );
  }

  Future<void> removeFakePeerRequest({
    required String adminUid,
    required String adminEmail,
    required PeerRequest req,
  }) async {
    await _db.collection('peer_requests').doc(req.id).update({
      'status': 'expired',
      'removedByAdmin': adminEmail,
    });
    await _logAudit(
      adminUid: adminUid,
      adminEmail: adminEmail,
      action: 'REMOVE_PEER_REQUEST',
      target: req.id,
      details: '${req.poojaCode} by ${req.posterName}',
    );
  }

  Future<void> addAdmin({
    required String adminUid,
    required String adminEmail,
    required String newAdminUid,
    required String newAdminEmail,
    required String newAdminName,
    required String role, // 'super' | 'admin'
  }) async {
    await _db.collection('admins').doc(newAdminUid.trim()).set({
      'email': newAdminEmail.trim().toLowerCase(),
      'name': newAdminName.trim(),
      'role': role == 'super' ? 'super' : 'admin',
      'addedBy': adminEmail,
      'addedAt': FieldValue.serverTimestamp(),
    });
    await _logAudit(
      adminUid: adminUid,
      adminEmail: adminEmail,
      action: 'ADD_ADMIN',
      target: newAdminEmail.trim().toLowerCase(),
      details: 'role=$role uid=$newAdminUid',
    );
  }

  Future<void> removeAdmin({
    required String adminUid,
    required String adminEmail,
    required String targetUid,
    required String targetEmail,
  }) async {
    await _db.collection('admins').doc(targetUid).delete();
    await _logAudit(
      adminUid: adminUid,
      adminEmail: adminEmail,
      action: 'REMOVE_ADMIN',
      target: '$targetEmail ($targetUid)',
    );
  }

  Future<void> updateConfig({
    required String adminUid,
    required String adminEmail,
    required PurohitSevaConfig config,
  }) async {
    await _db.collection('config').doc('purohit_seva').set(
          config.toMap(),
          SetOptions(merge: true),
        );
    await _logAudit(
      adminUid: adminUid,
      adminEmail: adminEmail,
      action: 'UPDATE_CONFIG',
      target: 'config/purohit_seva',
      details: 'adminPhone=${config.adminPhone}, maxDist=${config.maxWorkDistricts}',
    );
  }

  Future<CleanupReport> runCleanup({
    required String adminUid,
    required String adminEmail,
    required bool isSuperAdmin,
    required PurohitSevaConfig config,
  }) async {
    int expiredJobs = 0;
    int deletedPriv = 0;
    int expiredPeers = 0;
    int deletedLogs = 0;

    final now = DateTime.now();

    // 1. Expire open jobs past their pooja date
    final openJobs = await _db
        .collection('jobs')
        .where('status', isEqualTo: 'open')
        .limit(100)
        .get();
    for (final doc in openJobs.docs) {
      final job = ClientJob.fromDoc(doc);
      if (job.isPastDate) {
        final batch = _db.batch();
        batch.update(doc.reference, {'status': 'expired'});
        batch.set(
          _db.collection('users').doc(job.clientUid),
          {'openJobId': null},
          SetOptions(merge: true),
        );
        await batch.commit();
        expiredJobs++;
      }
    }

    // 2. Delete expired jobs_private documents (past deleteAfter)
    final privSnap = await _db
        .collection('jobs_private')
        .where('deleteAfter', isLessThan: Timestamp.fromDate(now))
        .limit(100)
        .get();
    if (privSnap.docs.isNotEmpty) {
      final batch = _db.batch();
      for (final d in privSnap.docs) {
        batch.delete(d.reference);
        deletedPriv++;
      }
      await batch.commit();
    }

    // 3. Expire open peer requests past end time
    final openPeers = await _db
        .collection('peer_requests')
        .where('status', isEqualTo: 'open')
        .limit(100)
        .get();
    for (final doc in openPeers.docs) {
      final req = PeerRequest.fromDoc(doc);
      if (now.isAfter(req.end)) {
        await doc.reference.update({'status': 'expired'});
        expiredPeers++;
      }
    }

    // 4. Purge audit logs older than logRetentionDays (super admin only)
    if (isSuperAdmin) {
      final cutoff = now.subtract(Duration(days: config.logRetentionDays));
      final oldLogs = await _db
          .collection('audit_logs')
          .where('at', isLessThan: Timestamp.fromDate(cutoff))
          .limit(100)
          .get();
      if (oldLogs.docs.isNotEmpty) {
        final batch = _db.batch();
        for (final d in oldLogs.docs) {
          batch.delete(d.reference);
          deletedLogs++;
        }
        await batch.commit();
      }
    }

    await _logAudit(
      adminUid: adminUid,
      adminEmail: adminEmail,
      action: 'RUN_CLEANUP',
      target: 'system',
      details:
          'expiredJobs=$expiredJobs, deletedPhones=$deletedPriv, expiredPeers=$expiredPeers, purgedLogs=$deletedLogs',
    );

    return CleanupReport(
      expiredJobsClosed: expiredJobs,
      privatePhonesDeleted: deletedPriv,
      expiredPeerRequestsClosed: expiredPeers,
      oldAuditLogsDeleted: deletedLogs,
    );
  }
}
