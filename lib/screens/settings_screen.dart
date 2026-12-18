import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/bookmark_service.dart';
import '../services/stotra_service.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  String _formatSyncTime(DateTime? dt) {
    if (dt == null) return 'ಇನ್ನೂ ಬ್ಯಾಕಪ್ ಆಗಿಲ್ಲ';
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    final s = dt.second.toString().padLeft(2, '0');
    return 'ಇಂದು $h:$m:$s';
  }

  Future<void> _showEditProfileDialog(
    BuildContext context,
    AuthService auth,
  ) async {
    final nameCtrl = TextEditingController(text: auth.fullName);
    final phoneCtrl = TextEditingController(text: auth.phone);
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ಪ್ರೊಫೈಲ್ ವಿವರ ತಿದ್ದುಪಡಿ'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'ಪೂರ್ಣ ಹೆಸರು'),
                validator: (v) =>
                    (v?.trim().length ?? 0) < 2 ? 'ಹೆಸರು ನಮೂದಿಸಿ' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'ಮೊಬೈಲ್ ಸಂಖ್ಯೆ'),
                validator: (v) {
                  final digits =
                      (v ?? '').replaceAll(RegExp(r'[^0-9]'), '');
                  return (digits.length < 10 || digits.length > 15)
                      ? 'ಸರಿಯಾದ ಮೊಬೈಲ್ ಸಂಖ್ಯೆ ನಮೂದಿಸಿ'
                      : null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('ರದ್ದು'),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.pop(ctx, true);
              }
            },
            child: const Text('ಉಳಿಸಿ'),
          ),
        ],
      ),
    );
    if (saved == true && context.mounted) {
      final ok = await auth.saveUserProfile(
        fullName: nameCtrl.text.trim(),
        phone: phoneCtrl.text.trim(),
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              ok
                  ? 'ವಿವರಗಳನ್ನು ಉಳಿಸಲಾಗಿದೆ'
                  : (auth.error ?? 'ಉಳಿಸಲು ವಿಫಲವಾಗಿದೆ'),
            ),
          ),
        );
      }
    }
    nameCtrl.dispose();
    phoneCtrl.dispose();
  }

  Future<void> _showRestoreDialog(
    BuildContext context,
    BookmarkService bookmarks,
  ) async {
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ಬ್ಯಾಕಪ್ ಮರಳಿ ಪಡೆಯಿರಿ'),
        content: const Text(
          'ಕ್ಲೌಡ್‌ನಲ್ಲಿ ಉಳಿಸಿರುವ ಸ್ತೋತ್ರ ಮತ್ತು ಶ್ಲೋಕಗಳನ್ನು ಹೇಗೆ ಮರಳಿ ಪಡೆಯಬೇಕು?\n\n'
          '• ಸೇರಿಸಿ (Merge): ಈಗಿರುವವುಗಳೊಂದಿಗೆ ಕ್ಲೌಡ್ ಬ್ಯಾಕಪ್ ಸೇರಿಸುತ್ತದೆ.\n'
          '• ಬದಲಿಸಿ (Replace): ಈ ಸಾಧನದ ಪಟ್ಟಿಯನ್ನು ತೆಗೆದು ಕ್ಲೌಡ್ ಪಟ್ಟಿಯನ್ನು ಇಡುತ್ತದೆ.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('ರದ್ದು'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'replace'),
            child: const Text('ಬದಲಿಸಿ', style: TextStyle(color: Colors.orange)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, 'merge'),
            child: const Text('ಸೇರಿಸಿ'),
          ),
        ],
      ),
    );
    if (choice == null || !context.mounted) return;
    final ok = await bookmarks.restoreFromCloud(
      replaceLocal: choice == 'replace',
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'ಬ್ಯಾಕಪ್ ಯಶಸ್ವಿಯಾಗಿ ಮರಳಿ ಪಡೆಯಲಾಗಿದೆ'
              : (bookmarks.syncError ?? 'ಬ್ಯಾಕಪ್ ಮರಳಿ ಪಡೆಯಲು ವಿಫಲವಾಗಿದೆ'),
        ),
      ),
    );
  }

  Widget _buildGoogleAccountCard(
    BuildContext context,
    AuthService auth,
    BookmarkService bookmarks,
  ) {
    final primary = Theme.of(context).colorScheme.primary;
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.cloud_done_rounded, color: primary),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Google ಖಾತೆ ಮತ್ತು ಬ್ಯಾಕಪ್',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
                if (bookmarks.isSyncing || auth.isBusy)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (!auth.isSignedIn) ...[
              Text(
                'ನಿಮ್ಮ ಉಳಿಸಿದ ಸ್ತೋತ್ರಗಳು ಮತ್ತು ಮೂಲ ಶ್ಲೋಕಗಳನ್ನು Google ಖಾತೆಯಲ್ಲಿ ಸುರಕ್ಷಿತವಾಗಿ ಬ್ಯಾಕಪ್ ಮಾಡಿ ಮತ್ತು ಇತರ ಸಾಧನಗಳಲ್ಲಿಯೂ ಬಳಸಿ.',
                style: TextStyle(
                  fontSize: 13,
                  color:
                      Theme.of(context).colorScheme.onSurface.withOpacity(0.75),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: auth.isBusy
                      ? null
                      : () async {
                          await auth.signInWithGoogle();
                        },
                  icon: const Icon(Icons.login_rounded),
                  label: Text(
                    auth.isBusy
                        ? 'ಲಾಗಿನ್ ಆಗುತ್ತಿದೆ...'
                        : 'Google ಮೂಲಕ ಸೈನ್ ಇನ್ ಮಾಡಿ',
                  ),
                ),
              ),
            ] else ...[
              Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: primary.withOpacity(0.12),
                    backgroundImage: auth.photoUrl != null
                        ? NetworkImage(auth.photoUrl!)
                        : null,
                    child: auth.photoUrl == null
                        ? Icon(Icons.person_rounded, color: primary)
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          auth.displayName?.isNotEmpty == true
                              ? auth.displayName!
                              : 'Google ಬಳಕೆದಾರ',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (auth.email != null)
                          Text(
                            auth.email!,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withOpacity(0.65),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        if (auth.phone.isNotEmpty)
                          Text(
                            '📱 ${auth.phone}',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withOpacity(0.75),
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, size: 20),
                    tooltip: 'ಹೆಸರು / ಮೊಬೈಲ್ ತಿದ್ದುಪಡಿ',
                    onPressed: () => _showEditProfileDialog(context, auth),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'ಕೊನೆಯ ಬ್ಯಾಕಪ್: ${_formatSyncTime(bookmarks.lastSyncedAt)} · ಉಳಿಸಿದವು: ${bookmarks.count}',
                style: TextStyle(
                  fontSize: 12,
                  color:
                      Theme.of(context).colorScheme.onSurface.withOpacity(0.65),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: bookmarks.isSyncing
                          ? null
                          : () async {
                              final ok = await bookmarks.backupNow();
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    ok
                                        ? 'Google ಖಾತೆಗೆ ಬ್ಯಾಕಪ್ ಪೂರ್ಣಗೊಂಡಿದೆ'
                                        : (bookmarks.syncError ??
                                            'ಬ್ಯಾಕಪ್ ವಿಫಲವಾಗಿದೆ'),
                                  ),
                                ),
                              );
                            },
                      icon: const Icon(Icons.backup_rounded, size: 18),
                      label: const Text('ಬ್ಯಾಕಪ್'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: bookmarks.isSyncing
                          ? null
                          : () => _showRestoreDialog(context, bookmarks),
                      icon: const Icon(Icons.cloud_download_rounded, size: 18),
                      label: const Text('ಮರಳಿ ಪಡೆಯಿರಿ'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: TextButton.icon(
                  onPressed: auth.isBusy
                      ? null
                      : () async {
                          await auth.signOut();
                          if (context.mounted) {
                            Navigator.of(context)
                                .popUntil((route) => route.isFirst);
                          }
                        },
                  icon: const Icon(Icons.logout_rounded,
                      size: 18, color: Colors.red),
                  label: const Text(
                    'ಸೈನ್ ಔಟ್ (Sign Out)',
                    style: TextStyle(color: Colors.red),
                  ),
                ),
              ),
            ],
            if (auth.error != null || bookmarks.syncError != null) ...[
              const SizedBox(height: 8),
              Text(
                auth.error ?? bookmarks.syncError!,
                style: const TextStyle(color: Colors.red, fontSize: 12),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final bookmarks = context.watch<BookmarkService>();
    final stotraService = context.watch<StotraService>();

    return Scaffold(
      appBar: AppBar(title: const Text('ಸೆಟ್ಟಿಂಗ್ಸ್')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildGoogleAccountCard(context, auth, bookmarks),
          const SizedBox(height: 8),
          // Dark mode
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: SwitchListTile(
              title: const Text('ಡಾರ್ಕ್ ಮೋಡ್'),
              subtitle: const Text('Dark Mode'),
              secondary: const Icon(Icons.dark_mode_rounded),
              value: bookmarks.isDarkMode,
              onChanged: (v) => bookmarks.isDarkMode = v,
            ),
          ),
          const SizedBox(height: 8),

          // Color Theme Selector
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.palette_rounded),
                      const SizedBox(width: 12),
                      const Text('ಬಣ್ಣದ ಥೀಮ್', style: TextStyle(fontSize: 16)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _ThemeOption(
                        color: const Color(0xFFE8722A),
                        name: 'ಕೇಸರಿ',
                        isSelected: bookmarks.themeColorIndex == 0,
                        onTap: () => bookmarks.themeColorIndex = 0,
                      ),
                      _ThemeOption(
                        color: const Color(0xFF8B1A2B),
                        name: 'ಮರೂನ್',
                        isSelected: bookmarks.themeColorIndex == 1,
                        onTap: () => bookmarks.themeColorIndex = 1,
                      ),
                      _ThemeOption(
                        color: const Color(0xFF0A6E90),
                        name: 'ನೀಲಿ',
                        isSelected: bookmarks.themeColorIndex == 2,
                        onTap: () => bookmarks.themeColorIndex = 2,
                      ),
                      _ThemeOption(
                        color: const Color(0xFF1E5C3F),
                        name: 'ಹಸಿರು',
                        isSelected: bookmarks.themeColorIndex == 3,
                        onTap: () => bookmarks.themeColorIndex = 3,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Font size
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.text_fields_rounded),
                      const SizedBox(width: 12),
                      const Text('ಅಕ್ಷರ ಗಾತ್ರ',
                          style: TextStyle(fontSize: 16)),
                      const Spacer(),
                      Text('${bookmarks.fontSize.round()}',
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.primary)),
                    ],
                  ),
                  Slider(
                    value: bookmarks.fontSize,
                    min: 14,
                    max: 36,
                    divisions: 11,
                    onChanged: (v) => bookmarks.fontSize = v,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Stats
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.library_books_rounded),
                    title: const Text('ಒಟ್ಟು ಸ್ತೋತ್ರಗಳು'),
                    trailing: Text('${stotraService.totalStotras}',
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.favorite_rounded, color: Colors.red),
                    title: const Text('ಉಳಿಸಿದ ಸ್ತೋತ್ರಗಳು'),
                    trailing: Text('${bookmarks.count}',
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Clear bookmarks
          if (bookmarks.count > 0)
            Card(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                leading: const Icon(Icons.delete_outline_rounded,
                    color: Colors.red),
                title: const Text('ಎಲ್ಲಾ ಬುಕ್‌ಮಾರ್ಕ್ ತೆಗೆ',
                    style: TextStyle(color: Colors.red)),
                onTap: () {
                  showDialog(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('ಖಚಿತವಾಗಿ?'),
                      content:
                          const Text('ಎಲ್ಲಾ ಉಳಿಸಿದ ಸ್ತೋತ್ರಗಳನ್ನು ತೆಗೆಯಬೇಕೇ?'),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('ಬೇಡ')),
                        TextButton(
                          onPressed: () {
                            bookmarks.clearAll();
                            Navigator.pop(ctx);
                          },
                          child: const Text('ಹೌದು',
                              style: TextStyle(color: Colors.red)),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          const SizedBox(height: 24),

          // About
          Center(
            child: Column(
              children: [
                Text('ಭಾರತೀಯಂ ಗ್ರಂಥ ಸುಧಾ v2.0 (Build 2e83dc3)',
                    style: TextStyle(
                        fontSize: 14,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withOpacity(0.5))),
                const SizedBox(height: 4),
                Text('🕉️ ಸರ್ವೇ ಜನಾಃ ಸುಖಿನೋ ಭವಂತು 🙏',
                    style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withOpacity(0.4))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemeOption extends StatelessWidget {
  final Color color;
  final String name;
  final bool isSelected;
  final VoidCallback onTap;

  const _ThemeOption({
    required this.color,
    required this.name,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(
                color: isSelected
                    ? (isDark ? Colors.white : Colors.black87)
                    : Colors.transparent,
                width: 3,
              ),
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.3),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: isSelected
                ? const Icon(Icons.check_rounded, color: Colors.white, size: 24)
                : null,
          ),
          const SizedBox(height: 6),
          Text(
            name,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}
