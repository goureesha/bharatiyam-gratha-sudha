import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/purohit_l10n.dart';
import '../services/purohit_seva_service.dart';
import '../utils/contact_launcher.dart';
import '../widgets/purohit_common_widgets.dart';
import '../admin/purohit_admin_dashboard_screen.dart';
import 'client_jobs_screen.dart';
import 'peer_contracts_screen.dart';
import 'purohit_calendar_screen.dart';
import 'purohit_directory_screen.dart';
import 'purohit_inbox_settings_screen.dart';
import 'purohit_jobs_feed_screen.dart';
import 'purohit_onboarding_screen.dart';

class PurohitSevaHubScreen extends StatefulWidget {
  const PurohitSevaHubScreen({super.key});

  @override
  State<PurohitSevaHubScreen> createState() => _PurohitSevaHubScreenState();
}

class _PurohitSevaHubScreenState extends State<PurohitSevaHubScreen> {
  int _clientTab = 0;
  int _purohitTab = 0;

  @override
  Widget build(BuildContext context) {
    final svc = context.watch<PurohitSevaService>();
    final langSvc = context.watch<PurohitLangService>();
    final lang = langSvc.lang;

    if (svc.isBlocked) {
      return Scaffold(
        appBar: AppBar(title: Text(langSvc.t('app_title'))),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.block_rounded, size: 56, color: Colors.red),
                const SizedBox(height: 14),
                const Text(
                  'Your account has been restricted by Admin.',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 14),
                if (svc.config.adminPhone.isNotEmpty)
                  ElevatedButton.icon(
                    onPressed: () =>
                        ContactLauncher.callPhone(svc.config.adminPhone),
                    icon: const Icon(Icons.call_rounded),
                    label: Text(langSvc.t('contact_admin_call')),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    // Step 1: Role selector if user has not picked a role yet
    if (svc.activeRole == null) {
      return _RoleSelectionView(
        onPickClient: () => svc.selectRole('client'),
        onPickPurohit: () => svc.selectRole('purohit'),
      );
    }

    // Step 2: Client Workspace
    if (svc.activeRole == 'client') {
      final pages = const [
        ClientJobsScreen(),
        PurohitDirectoryScreen(),
        PurohitInboxSettingsScreen(),
      ];

      return Scaffold(
        appBar: AppBar(
          title: Text('${langSvc.t('app_title')} · ${langSvc.t('switch_to_client')}'),
          actions: [
            if (svc.isAdmin)
              IconButton(
                tooltip: langSvc.t('admin_panel'),
                icon: const Icon(Icons.admin_panel_settings_rounded),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const PurohitAdminDashboardScreen(),
                  ),
                ),
              ),
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              onPressed: () => svc.selectRole('purohit'),
              icon: const Icon(Icons.swap_horiz_rounded, size: 18),
              label: Text(
                langSvc.t('switch_to_purohit'),
                style: const TextStyle(fontSize: 12),
              ),
            ),
            const LanguageSwitcherButton(),
          ],
        ),
        body: IndexedStack(index: _clientTab, children: pages),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _clientTab,
          onTap: (i) => setState(() => _clientTab = i),
          items: [
            BottomNavigationBarItem(
              icon: const Icon(Icons.assignment_rounded),
              label: langSvc.t('tab_my_job'),
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.people_alt_rounded),
              label: langSvc.t('tab_directory'),
            ),
            BottomNavigationBarItem(
              icon: _InboxBadgeIcon(count: svc.unreadInboxCount),
              label: langSvc.t('tab_inbox'),
            ),
          ],
        ),
      );
    }

    // Step 3: Purohit Workspace — check profile & Gmail approval
    if (svc.myProfile == null) {
      return const PurohitOnboardingScreen();
    }

    if (svc.isSuspendedPurohit) {
      return _ApprovalGateScreen(
        isSuspended: true,
        lang: lang,
      );
    }

    if (!svc.isApprovedPurohit) {
      return _ApprovalGateScreen(
        isSuspended: false,
        lang: lang,
      );
    }

    // Approved Purohit Workspace
    final purohitPages = const [
      PurohitJobsFeedScreen(),
      PeerContractsScreen(),
      PurohitCalendarScreen(),
      PurohitInboxSettingsScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text('${langSvc.t('app_title')} · ${langSvc.t('switch_to_purohit')}'),
        actions: [
          if (svc.isAdmin)
            IconButton(
              tooltip: langSvc.t('admin_panel'),
              icon: const Icon(Icons.admin_panel_settings_rounded),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const PurohitAdminDashboardScreen(),
                ),
              ),
            ),
          TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            onPressed: () => svc.selectRole('client'),
            icon: const Icon(Icons.swap_horiz_rounded, size: 18),
            label: Text(
              langSvc.t('switch_to_client'),
              style: const TextStyle(fontSize: 12),
            ),
          ),
          const LanguageSwitcherButton(),
        ],
      ),
      body: IndexedStack(index: _purohitTab, children: purohitPages),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _purohitTab,
        type: BottomNavigationBarType.fixed,
        onTap: (i) => setState(() => _purohitTab = i),
        items: [
          BottomNavigationBarItem(
            icon: const Icon(Icons.campaign_rounded),
            label: langSvc.t('tab_jobs_feed'),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.handshake_rounded),
            label: langSvc.t('tab_peer'),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.calendar_month_rounded),
            label: langSvc.t('tab_calendar'),
          ),
          BottomNavigationBarItem(
            icon: _InboxBadgeIcon(count: svc.unreadInboxCount),
            label: langSvc.t('tab_profile'),
          ),
        ],
      ),
    );
  }
}

class _InboxBadgeIcon extends StatelessWidget {
  final int count;
  const _InboxBadgeIcon({required this.count});

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return const Icon(Icons.notifications_none_rounded);
    return Badge(
      label: Text('$count'),
      child: const Icon(Icons.notifications_active_rounded),
    );
  }
}

class _RoleSelectionView extends StatelessWidget {
  final VoidCallback onPickClient;
  final VoidCallback onPickPurohit;

  const _RoleSelectionView({
    required this.onPickClient,
    required this.onPickPurohit,
  });

  @override
  Widget build(BuildContext context) {
    final langSvc = context.watch<PurohitLangService>();
    final svc = context.watch<PurohitSevaService>();
    final primary = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: Text(langSvc.t('app_title')),
        actions: [
          if (svc.isAdmin)
            IconButton(
              tooltip: langSvc.t('admin_panel'),
              icon: const Icon(Icons.admin_panel_settings_rounded),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const PurohitAdminDashboardScreen(),
                ),
              ),
            ),
          const LanguageSwitcherButton(),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Center(child: Text('🪔', style: TextStyle(fontSize: 52))),
          const SizedBox(height: 12),
          Text(
            langSvc.t('choose_role_title'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 22),
          _RoleCard(
            icon: Icons.family_restroom_rounded,
            color: primary,
            title: langSvc.t('role_client'),
            subtitle: langSvc.t('role_client_desc'),
            onTap: onPickClient,
          ),
          const SizedBox(height: 14),
          _RoleCard(
            icon: Icons.temple_hindu_rounded,
            color: const Color(0xFF8B1A2B),
            title: langSvc.t('role_purohit'),
            subtitle: langSvc.t('role_purohit_desc'),
            onTap: onPickPurohit,
          ),
          const SizedBox(height: 24),
          TextButton.icon(
            onPressed: () => showPrivacyPolicyDialog(context, langSvc.lang),
            icon: const Icon(Icons.privacy_tip_outlined, size: 18),
            label: Text(langSvc.t('privacy_and_data')),
          ),
        ],
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _RoleCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: color.withOpacity(0.3)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: color.withOpacity(0.14),
                child: Icon(icon, color: color, size: 30),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withOpacity(0.72),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios_rounded, size: 18, color: color),
            ],
          ),
        ),
      ),
    );
  }
}

class _ApprovalGateScreen extends StatelessWidget {
  final bool isSuspended;
  final String lang;

  const _ApprovalGateScreen({required this.isSuspended, required this.lang});

  @override
  Widget build(BuildContext context) {
    final svc = context.watch<PurohitSevaService>();
    final langSvc = context.watch<PurohitLangService>();
    final adminPhone = svc.config.adminPhone;

    return Scaffold(
      appBar: AppBar(
        title: Text(langSvc.t('app_title')),
        actions: [
          if (svc.isAdmin)
            IconButton(
              icon: const Icon(Icons.admin_panel_settings_rounded),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const PurohitAdminDashboardScreen(),
                ),
              ),
            ),
          TextButton(
            onPressed: () => svc.selectRole('client'),
            child: Text(
              langSvc.t('switch_to_client'),
              style: const TextStyle(color: Colors.white),
            ),
          ),
          const LanguageSwitcherButton(),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Card(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18)),
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isSuspended
                          ? Icons.pause_circle_filled_rounded
                          : Icons.hourglass_top_rounded,
                      size: 56,
                      color: isSuspended ? Colors.red : Colors.amber.shade800,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      langSvc.t(isSuspended
                          ? 'suspended_title'
                          : 'waiting_approval_title'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 19, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      langSvc.t('waiting_approval_body'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 13.5, height: 1.5),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .primary
                            .withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'Gmail: ${svc.email ?? ''}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (adminPhone.isNotEmpty) ...[
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () =>
                                  ContactLauncher.callPhone(adminPhone),
                              icon: const Icon(Icons.call_rounded),
                              label: Text(langSvc.t('contact_admin_call')),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green.shade700,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () => ContactLauncher.openWhatsApp(
                                adminPhone,
                                message:
                                    'Namaskara Admin! Please approve my Purohit Gmail (${svc.email}) on Bharatiyam Grantha Sudha.',
                              ),
                              icon: const Icon(Icons.chat_rounded),
                              label: Text(langSvc.t('contact_admin_wa')),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                    ] else ...[
                      const Text(
                        'Admin contact number not configured yet. Please contact goureesha@gmail.com.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12.5, color: Colors.grey),
                      ),
                      const SizedBox(height: 12),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const PurohitOnboardingScreen(
                                    isEditing: true),
                              ),
                            ),
                            icon: const Icon(Icons.edit_outlined, size: 18),
                            label: const Text('Edit Profile'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: svc.isLoading
                                ? null
                                : () => svc.refreshApprovalStatus(),
                            icon: const Icon(Icons.refresh_rounded, size: 18),
                            label: Text(langSvc.t('refresh')),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
