import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/karnataka_districts.dart';
import '../data/pooja_master_data.dart';
import '../models/purohit_models.dart';
import '../utils/contact_launcher.dart';

class PurohitSevaService extends ChangeNotifier {
  static const Set<String> bootstrapSuperAdmins = {
    'goureesha@gmail.com',
    'goureesh3690@gmail.com',
  };

  static const _kActiveRolePrefix = 'purohit_active_role_';

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  SharedPreferences? _prefs;
  String? _uid;
  String? _email;
  String? _displayName;
  String? _photoUrl;

  String? _activeRole; // 'client' | 'purohit' | null
  List<String> _roles = const [];
  String? _openJobId;
  bool _isBlocked = false;
  bool _isAdmin = false;
  bool _isSuperAdmin = false;
  String? _approvalStatus; // null | 'active' | 'suspended'
  PurohitProfile? _myProfile;
  PurohitSevaConfig _config = const PurohitSevaConfig();
  int _unreadInboxCount = 0;
  bool _isLoading = false;
  String? _error;

  StreamSubscription? _userSub;
  StreamSubscription? _profileSub;
  StreamSubscription? _approvalSub;
  StreamSubscription? _adminSub;
  StreamSubscription? _configSub;
  StreamSubscription? _inboxSub;

  String? get uid => _uid;
  String? get email => _email;
  String? get displayName => _displayName;
  String? get photoUrl => _photoUrl;
  String? get activeRole => _activeRole;
  List<String> get roles => List.unmodifiable(_roles);
  String? get openJobId => _openJobId;
  bool get hasOpenJob => _openJobId != null && _openJobId!.isNotEmpty;
  bool get isBlocked => _isBlocked;
  bool get isAdmin => _isAdmin;
  bool get isSuperAdmin => _isSuperAdmin;
  bool get isApprovedPurohit => _approvalStatus == 'active';
  bool get isSuspendedPurohit =>
      _approvalStatus == 'suspended' || (_myProfile?.isSuspended ?? false);
  PurohitProfile? get myProfile => _myProfile;
  PurohitSevaConfig get config => _config;
  int get unreadInboxCount => _unreadInboxCount;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  void attachUser({
    String? uid,
    String? email,
    String? displayName,
    String? photoUrl,
  }) {
    final normalizedEmail = email?.trim().toLowerCase();
    if (_uid == uid && _email == normalizedEmail) {
      _displayName = displayName ?? _displayName;
      _photoUrl = photoUrl ?? _photoUrl;
      return;
    }

    _cancelStreams();
    _uid = uid;
    _email = normalizedEmail;
    _displayName = displayName;
    _photoUrl = photoUrl;
    _roles = const [];
    _openJobId = null;
    _isBlocked = false;
    _myProfile = null;
    _approvalStatus = null;
    _unreadInboxCount = 0;
    _error = null;

    final isBootstrap =
        normalizedEmail != null && bootstrapSuperAdmins.contains(normalizedEmail);
    _isAdmin = isBootstrap;
    _isSuperAdmin = isBootstrap;

    if (uid == null || Firebase.apps.isEmpty) {
      _activeRole = null;
      notifyListeners();
      return;
    }

    _activeRole = _prefs?.getString('$_kActiveRolePrefix$uid');
    _startStreams(uid, normalizedEmail, isBootstrap);
    unawaited(runLazyClientCleanup(uid));
    notifyListeners();
  }

  void _cancelStreams() {
    _userSub?.cancel();
    _profileSub?.cancel();
    _approvalSub?.cancel();
    _adminSub?.cancel();
    _configSub?.cancel();
    _inboxSub?.cancel();
  }

  void _startStreams(String uid, String? emailLower, bool isBootstrap) {
    _configSub = _db
        .collection('config')
        .doc('purohit_seva')
        .snapshots()
        .listen((snap) {
      _config = PurohitSevaConfig.fromMap(snap.data());
      notifyListeners();
    }, onError: (e) {
      debugPrint('⚠️ Config stream error: $e');
    });

    _userSub = _db.collection('users').doc(uid).snapshots().listen((snap) {
      final d = snap.data();
      if (d != null) {
        final rawRoles = d['roles'];
        _roles = rawRoles is List
            ? rawRoles.map((e) => e.toString()).toList()
            : const [];
        final oj = d['openJobId'];
        _openJobId = (oj is String && oj.isNotEmpty) ? oj : null;
        _isBlocked = (d['status'] ?? 'active') == 'blocked';
        if (_activeRole == null && _roles.isNotEmpty) {
          _activeRole = _roles.first;
        }
      }
      notifyListeners();
    }, onError: (e) {
      debugPrint('⚠️ User stream error: $e');
    });

    _profileSub = _db
        .collection('purohit_profiles')
        .doc(uid)
        .snapshots()
        .listen((snap) {
      if (snap.exists && snap.data() != null) {
        _myProfile = PurohitProfile.fromDoc(snap);
        // Auto-promote profile status if Gmail is pre-approved
        if (_myProfile!.isPending && _approvalStatus == 'active') {
          unawaited(_promoteOwnProfileToActive());
        }
      } else {
        _myProfile = null;
      }
      notifyListeners();
    }, onError: (e) {
      debugPrint('⚠️ Purohit profile stream error: $e');
    });

    if (emailLower != null && emailLower.isNotEmpty) {
      _approvalSub = _db
          .collection('approved_purohits')
          .doc(emailLower)
          .snapshots()
          .listen((snap) {
        if (snap.exists && snap.data() != null) {
          _approvalStatus = (snap.data()!['status'] ?? 'active').toString();
          if (_approvalStatus == 'active' &&
              _myProfile != null &&
              _myProfile!.isPending) {
            unawaited(_promoteOwnProfileToActive());
          }
        } else {
          _approvalStatus = null;
        }
        notifyListeners();
      }, onError: (e) {
        debugPrint('⚠️ Approval stream error: $e');
      });
    }

    _adminSub = _db.collection('admins').doc(uid).snapshots().listen((snap) {
      if (snap.exists && snap.data() != null) {
        _isAdmin = true;
        final role = (snap.data()!['role'] ?? 'admin').toString();
        _isSuperAdmin = isBootstrap || role == 'super';
      } else {
        _isAdmin = isBootstrap;
        _isSuperAdmin = isBootstrap;
      }
      notifyListeners();
    }, onError: (_) {
      _isAdmin = isBootstrap;
      _isSuperAdmin = isBootstrap;
    });

    _inboxSub = _db
        .collection('inbox')
        .doc(uid)
        .collection('items')
        .where('read', isEqualTo: false)
        .limit(30)
        .snapshots()
        .listen((snap) {
      _unreadInboxCount = snap.docs.length;
      notifyListeners();
    }, onError: (_) {});
  }

  Future<void> _promoteOwnProfileToActive() async {
    if (_uid == null) return;
    try {
      await _db.collection('purohit_profiles').doc(_uid).update({
        'status': 'active',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('⚠️ Auto-activate profile failed: $e');
    }
  }

  Future<void> refreshApprovalStatus() async {
    if (_uid == null || _email == null || Firebase.apps.isEmpty) return;
    _isLoading = true;
    notifyListeners();
    try {
      final snap =
          await _db.collection('approved_purohits').doc(_email).get();
      if (snap.exists && snap.data() != null) {
        _approvalStatus = (snap.data()!['status'] ?? 'active').toString();
        if (_approvalStatus == 'active' &&
            _myProfile != null &&
            _myProfile!.isPending) {
          await _promoteOwnProfileToActive();
        }
      } else {
        _approvalStatus = null;
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> selectRole(String role) async {
    if (_uid == null) return;
    if (role != 'client' && role != 'purohit') return;
    _activeRole = role;
    await _prefs?.setString('$_kActiveRolePrefix$_uid', role);
    final updatedRoles = {..._roles, role}.toList();
    _roles = updatedRoles;
    notifyListeners();

    if (Firebase.apps.isEmpty) return;
    try {
      await _db.collection('users').doc(_uid).set({
        'roles': updatedRoles,
        'consentVersion': 'v1_dpdp_2026',
        'consentAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('⚠️ Failed saving role: $e');
    }
  }

  // ── Purohit Profile Setup ────────────────────────────────────────────────
  Future<bool> savePurohitProfile({
    required String name,
    required String phone,
    required String homeDistrict,
    required List<String> workDistricts,
    required String town,
    required String shakha,
    required List<String> languages,
    required List<String> poojas,
    required bool online,
    required int experienceYears,
    required String bio,
    required bool phoneConsent,
  }) async {
    if (_uid == null || _email == null) return false;
    final maxD = _config.maxWorkDistricts.clamp(1, 5);
    final mergedDistricts = <String>[
      homeDistrict,
      ...workDistricts.where((d) => d != homeDistrict),
    ].take(maxD).toList();

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final isFirstCreate = _myProfile == null;
      final approvalSnap =
          await _db.collection('approved_purohits').doc(_email).get();
      final preApproved = approvalSnap.exists &&
          (approvalSnap.data()?['status'] ?? 'active') == 'active';
      final nextStatus = _myProfile?.isSuspended == true
          ? 'suspended'
          : (preApproved ? 'active' : (_myProfile?.status ?? 'pending'));

      final docRef = _db.collection('purohit_profiles').doc(_uid);
      final data = <String, dynamic>{
        'email': _email,
        'name': name.trim(),
        'phone': phone.trim(),
        if (_photoUrl != null) 'photoUrl': _photoUrl,
        'homeDistrict': homeDistrict,
        'workDistricts': mergedDistricts,
        'town': town.trim(),
        'shakha': shakha,
        'languages': languages.isEmpty ? ['kn'] : languages,
        'poojas': poojas,
        'online': online,
        'experienceYears': experienceYears.clamp(0, 80),
        'bio': bio.trim(),
        'phoneConsent': phoneConsent,
        'status': nextStatus,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (isFirstCreate) {
        data['ratingSum'] = 0;
        data['ratingCount'] = 0;
        data['jobsDone'] = 0;
        data['cancellations'] = 0;
        data['peerRatingSum'] = 0;
        data['peerRatingCount'] = 0;
        data['createdAt'] = FieldValue.serverTimestamp();
        await docRef.set(data);
      } else {
        await docRef.update(data);
      }

      // Ensure user has purohit role
      await selectRole('purohit');

      // Notify admins when a new pending purohit applies
      if (isFirstCreate && !preApproved) {
        unawaited(_notifyAdmins(
          title: 'New Purohit Approval Request',
          body:
              '${name.trim()} ($_email) · ${KarnatakaDistricts.labelFor(homeDistrict, 'en')} · $phone',
          type: 'purohit_pending',
          refId: _uid,
        ));
      }
      return true;
    } catch (e) {
      _error = 'Failed to save purohit profile: $e';
      debugPrint('❌ $_error');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ── Client Job Posting & Management ──────────────────────────────────────
  Future<String?> postClientJob({
    required String clientName,
    required String poojaCode,
    required String otherText,
    required String mode,
    required DateTime poojaDate,
    required String timeLabel,
    required bool urgent,
    required String district,
    required String town,
    required String exactAddress,
    required String phone,
    required int purohitsNeeded,
    required String preferredLang,
    required String notes,
  }) async {
    if (_uid == null) return null;
    if (hasOpenJob) {
      _error = 'You already have an open job. Please close or cancel it first.';
      notifyListeners();
      return null;
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final jobRef = _db.collection('jobs').doc();
      final privateRef = _db.collection('jobs_private').doc(jobRef.id);
      final userRef = _db.collection('users').doc(_uid);

      final deleteAfter = poojaDate.add(
        Duration(days: _config.phoneRetentionDays),
      );

      final batch = _db.batch();
      batch.set(jobRef, {
        'clientUid': _uid,
        'clientName': clientName.trim(),
        'poojaCode': poojaCode,
        'otherText': otherText.trim(),
        'mode': mode,
        'poojaDate': Timestamp.fromDate(poojaDate),
        'timeLabel': timeLabel.trim(),
        'urgent': urgent,
        'district': district,
        'town': town.trim(),
        'purohitsNeeded': purohitsNeeded.clamp(1, 20),
        'preferredLang': preferredLang,
        'notes': notes.trim(),
        'status': 'open',
        'purohitCancelled': false,
        'rated': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

      batch.set(privateRef, {
        'clientUid': _uid,
        'clientName': clientName.trim(),
        'phone': phone.trim(),
        'address': exactAddress.trim(),
        'deleteAfter': Timestamp.fromDate(deleteAfter),
        'createdAt': FieldValue.serverTimestamp(),
      });

      batch.set(
        userRef,
        {
          'openJobId': jobRef.id,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      await batch.commit();

      // Fan-out inbox notifications to up to 20 matching approved purohits
      unawaited(_notifyMatchingPurohitsForJob(
        jobId: jobRef.id,
        poojaCode: poojaCode,
        otherText: otherText,
        district: district,
        town: town,
        mode: mode,
        urgent: urgent,
        poojaDate: poojaDate,
      ));

      return jobRef.id;
    } catch (e) {
      _error = 'Failed to post job: $e';
      debugPrint('❌ $_error');
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _notifyMatchingPurohitsForJob({
    required String jobId,
    required String poojaCode,
    required String otherText,
    required String district,
    required String town,
    required String mode,
    required bool urgent,
    required DateTime poojaDate,
  }) async {
    try {
      Query<Map<String, dynamic>> q = _db
          .collection('purohit_profiles')
          .where('status', isEqualTo: 'active');
      if (mode == 'online') {
        q = q.where('online', isEqualTo: true);
      } else {
        q = q.where('workDistricts', arrayContains: district);
      }
      final snap = await q.limit(20).get();
      if (snap.docs.isEmpty) return;

      final poojaName =
          PoojaMasterData.labelFor(poojaCode, 'kn', otherText: otherText);
      final distName = KarnatakaDistricts.labelFor(district, 'kn');
      final prefix = urgent ? '🚨 ತುರ್ತು · ' : '🪔 ';
      final title = '$prefix$poojaName';
      final body =
          '${mode == 'online' ? 'Online' : '$distName${town.isNotEmpty ? ' ($town)' : ''}'} · ${ContactLauncher.formatDate(poojaDate)}';

      final batch = _db.batch();
      for (final d in snap.docs) {
        if (d.id == _uid) continue;
        final itemRef =
            _db.collection('inbox').doc(d.id).collection('items').doc();
        batch.set(itemRef, {
          'title': title,
          'body': body,
          'type': 'new_job',
          'refId': jobId,
          'read': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
        batch.set(
          _db.collection('inbox_meta').doc(d.id),
          {'lastUpdated': FieldValue.serverTimestamp()},
          SetOptions(merge: true),
        );
      }
      await batch.commit();
    } catch (e) {
      debugPrint('⚠️ Purohit job notification fan-out skipped: $e');
    }
  }

  Stream<List<ClientJob>> streamMyClientJobs(String clientUid) {
    return _db
        .collection('jobs')
        .where('clientUid', isEqualTo: clientUid)
        .orderBy('createdAt', descending: true)
        .limit(25)
        .snapshots()
        .map((s) => s.docs.map(ClientJob.fromDoc).toList());
  }

  Stream<List<ClientJob>> streamOpenJobs({String? district}) {
    Query<Map<String, dynamic>> q =
        _db.collection('jobs').where('status', isEqualTo: 'open');
    if (district != null && district.isNotEmpty) {
      q = q.where('district', isEqualTo: district);
    }
    return q
        .orderBy('createdAt', descending: true)
        .limit(40)
        .snapshots()
        .map((s) => s.docs.map(ClientJob.fromDoc).toList());
  }

  Stream<List<JobContactRecord>> streamJobContacts(String jobId) {
    return _db
        .collection('jobs')
        .doc(jobId)
        .collection('contacts')
        .orderBy('at', descending: true)
        .snapshots()
        .map((s) => s.docs.map(JobContactRecord.fromDoc).toList());
  }

  Future<JobPrivateDetails?> readJobPrivateDetails(String jobId) async {
    try {
      final snap = await _db.collection('jobs_private').doc(jobId).get();
      if (!snap.exists || snap.data() == null) return null;
      return JobPrivateDetails.fromDoc(snap);
    } catch (e) {
      debugPrint('⚠️ Read jobs_private denied or failed: $e');
      return null;
    }
  }

  Future<bool> logJobContactAndLaunch({
    required ClientJob job,
    required String phone,
    required String type, // 'call' | 'whatsapp'
    required String lang,
  }) async {
    if (_uid == null || !isApprovedPurohit) return false;
    try {
      await _db
          .collection('jobs')
          .doc(job.id)
          .collection('contacts')
          .doc(_uid)
          .set({
        'purohitName': _myProfile?.name ?? _displayName ?? 'Purohit',
        'purohitEmail': _email ?? '',
        'type': type,
        'at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      final poojaName =
          PoojaMasterData.labelFor(job.poojaCode, lang, otherText: job.otherText);
      if (type == 'whatsapp') {
        await ContactLauncher.openWhatsApp(
          phone,
          message:
              'Namaskara! Regarding your $poojaName post on Bharatiyam Grantha Sudha (Purohit Seva).',
        );
      } else {
        await ContactLauncher.callPhone(phone);
      }
      return true;
    } catch (e) {
      _error = 'Failed to contact client: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> closeJobPurohitFound({
    required ClientJob job,
    String? chosenPurohitUid,
    String? chosenPurohitName,
  }) async {
    if (_uid == null || job.clientUid != _uid) return false;
    try {
      final batch = _db.batch();
      batch.update(_db.collection('jobs').doc(job.id), {
        'status': 'filled',
        'filledBy': chosenPurohitUid ?? 'OUTSIDE_APP',
        'filledByName': chosenPurohitName ?? 'Outside app',
        'closedAt': FieldValue.serverTimestamp(),
      });
      batch.set(
        _db.collection('users').doc(_uid),
        {'openJobId': null, 'updatedAt': FieldValue.serverTimestamp()},
        SetOptions(merge: true),
      );
      batch.delete(_db.collection('jobs_private').doc(job.id));

      if (chosenPurohitUid != null && chosenPurohitUid != 'OUTSIDE_APP') {
        batch.update(
          _db.collection('purohit_profiles').doc(chosenPurohitUid),
          {
            'jobsDone': FieldValue.increment(1),
            'updatedAt': FieldValue.serverTimestamp(),
          },
        );
      }

      await batch.commit();

      if (chosenPurohitUid != null && chosenPurohitUid != 'OUTSIDE_APP') {
        unawaited(sendInboxItem(
          toUid: chosenPurohitUid,
          title: 'Job Confirmed by Client',
          body:
              '${job.clientName} selected you for ${PoojaMasterData.labelFor(job.poojaCode, 'en', otherText: job.otherText)}.',
          type: 'job_selected',
          refId: job.id,
        ));
      }
      return true;
    } catch (e) {
      _error = 'Failed to close job: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> cancelClientJob(ClientJob job) async {
    if (_uid == null || job.clientUid != _uid) return false;
    try {
      final batch = _db.batch();
      batch.update(_db.collection('jobs').doc(job.id), {
        'status': 'cancelled',
        'closedAt': FieldValue.serverTimestamp(),
      });
      batch.set(
        _db.collection('users').doc(_uid),
        {'openJobId': null, 'updatedAt': FieldValue.serverTimestamp()},
        SetOptions(merge: true),
      );
      batch.delete(_db.collection('jobs_private').doc(job.id));
      await batch.commit();
      return true;
    } catch (e) {
      _error = 'Failed to cancel job: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> reportPurohitCancelled(ClientJob job) async {
    if (_uid == null ||
        job.clientUid != _uid ||
        job.filledBy == null ||
        job.filledBy == 'OUTSIDE_APP' ||
        job.purohitCancelled) {
      return false;
    }
    try {
      final batch = _db.batch();
      batch.update(_db.collection('jobs').doc(job.id), {
        'purohitCancelled': true,
      });
      batch.update(_db.collection('purohit_profiles').doc(job.filledBy), {
        'cancellations': FieldValue.increment(1),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await batch.commit();
      return true;
    } catch (e) {
      _error = 'Failed to record cancellation: $e';
      notifyListeners();
      return false;
    }
  }

  // ── Ratings & Client Flags ───────────────────────────────────────────────
  Future<bool> submitReview({
    required String jobId,
    required String toPurohitUid,
    required int stars,
    required String text,
    String type = 'client', // 'client' | 'peer'
    bool markJobRated = false,
  }) async {
    if (_uid == null || _uid == toPurohitUid) return false;
    if (type == 'peer' && !isApprovedPurohit) {
      _error = 'Only approved purohits can submit peer reviews.';
      notifyListeners();
      return false;
    }
    _error = null;
    try {
      final reviewId = '${type}_${jobId}_$_uid';
      final reviewRef = _db.collection('reviews').doc(reviewId);
      final targetRef = _db.collection('purohit_profiles').doc(toPurohitUid);
      final clampedStars = stars.clamp(1, 5);

      final created = await _db.runTransaction<bool>((tx) async {
        final existing = await tx.get(reviewRef);
        if (existing.exists) return false;

        tx.set(reviewRef, {
          'jobId': jobId,
          'fromUid': _uid,
          'fromName': _myProfile?.name ?? _displayName ?? 'User',
          'toUid': toPurohitUid,
          'stars': clampedStars,
          'text': text.trim(),
          'type': type,
          'createdAt': FieldValue.serverTimestamp(),
        });

        if (type == 'peer') {
          tx.update(targetRef, {
            'peerRatingSum': FieldValue.increment(clampedStars),
            'peerRatingCount': FieldValue.increment(1),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        } else {
          tx.update(targetRef, {
            'ratingSum': FieldValue.increment(clampedStars),
            'ratingCount': FieldValue.increment(1),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }

        if (markJobRated) {
          tx.update(_db.collection('jobs').doc(jobId), {'rated': true});
        }
        return true;
      });

      if (!created) {
        _error = 'You have already submitted a review for this.';
        notifyListeners();
        return false;
      }
      return true;
    } catch (e) {
      _error = 'Failed to submit rating: $e';
      notifyListeners();
      return false;
    }
  }

  /// Allows any approved purohit to directly review another purohit
  /// without needing a completed job (limited to 1 direct review per pair).
  Future<bool> submitDirectPeerReview({
    required String toPurohitUid,
    required int stars,
    required String text,
  }) async {
    if (_uid == null || _uid == toPurohitUid) return false;
    if (!isApprovedPurohit) {
      _error = 'Only approved purohits can submit peer reviews.';
      notifyListeners();
      return false;
    }
    _error = null;
    try {
      final reviewId = 'peer_direct_${toPurohitUid}_$_uid';
      final reviewRef = _db.collection('reviews').doc(reviewId);
      final targetRef = _db.collection('purohit_profiles').doc(toPurohitUid);
      final clampedStars = stars.clamp(1, 5);
      final reviewerName = _myProfile?.name ?? _displayName ?? 'Purohit';

      final created = await _db.runTransaction<bool>((tx) async {
        final existing = await tx.get(reviewRef);
        if (existing.exists) return false;

        tx.set(reviewRef, {
          'jobId': 'DIRECT',
          'fromUid': _uid,
          'fromName': reviewerName,
          'toUid': toPurohitUid,
          'stars': clampedStars,
          'text': text.trim(),
          'type': 'peer',
          'createdAt': FieldValue.serverTimestamp(),
        });

        tx.update(targetRef, {
          'peerRatingSum': FieldValue.increment(clampedStars),
          'peerRatingCount': FieldValue.increment(1),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        return true;
      });

      if (!created) {
        _error = 'ALREADY_REVIEWED';
        notifyListeners();
        return false;
      }

      unawaited(sendInboxItem(
        toUid: toPurohitUid,
        title: 'New Peer Review ($clampedStars★)',
        body: text.trim().isNotEmpty
            ? '$reviewerName rated you $clampedStars★: "${text.trim()}"'
            : '$reviewerName gave you a $clampedStars★ peer review.',
        type: 'peer_review',
        refId: reviewId,
      ));
      return true;
    } catch (e) {
      _error = 'Failed to submit peer review: $e';
      notifyListeners();
      return false;
    }
  }

  Stream<List<PurohitReview>> streamReviewsForPurohit(String purohitUid) {
    return _db
        .collection('reviews')
        .where('toUid', isEqualTo: purohitUid)
        .limit(30)
        .snapshots()
        .map((s) {
      final list = s.docs.map(PurohitReview.fromDoc).toList();
      list.sort((a, b) =>
          (b.createdAt ?? DateTime(2000))
              .compareTo(a.createdAt ?? DateTime(2000)));
      return list;
    });
  }

  Future<bool> flagClient({
    required ClientJob job,
    required String reason,
    required String note,
  }) async {
    if (_uid == null || !isApprovedPurohit) return false;
    try {
      final flagId = '${job.id}_$_uid';
      await _db.collection('client_flags').doc(flagId).set({
        'clientUid': job.clientUid,
        'clientName': job.clientName,
        'byPurohitUid': _uid,
        'byPurohitName': _myProfile?.name ?? _displayName ?? 'Purohit',
        'jobId': job.id,
        'reason': reason,
        'note': note.trim(),
        'removed': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

      unawaited(_notifyAdmins(
        title: 'Client Flagged by Purohit',
        body: '${job.clientName} flagged for $reason by ${_myProfile?.name ?? _email}',
        type: 'client_flag',
        refId: flagId,
      ));
      return true;
    } catch (e) {
      _error = 'Contact the client first before flagging (or already flagged).';
      debugPrint('⚠️ Flag client error: $e');
      notifyListeners();
      return false;
    }
  }

  Future<Map<String, int>> fetchClientFlagSummary(String clientUid) async {
    if (!isApprovedPurohit && !isAdmin) return const {};
    try {
      final snap = await _db
          .collection('client_flags')
          .where('clientUid', isEqualTo: clientUid)
          .where('removed', isEqualTo: false)
          .get();
      final counts = <String, int>{};
      for (final d in snap.docs) {
        final r = (d.data()['reason'] ?? 'OTHER').toString();
        counts[r] = (counts[r] ?? 0) + 1;
      }
      return counts;
    } catch (_) {
      return const {};
    }
  }

  // ── Purohit Directory & Daily View Rate Limit ────────────────────────────
  Stream<List<PurohitProfile>> streamApprovedPurohits() {
    return _db
        .collection('purohit_profiles')
        .where('status', isEqualTo: 'active')
        .limit(100)
        .snapshots()
        .map((s) {
      final list = s.docs.map(PurohitProfile.fromDoc).toList();
      list.sort((a, b) => b.rankingScore.compareTo(a.rankingScore));
      return list;
    });
  }

  Future<bool> contactDirectoryPurohit({
    required PurohitProfile purohit,
    required String type, // 'call' | 'whatsapp'
  }) async {
    if (_uid == null) return false;
    try {
      final viewId = '${_uid}_${ContactLauncher.todayKey()}';
      final viewRef = _db.collection('directory_views').doc(viewId);

      final allowed = await _db.runTransaction<bool>((tx) async {
        final snap = await tx.get(viewRef);
        final current =
            snap.exists ? ((snap.data()?['count'] as num?)?.toInt() ?? 0) : 0;
        if (current >= _config.dailyDirectoryPhoneViews) {
          return false;
        }
        tx.set(viewRef, {
          'uid': _uid,
          'count': current + 1,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        return true;
      });

      if (!allowed) {
        _error =
            'Daily contact limit reached (${_config.dailyDirectoryPhoneViews}/day). Please try again tomorrow.';
        notifyListeners();
        return false;
      }

      await _db.collection('directory_contacts').add({
        'clientUid': _uid,
        'purohitUid': purohit.uid,
        'purohitName': purohit.name,
        'type': type,
        'at': FieldValue.serverTimestamp(),
      });

      if (type == 'whatsapp') {
        await ContactLauncher.openWhatsApp(
          purohit.phone,
          message:
              'Namaskara ${purohit.name}, I found your profile on Bharatiyam Grantha Sudha (Purohit Seva).',
        );
      } else {
        await ContactLauncher.callPhone(purohit.phone);
      }
      return true;
    } catch (e) {
      _error = 'Failed to open contact: $e';
      notifyListeners();
      return false;
    }
  }

  // ── Purohit-to-Purohit Peer Contracts ────────────────────────────────────
  Future<String?> postPeerRequest({
    required String poojaCode,
    required String otherText,
    required String skillsNeeded,
    required int positions,
    required String district,
    required String town,
    required String venue,
    required DateTime start,
    required DateTime end,
    required String payPerPerson,
    required String travelFood,
    required String notes,
    required bool urgent,
    required String posterPhone,
  }) async {
    if (_uid == null || !isApprovedPurohit) return null;
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final reqRef = _db.collection('peer_requests').doc();
      final privRef = reqRef.collection('private').doc('contact');

      final batch = _db.batch();
      batch.set(reqRef, {
        'posterUid': _uid,
        'posterName': _myProfile?.name ?? _displayName ?? 'Purohit',
        'poojaCode': poojaCode,
        'otherText': otherText.trim(),
        'skillsNeeded': skillsNeeded.trim(),
        'positions': positions.clamp(1, 30),
        'approvedCount': 0,
        'district': district,
        'town': town.trim(),
        'venue': venue.trim(),
        'start': Timestamp.fromDate(start),
        'end': Timestamp.fromDate(end),
        'payPerPerson': payPerPerson.trim(),
        'travelFood': travelFood.trim(),
        'notes': notes.trim(),
        'urgent': urgent,
        'status': 'open',
        'createdAt': FieldValue.serverTimestamp(),
      });

      batch.set(privRef, {
        'posterUid': _uid,
        'posterPhone': posterPhone.trim(),
      });

      await batch.commit();

      unawaited(_notifyPeersForRequest(
        reqId: reqRef.id,
        poojaCode: poojaCode,
        otherText: otherText,
        district: district,
        positions: positions,
        start: start,
        payPerPerson: payPerPerson,
        urgent: urgent,
      ));

      return reqRef.id;
    } catch (e) {
      _error = 'Failed to post peer request: $e';
      debugPrint('❌ $_error');
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _notifyPeersForRequest({
    required String reqId,
    required String poojaCode,
    required String otherText,
    required String district,
    required int positions,
    required DateTime start,
    required String payPerPerson,
    required bool urgent,
  }) async {
    try {
      final snap = await _db
          .collection('purohit_profiles')
          .where('status', isEqualTo: 'active')
          .where('workDistricts', arrayContains: district)
          .limit(20)
          .get();
      if (snap.docs.isEmpty) return;

      final poojaName =
          PoojaMasterData.labelFor(poojaCode, 'kn', otherText: otherText);
      final distName = KarnatakaDistricts.labelFor(district, 'kn');
      final title =
          '${urgent ? '🚨 ' : '🤝 '}Peer Requirement: $poojaName ($positions needed)';
      final body =
          '$distName · ${ContactLauncher.formatDateTime(start)}${payPerPerson.isNotEmpty ? ' · ₹$payPerPerson' : ''}';

      final batch = _db.batch();
      for (final d in snap.docs) {
        if (d.id == _uid) continue;
        final itemRef =
            _db.collection('inbox').doc(d.id).collection('items').doc();
        batch.set(itemRef, {
          'title': title,
          'body': body,
          'type': 'peer_request',
          'refId': reqId,
          'read': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
    } catch (_) {}
  }

  Stream<List<PeerRequest>> streamOpenPeerRequests() {
    return _db
        .collection('peer_requests')
        .where('status', isEqualTo: 'open')
        .orderBy('createdAt', descending: true)
        .limit(40)
        .snapshots()
        .map((s) => s.docs.map(PeerRequest.fromDoc).toList());
  }

  Stream<List<PeerRequest>> streamMyPeerRequests(String posterUid) {
    return _db
        .collection('peer_requests')
        .where('posterUid', isEqualTo: posterUid)
        .orderBy('createdAt', descending: true)
        .limit(30)
        .snapshots()
        .map((s) => s.docs.map(PeerRequest.fromDoc).toList());
  }

  Stream<List<PeerResponse>> streamPeerResponses(String reqId) {
    return _db
        .collection('peer_requests')
        .doc(reqId)
        .collection('responses')
        .snapshots()
        .map((s) => s.docs.map(PeerResponse.fromDoc).toList());
  }

  Stream<PeerResponse?> streamMyPeerResponse(String reqId, String uid) {
    return _db
        .collection('peer_requests')
        .doc(reqId)
        .collection('responses')
        .doc(uid)
        .snapshots()
        .map((s) => s.exists && s.data() != null ? PeerResponse.fromDoc(s) : null);
  }

  Future<bool> expressPeerInterest({
    required PeerRequest req,
    required String message,
  }) async {
    if (_uid == null || !isApprovedPurohit || _myProfile == null) return false;
    try {
      final respRef = _db
          .collection('peer_requests')
          .doc(req.id)
          .collection('responses')
          .doc(_uid);
      final phoneRef = respRef.collection('contact').doc('phone');

      final batch = _db.batch();
      batch.set(respRef, {
        'purohitUid': _uid,
        'purohitName': _myProfile!.name,
        'purohitEmail': _email ?? '',
        'shakha': _myProfile!.shakha,
        'district': _myProfile!.homeDistrict,
        'peerRatingAvg': _myProfile!.peerAvgRating,
        'jobsDone': _myProfile!.jobsDone,
        'message': message.trim(),
        'status': 'interested',
        'createdAt': FieldValue.serverTimestamp(),
      });
      batch.set(phoneRef, {
        'purohitUid': _uid,
        'responderPhone': _myProfile!.phone,
      });

      await batch.commit();

      unawaited(sendInboxItem(
        toUid: req.posterUid,
        title: 'Purohit Interested in Your Request',
        body:
            '${_myProfile!.name} is interested in ${PoojaMasterData.labelFor(req.poojaCode, 'en', otherText: req.otherText)}. Open to approve.',
        type: 'peer_interest',
        refId: req.id,
      ));
      return true;
    } catch (e) {
      _error = 'Failed to send interest: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> approvePeerResponder({
    required PeerRequest req,
    required PeerResponse responder,
  }) async {
    if (_uid == null || req.posterUid != _uid) return false;
    try {
      final reqRef = _db.collection('peer_requests').doc(req.id);
      final respRef = reqRef.collection('responses').doc(responder.purohitUid);

      final filledNow = await _db.runTransaction<bool>((tx) async {
        final freshReq = await tx.get(reqRef);
        final freshResp = await tx.get(respRef);
        if (!freshReq.exists || !freshResp.exists) {
          throw Exception('Request or response no longer exists');
        }
        final reqData = freshReq.data()!;
        final respData = freshResp.data()!;
        if (reqData['status'] != 'open') {
          throw Exception('Request is already closed');
        }
        if (respData['status'] == 'approved') {
          return false;
        }
        final positions = (reqData['positions'] as num?)?.toInt() ?? 1;
        final approvedCount = (reqData['approvedCount'] as num?)?.toInt() ?? 0;
        if (approvedCount >= positions) {
          throw Exception('All positions are already filled');
        }
        final nextCount = approvedCount + 1;
        final isNowFilled = nextCount >= positions;

        tx.update(respRef, {
          'status': 'approved',
          'approvedAt': FieldValue.serverTimestamp(),
        });
        tx.update(reqRef, {
          'approvedCount': nextCount,
          if (isNowFilled) 'status': 'filled',
        });
        return isNowFilled;
      });

      final poojaName =
          PoojaMasterData.labelFor(req.poojaCode, 'en', otherText: req.otherText);

      // Notify approved responder that phone numbers are now unlocked
      unawaited(sendInboxItem(
        toUid: responder.purohitUid,
        title: 'Peer Request Approved! Phone Unlocked',
        body:
            '${req.posterName} approved you for $poojaName on ${ContactLauncher.formatDateTime(req.start)}.',
        type: 'peer_approved',
        refId: req.id,
      ));

      // Add booked slot on poster's calendar
      unawaited(_db.collection('availability').add({
        'purohitUid': _uid,
        'purohitName': _myProfile?.name ?? req.posterName,
        'start': Timestamp.fromDate(req.start),
        'end': Timestamp.fromDate(req.end),
        'district': req.district,
        'travelKm': 0,
        'online': false,
        'state': 'booked',
        'refId': req.id,
        'refTitle': 'Peer: $poojaName (${responder.purohitName})',
        'createdAt': FieldValue.serverTimestamp(),
      }));

      // If now filled, mark remaining 'interested' responses as not_selected
      if (filledNow) {
        final others = await reqRef
            .collection('responses')
            .where('status', isEqualTo: 'interested')
            .get();
        if (others.docs.isNotEmpty) {
          final batch = _db.batch();
          for (final d in others.docs) {
            batch.update(d.reference, {'status': 'not_selected'});
            final itemRef =
                _db.collection('inbox').doc(d.id).collection('items').doc();
            batch.set(itemRef, {
              'title': 'Positions Filled',
              'body': '$poojaName request has been filled.',
              'type': 'peer_filled',
              'refId': req.id,
              'read': false,
              'createdAt': FieldValue.serverTimestamp(),
            });
          }
          await batch.commit();
        }
      }

      return true;
    } catch (e) {
      _error = 'Could not approve purohit: $e';
      notifyListeners();
      return false;
    }
  }

  Future<String?> readPeerPosterPhone(String reqId) async {
    try {
      final snap = await _db
          .collection('peer_requests')
          .doc(reqId)
          .collection('private')
          .doc('contact')
          .get();
      if (!snap.exists) return null;
      return snap.data()?['posterPhone']?.toString();
    } catch (e) {
      debugPrint('⚠️ Poster phone locked until approval: $e');
      return null;
    }
  }

  Future<String?> readPeerResponderPhone(
      String reqId, String responderUid) async {
    try {
      final snap = await _db
          .collection('peer_requests')
          .doc(reqId)
          .collection('responses')
          .doc(responderUid)
          .collection('contact')
          .doc('phone')
          .get();
      if (!snap.exists) return null;
      return snap.data()?['responderPhone']?.toString();
    } catch (e) {
      debugPrint('⚠️ Responder phone locked until approval: $e');
      return null;
    }
  }

  Future<bool> closePeerRequest(String reqId) async {
    if (_uid == null) return false;
    try {
      await _db.collection('peer_requests').doc(reqId).update({
        'status': 'filled',
      });
      return true;
    } catch (e) {
      _error = 'Failed to close peer request: $e';
      notifyListeners();
      return false;
    }
  }

  // ── Shared Availability Calendar ─────────────────────────────────────────
  Stream<List<AvailabilitySlot>> streamMyAvailability(String uid) {
    return _db
        .collection('availability')
        .where('purohitUid', isEqualTo: uid)
        .orderBy('start', descending: false)
        .limit(80)
        .snapshots()
        .map((s) => s.docs.map(AvailabilitySlot.fromDoc).toList());
  }

  Stream<List<AvailabilitySlot>> streamDistrictFreeSlots(String district) {
    return _db
        .collection('availability')
        .where('district', isEqualTo: district)
        .where('state', isEqualTo: 'free')
        .orderBy('start', descending: false)
        .limit(60)
        .snapshots()
        .map((s) => s.docs
            .map(AvailabilitySlot.fromDoc)
            .where((slot) => slot.end.isAfter(DateTime.now()))
            .toList());
  }

  Future<bool> addAvailabilitySlot({
    required DateTime start,
    required DateTime end,
    required String district,
    required int travelKm,
    required bool online,
    String state = 'free',
    int repeatWeeks = 1,
    String? title,
  }) async {
    if (_uid == null || !isApprovedPurohit) return false;
    try {
      final count = repeatWeeks.clamp(1, 4);
      final batch = _db.batch();
      for (int i = 0; i < count; i++) {
        final s = start.add(Duration(days: 7 * i));
        final e = end.add(Duration(days: 7 * i));
        final ref = _db.collection('availability').doc();
        batch.set(ref, {
          'purohitUid': _uid,
          'purohitName': _myProfile?.name ?? _displayName ?? 'Purohit',
          'start': Timestamp.fromDate(s),
          'end': Timestamp.fromDate(e),
          'district': district,
          'travelKm': travelKm.clamp(0, 500),
          'online': online,
          'state': state,
          if (title != null && title.isNotEmpty) 'refTitle': title,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();
      return true;
    } catch (e) {
      _error = 'Failed to save calendar slot: $e';
      notifyListeners();
      return false;
    }
  }

  Future<void> deleteAvailabilitySlot(String slotId) async {
    try {
      await _db.collection('availability').doc(slotId).delete();
    } catch (_) {}
  }

  // ── Inbox Notifications ──────────────────────────────────────────────────
  Stream<List<InboxNotification>> streamInbox(String uid) {
    return _db
        .collection('inbox')
        .doc(uid)
        .collection('items')
        .orderBy('createdAt', descending: true)
        .limit(40)
        .snapshots()
        .map((s) => s.docs.map(InboxNotification.fromDoc).toList());
  }

  Future<void> sendInboxItem({
    required String toUid,
    required String title,
    required String body,
    String type = 'general',
    String? refId,
  }) async {
    try {
      await _db.collection('inbox').doc(toUid).collection('items').add({
        'title': title.length > 155 ? title.substring(0, 155) : title,
        'body': body.length > 490 ? body.substring(0, 490) : body,
        'type': type,
        if (refId != null) 'refId': refId,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await _db.collection('inbox_meta').doc(toUid).set(
        {'lastUpdated': FieldValue.serverTimestamp()},
        SetOptions(merge: true),
      );
    } catch (_) {}
  }

  Future<void> markInboxRead(String uid, String itemId) async {
    try {
      await _db
          .collection('inbox')
          .doc(uid)
          .collection('items')
          .doc(itemId)
          .update({'read': true});
    } catch (_) {}
  }

  Future<void> markAllInboxRead(String uid) async {
    try {
      final snap = await _db
          .collection('inbox')
          .doc(uid)
          .collection('items')
          .where('read', isEqualTo: false)
          .limit(30)
          .get();
      if (snap.docs.isEmpty) return;
      final batch = _db.batch();
      for (final d in snap.docs) {
        batch.update(d.reference, {'read': true});
      }
      await batch.commit();
    } catch (_) {}
  }

  Future<void> _notifyAdmins({
    required String title,
    required String body,
    required String type,
    String? refId,
  }) async {
    try {
      for (final adminUid in _config.adminInboxUids) {
        if (adminUid.isEmpty || adminUid == _uid) continue;
        await sendInboxItem(
          toUid: adminUid,
          title: title,
          body: body,
          type: type,
          refId: refId,
        );
      }
    } catch (_) {}
  }

  Future<void> registerAdminInboxUid() async {
    if (_uid == null || !_isAdmin || Firebase.apps.isEmpty) return;
    if (_config.adminInboxUids.contains(_uid)) return;
    try {
      await _db.collection('config').doc('purohit_seva').set({
        'adminInboxUids': FieldValue.arrayUnion([_uid]),
      }, SetOptions(merge: true));
    } catch (_) {}
  }

  // ── Lazy Client Cleanup & DPDP Account Deletion ──────────────────────────
  Future<void> runLazyClientCleanup(String uid) async {
    if (Firebase.apps.isEmpty) return;
    try {
      final myJobs = await _db
          .collection('jobs')
          .where('clientUid', isEqualTo: uid)
          .limit(10)
          .get();
      final now = DateTime.now();
      for (final doc in myJobs.docs) {
        final job = ClientJob.fromDoc(doc);
        if (job.isOpen && job.isPastDate) {
          final batch = _db.batch();
          batch.update(doc.reference, {'status': 'expired'});
          batch.set(
            _db.collection('users').doc(uid),
            {'openJobId': null},
            SetOptions(merge: true),
          );
          await batch.commit();
        }
        final deleteAfter =
            job.poojaDate.add(Duration(days: _config.phoneRetentionDays));
        if (now.isAfter(deleteAfter)) {
          try {
            await _db.collection('jobs_private').doc(job.id).delete();
          } catch (_) {}
        }
      }
    } catch (_) {}
  }

  Future<bool> deleteMyPurohitSevaData() async {
    if (_uid == null) return false;
    try {
      final uid = _uid!;
      if (_openJobId != null && _openJobId!.isNotEmpty) {
        await _db.collection('jobs').doc(_openJobId).update({'status': 'cancelled'});
        try {
          await _db.collection('jobs_private').doc(_openJobId).delete();
        } catch (_) {}
      }
      // Delete purohit profile & own calendar slots
      try {
        await _db.collection('purohit_profiles').doc(uid).delete();
      } catch (_) {}
      final slots = await _db
          .collection('availability')
          .where('purohitUid', isEqualTo: uid)
          .limit(50)
          .get();
      if (slots.docs.isNotEmpty) {
        final batch = _db.batch();
        for (final s in slots.docs) {
          batch.delete(s.reference);
        }
        await batch.commit();
      }
      await _db.collection('users').doc(uid).set({
        'roles': [],
        'openJobId': null,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await _prefs?.remove('$_kActiveRolePrefix$uid');
      _activeRole = null;
      _roles = const [];
      _myProfile = null;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to delete data: $e';
      notifyListeners();
      return false;
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _cancelStreams();
    super.dispose();
  }
}
