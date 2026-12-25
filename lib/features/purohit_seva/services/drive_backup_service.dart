import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import '../models/purohit_models.dart';

class DriveBackupResult {
  final bool success;
  final String message;
  final Map<String, dynamic>? restoredPayload;

  const DriveBackupResult({
    required this.success,
    required this.message,
    this.restoredPayload,
  });
}

/// Personal Google Drive backup using ONLY the narrow `drive.appdata` scope
/// (hidden app folder inside the user's own Google Drive).
/// Scope is requested ONLY when the user explicitly taps Backup or Restore.
class DriveBackupService {
  static const String _driveScope =
      'https://www.googleapis.com/auth/drive.appdata';
  static const String _backupFileName = 'bharatiyam_purohit_seva_backup.json';

  static const _webClientId =
      '396596689592-m7cbdco2c6nomltrs5r42a7bdhatkala.apps.googleusercontent.com';

  Future<Map<String, String>?> _getDriveAuthHeaders() async {
    final googleSignIn = GoogleSignIn(
      scopes: ['email', _driveScope],
      serverClientId: kIsWeb ? null : _webClientId,
    );

    GoogleSignInAccount? account = await googleSignIn.signInSilently();
    account ??= await googleSignIn.signIn();
    if (account == null) return null;

    final granted = await googleSignIn.requestScopes([_driveScope]);
    if (!granted) return null;

    return account.authHeaders;
  }

  Future<String?> _findExistingFileId(Map<String, String> headers) async {
    final uri = Uri.parse(
      'https://www.googleapis.com/drive/v3/files'
      '?spaces=appDataFolder'
      '&q=${Uri.encodeQueryComponent("name='$_backupFileName' and trashed=false")}'
      '&fields=files(id,modifiedTime)',
    );
    final res = await http.get(uri, headers: headers);
    if (res.statusCode != 200) {
      throw Exception('Drive list failed (${res.statusCode})');
    }
    final decoded = json.decode(res.body) as Map<String, dynamic>;
    final files = decoded['files'] as List<dynamic>? ?? const [];
    if (files.isEmpty) return null;
    return (files.first as Map<String, dynamic>)['id']?.toString();
  }

  Future<DriveBackupResult> backupToGoogleDrive({
    required String uid,
    required String email,
    required String fullName,
    required String lang,
    PurohitProfile? purohitProfile,
    required List<String> bookmarkedIds,
    required List<Map<String, dynamic>> favoriteShlokas,
  }) async {
    try {
      final headers = await _getDriveAuthHeaders();
      if (headers == null) {
        return const DriveBackupResult(
          success: false,
          message: 'Google Drive permission was not granted.',
        );
      }

      // Gather user's own calendar slots & recent jobs for personal copy
      final db = FirebaseFirestore.instance;
      final slotsSnap = await db
          .collection('availability')
          .where('purohitUid', isEqualTo: uid)
          .limit(80)
          .get();
      final jobsSnap = await db
          .collection('jobs')
          .where('clientUid', isEqualTo: uid)
          .limit(30)
          .get();

      final payload = {
        'backupVersion': 1,
        'exportedAt': DateTime.now().toIso8601String(),
        'account': {
          'uid': uid,
          'email': email,
          'fullName': fullName,
          'lang': lang,
        },
        if (purohitProfile != null)
          'purohitProfile': purohitProfile.toBackupJson(),
        'calendarSlots': slotsSnap.docs
            .map((d) => AvailabilitySlot.fromDoc(d).toBackupJson())
            .toList(),
        'clientJobs': jobsSnap.docs
            .map((d) => ClientJob.fromDoc(d).toBackupJson())
            .toList(),
        'bookmarkedIds': bookmarkedIds,
        'favoriteShlokas': favoriteShlokas,
      };

      final jsonBytes = utf8.encode(json.encode(payload));
      final existingId = await _findExistingFileId(headers);

      if (existingId != null) {
        final updateUri = Uri.parse(
          'https://www.googleapis.com/upload/drive/v3/files/$existingId?uploadType=media',
        );
        final res = await http.patch(
          updateUri,
          headers: {
            ...headers,
            'Content-Type': 'application/json; charset=UTF-8',
          },
          body: jsonBytes,
        );
        if (res.statusCode < 200 || res.statusCode >= 300) {
          return DriveBackupResult(
            success: false,
            message: 'Drive update failed (${res.statusCode}).',
          );
        }
      } else {
        const boundary = 'bharatiyam_drive_boundary_7f9a';
        final metadata = json.encode({
          'name': _backupFileName,
          'parents': ['appDataFolder'],
          'mimeType': 'application/json',
        });
        final body = '--$boundary\r\n'
            'Content-Type: application/json; charset=UTF-8\r\n\r\n'
            '$metadata\r\n'
            '--$boundary\r\n'
            'Content-Type: application/json; charset=UTF-8\r\n\r\n'
            '${utf8.decode(jsonBytes)}\r\n'
            '--$boundary--';

        final createUri = Uri.parse(
          'https://www.googleapis.com/upload/drive/v3/files?uploadType=multipart',
        );
        final res = await http.post(
          createUri,
          headers: {
            ...headers,
            'Content-Type': 'multipart/related; boundary=$boundary',
          },
          body: utf8.encode(body),
        );
        if (res.statusCode < 200 || res.statusCode >= 300) {
          return DriveBackupResult(
            success: false,
            message: 'Drive upload failed (${res.statusCode}).',
          );
        }
      }

      return const DriveBackupResult(
        success: true,
        message: 'Backup saved privately to your Google Drive App Folder.',
      );
    } catch (e) {
      debugPrint('⚠️ Drive backup error: $e');
      return DriveBackupResult(
        success: false,
        message: 'Backup failed: $e',
      );
    }
  }

  Future<DriveBackupResult> restoreFromGoogleDrive() async {
    try {
      final headers = await _getDriveAuthHeaders();
      if (headers == null) {
        return const DriveBackupResult(
          success: false,
          message: 'Google Drive permission was not granted.',
        );
      }

      final fileId = await _findExistingFileId(headers);
      if (fileId == null) {
        return const DriveBackupResult(
          success: false,
          message: 'No backup file found in your Google Drive.',
        );
      }

      final downloadUri = Uri.parse(
        'https://www.googleapis.com/drive/v3/files/$fileId?alt=media',
      );
      final res = await http.get(downloadUri, headers: headers);
      if (res.statusCode != 200) {
        return DriveBackupResult(
          success: false,
          message: 'Drive download failed (${res.statusCode}).',
        );
      }

      final payload =
          Map<String, dynamic>.from(json.decode(utf8.decode(res.bodyBytes)));
      return DriveBackupResult(
        success: true,
        message: 'Backup loaded from your Google Drive.',
        restoredPayload: payload,
      );
    } catch (e) {
      debugPrint('⚠️ Drive restore error: $e');
      return DriveBackupResult(
        success: false,
        message: 'Restore failed: $e',
      );
    }
  }
}
