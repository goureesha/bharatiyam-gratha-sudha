import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../services/auth_service.dart';
import '../../../services/bookmark_service.dart';
import '../admin/purohit_admin_dashboard_screen.dart';
import '../data/karnataka_districts.dart';
import '../l10n/purohit_l10n.dart';
import '../models/purohit_models.dart';
import '../services/drive_backup_service.dart';
import '../services/purohit_seva_service.dart';
import '../utils/contact_launcher.dart';
import '../widgets/purohit_common_widgets.dart';
import 'purohit_onboarding_screen.dart';

class PurohitInboxSettingsScreen extends StatefulWidget {
  const PurohitInboxSettingsScreen({super.key});

  @override
  State<PurohitInboxSettingsScreen> createState() =>
      _PurohitInboxSettingsScreenState();
}

class _PurohitInboxSettingsScreenState
    extends State<PurohitInboxSettingsScreen> {
  final _driveBackup = DriveBackupService();
  bool _driveBusy = false;

  Future<void> _handleDriveBackup() async {
    final auth = context.read<AuthService>();
    final svc = context.read<PurohitSevaService>();
    final bookmarks = context.read<BookmarkService>();
    final langSvc = context.read<PurohitLangService>();
    if (auth.uid == null || auth.email == null) return;

    setState(() => _driveBusy = true);
    final res = await _driveBackup.backupToGoogleDrive(
      uid: auth.uid!,
      email: auth.email!,
      fullName: auth.fullName.isNotEmpty
          ? auth.fullName
          : (auth.displayName ?? ''),
      lang: langSvc.lang,
      purohitProfile: svc.myProfile,
      bookmarkedIds: bookmarks.bookmarkedIds.toList(),
      favoriteShlokas:
          bookmarks.favoriteShlokas.map((s) => s.toJson()).toList(),
    );
    if (!mounted) return;
    setState(() => _driveBusy = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(res.message)),
    );
  }

  Future<void> _handleDriveRestore() async {
    final auth = context.read<AuthService>();
    final langSvc = context.read<PurohitLangService>();
    final bookmarks = context.read<BookmarkService>();

    setState(() => _driveBusy = true);
    final res = await _driveBackup.restoreFromGoogleDrive();
    if (!mounted) return;
    setState(() => _driveBusy = false);

    if (!res.success || res.restoredPayload == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.message)),
      );
      return;
    }

    final payload = res.restoredPayload!;
    final account = payload['account'] as Map<String, dynamic>?;
    final restoredLang = account?['lang']?.toString();
    if (restoredLang != null && restoredLang.isNotEmpty) {
      await langSvc.setLang(restoredLang, uid: auth.uid);
    }

    final savedIds = (payload['bookmarkedIds'] as List<dynamic>? ?? const [])
        .map((e) => e.toString())
        .toList();
    for (final id in savedIds) {
      if (!bookmarks.isBookmarked(id)) {
        bookmarks.toggle(id);
      }
    }

    final exportedAt = payload['exportedAt']?.toString() ?? '';
    final slotCount = (payload['calendarSlots'] as List<dynamic>? ?? const []).length;
    final jobCount = (payload['clientJobs'] as List<dynamic>? ?? const []).length;

    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(langSvc.t('restore_drive')),
        content: Text(
          'Restored personal backup from Google Drive.\n\n'
          'Backup time: $exportedAt\n'
          'Bookmarks merged: ${savedIds.length}\n'
          'Archived jobs in copy: $jobCount\n'
          'Calendar slots in copy: $slotCount',
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(langSvc.t('close')),
          ),
        ],
      ),
    );
  }

  Future<void> _handleDeleteData() async {
    final svc = context.read<PurohitSevaService>();
    final langSvc = context.read<PurohitLangService>();

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(langSvc.t('delete_my_data')),
        content: const Text(
          'This removes your Purohit Seva profile, active job phone number, and calendar slots. Your scripture bookmarks stay untouched. Continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(langSvc.t('cancel')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      final ok = await svc.deleteMyPurohitSevaData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ok
                ? 'Your Purohit Seva data has been deleted.'
                : (svc.error ?? 'Failed to delete data.')),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final svc = context.watch<PurohitSevaService>();
    final langSvc = context.watch<PurohitLangService>();
    final lang = langSvc.lang;
    final uid = svc.uid;
    final profile = svc.myProfile;

    if (uid == null) return const SizedBox.shrink();

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        // Admin panel shortcut (only for admins)
        if (svc.isAdmin) ...[
          Card(
            color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: ListTile(
              leading: Icon(Icons.admin_panel_settings_rounded,
                  color: Theme.of(context).colorScheme.primary),
              title: Text(langSvc.t('admin_panel'),
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text(
                  'Approve purohit Gmails, monitor users, flags, config & cleanup'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const PurohitAdminDashboardScreen(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],

        // Purohit Profile summary card
        if (profile != null) ...[
          Card(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          profile.name,
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.bold),
                        ),
                      ),
                      StatusPill(
                        label: profile.status.toUpperCase(),
                        color: profile.isActive
                            ? Colors.green.shade700
                            : Colors.amber.shade800,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Work area: ${profile.workDistricts.map((c) => KarnatakaDistricts.labelFor(c, lang)).join(', ')}',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '★ ${profile.avgRating.toStringAsFixed(1)} (${profile.ratingCount}) · '
                    'Peer ★ ${profile.peerAvgRating.toStringAsFixed(1)} · '
                    '${profile.jobsDone} jobs done · ${profile.cancellations} cancellations',
                    style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            const PurohitOnboardingScreen(isEditing: true),
                      ),
                    ),
                    icon: const Icon(Icons.edit_outlined, size: 17),
                    label: const Text('Edit Purohit Profile & Work Area'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],

        // Google Drive Backup card
        Card(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.add_to_drive_rounded),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        langSvc.t('drive_backup'),
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                    ),
                    if (_driveBusy)
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Saves a private copy of your profile, calendar, jobs & bookmarks into your own Google Drive hidden App Data folder.',
                  style: TextStyle(fontSize: 12.5, color: Colors.grey),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _driveBusy ? null : _handleDriveBackup,
                        icon: const Icon(Icons.cloud_upload_outlined, size: 18),
                        label: Text(langSvc.t('backup_now')),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _driveBusy ? null : _handleDriveRestore,
                        icon:
                            const Icon(Icons.cloud_download_outlined, size: 18),
                        label: Text(langSvc.t('restore_drive')),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Privacy & Data Controls (DPDP)
        Card(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.privacy_tip_outlined),
                title: Text(langSvc.t('privacy_and_data')),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => showPrivacyPolicyDialog(context, lang),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.delete_forever_outlined,
                    color: Colors.red),
                title: Text(
                  langSvc.t('delete_my_data'),
                  style: const TextStyle(color: Colors.red),
                ),
                onTap: _handleDeleteData,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Notifications Inbox
        Row(
          children: [
            Expanded(
              child: Text(
                langSvc.t('tab_inbox'),
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
            if (svc.unreadInboxCount > 0)
              TextButton(
                onPressed: () => svc.markAllInboxRead(uid),
                child: const Text('Mark all read'),
              ),
          ],
        ),
        const SizedBox(height: 6),
        StreamBuilder<List<InboxNotification>>(
          stream: svc.streamInbox(uid),
          builder: (context, snap) {
            final items = snap.data ?? const [];
            if (items.isEmpty) {
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Text(
                    'No notifications yet.',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ),
              );
            }
            return Column(
              children: items.map((n) {
                return Card(
                  color: n.read
                      ? null
                      : Theme.of(context)
                          .colorScheme
                          .primary
                          .withOpacity(0.08),
                  child: ListTile(
                    leading: Icon(
                      n.read
                          ? Icons.mark_email_read_outlined
                          : Icons.notifications_active_rounded,
                      color: n.read
                          ? Colors.grey
                          : Theme.of(context).colorScheme.primary,
                    ),
                    title: Text(
                      n.title,
                      style: TextStyle(
                        fontWeight:
                            n.read ? FontWeight.normal : FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    subtitle: Text(
                      '${n.body}${n.createdAt != null ? '\n${ContactLauncher.formatDateTime(n.createdAt!)}' : ''}',
                      style: const TextStyle(fontSize: 12.5),
                    ),
                    isThreeLine: true,
                    onTap: () {
                      if (!n.read) svc.markInboxRead(uid, n.id);
                    },
                  ),
                );
              }).toList(),
            );
          },
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}
