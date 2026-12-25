import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../services/auth_service.dart';
import '../data/karnataka_districts.dart';
import '../data/pooja_master_data.dart';
import '../l10n/purohit_l10n.dart';
import '../models/purohit_models.dart';
import '../services/purohit_admin_service.dart';
import '../services/purohit_seva_service.dart';
import '../utils/contact_launcher.dart';
import '../widgets/purohit_common_widgets.dart';

class PurohitAdminDashboardScreen extends StatefulWidget {
  const PurohitAdminDashboardScreen({super.key});

  @override
  State<PurohitAdminDashboardScreen> createState() =>
      _PurohitAdminDashboardScreenState();
}

class _PurohitAdminDashboardScreenState
    extends State<PurohitAdminDashboardScreen> {
  final _adminSvc = PurohitAdminService();
  int _selectedSection = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<PurohitSevaService>().registerAdminInboxUid();
      }
    });
  }

  static const _sections = [
    (Icons.dashboard_rounded, 'Overview'),
    (Icons.pending_actions_rounded, 'Pending Purohits'),
    (Icons.verified_user_rounded, 'Approved Gmails'),
    (Icons.people_rounded, 'Users & Activity'),
    (Icons.work_outline_rounded, 'Jobs & Peer'),
    (Icons.flag_rounded, 'Client Flags'),
    (Icons.admin_panel_settings_rounded, 'Admins'),
    (Icons.tune_rounded, 'Config'),
    (Icons.cleaning_services_rounded, 'Cleanup & Logs'),
  ];

  @override
  Widget build(BuildContext context) {
    final svc = context.watch<PurohitSevaService>();
    final auth = context.watch<AuthService>();

    if (!svc.isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Purohit Seva Admin')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Access denied. Only authorized admins can view this dashboard.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16),
            ),
          ),
        ),
      );
    }

    final isWide = MediaQuery.of(context).size.width >= 900;
    final adminUid = auth.uid ?? '';
    final adminEmail = (auth.email ?? '').toLowerCase();

    final body = _buildSection(
      _selectedSection,
      adminUid: adminUid,
      adminEmail: adminEmail,
      isSuperAdmin: svc.isSuperAdmin,
      config: svc.config,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text('Purohit Seva Admin · ${_sections[_selectedSection].$2}'),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Center(
              child: Text(
                svc.isSuperAdmin ? 'SUPER ADMIN' : 'ADMIN',
                style:
                    const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
      drawer: isWide
          ? null
          : Drawer(
              child: SafeArea(
                child: ListView(
                  children: [
                    DrawerHeader(
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          const Text(
                            'Bharatiyam Admin',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            adminEmail,
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    for (int i = 0; i < _sections.length; i++)
                      ListTile(
                        selected: _selectedSection == i,
                        leading: Icon(_sections[i].$1),
                        title: Text(_sections[i].$2),
                        onTap: () {
                          setState(() => _selectedSection = i);
                          Navigator.pop(context);
                        },
                      ),
                  ],
                ),
              ),
            ),
      body: isWide
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: _selectedSection,
                  extended: MediaQuery.of(context).size.width >= 1150,
                  onDestinationSelected: (i) =>
                      setState(() => _selectedSection = i),
                  destinations: _sections
                      .map((s) => NavigationRailDestination(
                            icon: Icon(s.$1),
                            label: Text(s.$2),
                          ))
                      .toList(),
                ),
                const VerticalDivider(width: 1),
                Expanded(child: body),
              ],
            )
          : body,
    );
  }

  Widget _buildSection(
    int idx, {
    required String adminUid,
    required String adminEmail,
    required bool isSuperAdmin,
    required PurohitSevaConfig config,
  }) {
    switch (idx) {
      case 0:
        return _OverviewTab(adminSvc: _adminSvc);
      case 1:
        return _PendingPurohitsTab(
          adminSvc: _adminSvc,
          adminUid: adminUid,
          adminEmail: adminEmail,
        );
      case 2:
        return _ApprovedGmailsTab(
          adminSvc: _adminSvc,
          adminUid: adminUid,
          adminEmail: adminEmail,
        );
      case 3:
        return _UsersActivityTab(
          adminSvc: _adminSvc,
          adminUid: adminUid,
          adminEmail: adminEmail,
        );
      case 4:
        return _JobsAndPeerTab(
          adminSvc: _adminSvc,
          adminUid: adminUid,
          adminEmail: adminEmail,
        );
      case 5:
        return _FlagsTab(
          adminSvc: _adminSvc,
          adminUid: adminUid,
          adminEmail: adminEmail,
        );
      case 6:
        return _AdminsTab(
          adminSvc: _adminSvc,
          adminUid: adminUid,
          adminEmail: adminEmail,
          isSuperAdmin: isSuperAdmin,
        );
      case 7:
        return _ConfigTab(
          adminSvc: _adminSvc,
          adminUid: adminUid,
          adminEmail: adminEmail,
          initialConfig: config,
        );
      default:
        return _CleanupAndLogsTab(
          adminSvc: _adminSvc,
          adminUid: adminUid,
          adminEmail: adminEmail,
          isSuperAdmin: isSuperAdmin,
          config: config,
        );
    }
  }
}

// ── 0. OVERVIEW ─────────────────────────────────────────────────────────────
class _OverviewTab extends StatelessWidget {
  final PurohitAdminService adminSvc;
  const _OverviewTab({required this.adminSvc});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
      stream: adminSvc.streamAllUsers(),
      builder: (_, usersSnap) {
        final users = usersSnap.data ?? const [];
        return StreamBuilder<List<PurohitProfile>>(
          stream: adminSvc.streamAllPurohits(),
          builder: (_, pSnap) {
            final purohits = pSnap.data ?? const [];
            final activeP = purohits.where((p) => p.isActive).length;
            final pendingP = purohits.where((p) => p.isPending).length;
            final suspendedP = purohits.where((p) => p.isSuspended).length;

            return StreamBuilder<List<ClientJob>>(
              stream: adminSvc.streamAllJobs(),
              builder: (_, jSnap) {
                final jobs = jSnap.data ?? const [];
                final openJ = jobs.where((j) => j.isOpen).length;
                final urgentJ =
                    jobs.where((j) => j.isOpen && j.urgent).length;
                final filledJ =
                    jobs.where((j) => j.status == 'filled').length;

                return StreamBuilder<List<PeerRequest>>(
                  stream: adminSvc.streamAllPeerRequests(),
                  builder: (_, peerSnap) {
                    final peers = peerSnap.data ?? const [];
                    final openPeers = peers.where((r) => r.isOpen).length;

                    return StreamBuilder<List<ClientFlag>>(
                      stream: adminSvc.streamAllFlags(),
                      builder: (_, fSnap) {
                        final activeFlags = (fSnap.data ?? const [])
                            .where((f) => !f.removed)
                            .length;

                        return ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              children: [
                                _KpiCard(
                                  title: 'Total Users',
                                  value: '${users.length}',
                                  sub: 'Google accounts',
                                  color: Colors.indigo,
                                ),
                                _KpiCard(
                                  title: 'Approved Purohits',
                                  value: '$activeP',
                                  sub: '$pendingP pending · $suspendedP suspended',
                                  color: Colors.green.shade700,
                                ),
                                _KpiCard(
                                  title: 'Open Client Jobs',
                                  value: '$openJ',
                                  sub: '$urgentJ urgent · $filledJ filled',
                                  color: Colors.deepOrange,
                                ),
                                _KpiCard(
                                  title: 'Peer Requests',
                                  value: '${peers.length}',
                                  sub: '$openPeers open',
                                  color: Colors.teal,
                                ),
                                _KpiCard(
                                  title: 'Active Client Flags',
                                  value: '$activeFlags',
                                  sub: 'Hidden from clients',
                                  color: Colors.red.shade700,
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Spark Free Plan Quota Watch',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Limits: 50,000 reads/day · 20,000 writes/day · 1 GB storage.\n'
                                      'Current purohits: ${purohits.length} / 3,000 launch target.\n'
                                      'Tip: Check Firebase Console → Firestore → Usage weekly. Move to Blaze when daily reads regularly exceed 35,000 or before turning on Google Play Billing.',
                                      style: const TextStyle(
                                          fontSize: 13, height: 1.45),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String title;
  final String value;
  final String sub;
  final Color color;

  const _KpiCard({
    required this.title,
    required this.value,
    required this.sub,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 210,
      child: Card(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: color.withOpacity(0.35)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600)),
              const SizedBox(height: 6),
              Text(value,
                  style: TextStyle(
                      fontSize: 28, fontWeight: FontWeight.bold, color: color)),
              const SizedBox(height: 4),
              Text(sub, style: const TextStyle(fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}

// ── 1. PENDING PUROHITS ─────────────────────────────────────────────────────
class _PendingPurohitsTab extends StatelessWidget {
  final PurohitAdminService adminSvc;
  final String adminUid;
  final String adminEmail;

  const _PendingPurohitsTab({
    required this.adminSvc,
    required this.adminUid,
    required this.adminEmail,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<PurohitProfile>>(
      stream: adminSvc.streamAllPurohits(),
      builder: (context, snap) {
        final pending =
            (snap.data ?? const []).where((p) => p.isPending).toList();
        if (pending.isEmpty) {
          return const Center(
              child: Text('No purohits waiting for approval right now.'));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(14),
          itemCount: pending.length,
          itemBuilder: (_, i) {
            final p = pending[i];
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.name,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
                    Text('Gmail: ${p.email} · Phone: ${p.phone}'),
                    Text(
                      'Work Area: ${p.workDistricts.map((d) => KarnatakaDistricts.labelFor(d, 'en')).join(', ')}',
                    ),
                    Text(
                      'Shakha: ${PurohitL10n.shakhaLabel(p.shakha, 'en')} · '
                      '${p.poojas.length} poojas · ${p.experienceYears} yrs exp',
                    ),
                    if (p.bio.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(p.bio, style: const TextStyle(fontSize: 12.5)),
                    ],
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green.shade700,
                              foregroundColor: Colors.white),
                          onPressed: () async {
                            await adminSvc.approvePurohit(
                              adminUid: adminUid,
                              adminEmail: adminEmail,
                              purohitEmail: p.email,
                              purohitUid: p.uid,
                            );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Approved ${p.email}')),
                              );
                            }
                          },
                          icon: const Icon(Icons.check_rounded, size: 18),
                          label: const Text('Approve Gmail'),
                        ),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.red),
                          onPressed: () async {
                            await adminSvc.rejectPendingPurohit(
                              adminUid: adminUid,
                              adminEmail: adminEmail,
                              purohitUid: p.uid,
                              purohitEmail: p.email,
                            );
                          },
                          icon: const Icon(Icons.close_rounded, size: 18),
                          label: const Text('Reject'),
                        ),
                        TextButton.icon(
                          onPressed: () => ContactLauncher.callPhone(p.phone),
                          icon: const Icon(Icons.call_rounded, size: 17),
                          label: const Text('Call'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

// ── 2. APPROVED GMAILS (PRE-APPROVE / SUSPEND) ──────────────────────────────
class _ApprovedGmailsTab extends StatefulWidget {
  final PurohitAdminService adminSvc;
  final String adminUid;
  final String adminEmail;

  const _ApprovedGmailsTab({
    required this.adminSvc,
    required this.adminUid,
    required this.adminEmail,
  });

  @override
  State<_ApprovedGmailsTab> createState() => _ApprovedGmailsTabState();
}

class _ApprovedGmailsTabState extends State<_ApprovedGmailsTab> {
  final _emailCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  String _search = '';

  @override
  void dispose() {
    _emailCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _addGmail() async {
    final email = _emailCtrl.text.trim().toLowerCase();
    if (!email.contains('@')) return;
    await widget.adminSvc.approvePurohit(
      adminUid: widget.adminUid,
      adminEmail: widget.adminEmail,
      purohitEmail: email,
      note: _noteCtrl.text.trim(),
    );
    _emailCtrl.clear();
    _noteCtrl.clear();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Pre-approved $email')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Pre-Approve a Purohit Gmail',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                const SizedBox(height: 8),
                TextField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Purohit Gmail Address',
                    hintText: 'purohit@gmail.com',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _noteCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Note (e.g., Matha / Reference)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                ElevatedButton.icon(
                  onPressed: _addGmail,
                  icon: const Icon(Icons.person_add_alt_1_rounded),
                  label: const Text('Add to Approved Gmails'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          decoration: const InputDecoration(
            hintText: 'Search approved Gmails...',
            prefixIcon: Icon(Icons.search_rounded),
            border: OutlineInputBorder(),
            isDense: true,
          ),
          onChanged: (v) => setState(() => _search = v.trim().toLowerCase()),
        ),
        const SizedBox(height: 10),
        StreamBuilder<List<ApprovedPurohitRecord>>(
          stream: widget.adminSvc.streamApprovedGmails(),
          builder: (_, snap) {
            final list = (snap.data ?? const [])
                .where((r) =>
                    _search.isEmpty ||
                    r.email.contains(_search) ||
                    r.note.toLowerCase().contains(_search))
                .toList();
            return Column(
              children: list.map((r) {
                final isActive = r.status == 'active';
                return Card(
                  child: ListTile(
                    title: Text(r.email,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(
                      'Status: ${r.status} · By ${r.approvedBy}'
                      '${r.note.isNotEmpty ? ' · ${r.note}' : ''}',
                    ),
                    trailing: Wrap(
                      spacing: 4,
                      children: [
                        if (isActive)
                          TextButton(
                            onPressed: () => widget.adminSvc.suspendPurohit(
                              adminUid: widget.adminUid,
                              adminEmail: widget.adminEmail,
                              purohitEmail: r.email,
                            ),
                            child: const Text('Suspend',
                                style: TextStyle(color: Colors.orange)),
                          )
                        else
                          TextButton(
                            onPressed: () => widget.adminSvc.approvePurohit(
                              adminUid: widget.adminUid,
                              adminEmail: widget.adminEmail,
                              purohitEmail: r.email,
                            ),
                            child: const Text('Activate',
                                style: TextStyle(color: Colors.green)),
                          ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline_rounded,
                              color: Colors.red),
                          onPressed: () => widget.adminSvc.removeApprovedGmail(
                            adminUid: widget.adminUid,
                            adminEmail: widget.adminEmail,
                            email: r.email,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}

// ── 3. USERS & ACTIVITY ─────────────────────────────────────────────────────
class _UsersActivityTab extends StatefulWidget {
  final PurohitAdminService adminSvc;
  final String adminUid;
  final String adminEmail;

  const _UsersActivityTab({
    required this.adminSvc,
    required this.adminUid,
    required this.adminEmail,
  });

  @override
  State<_UsersActivityTab> createState() => _UsersActivityTabState();
}

class _UsersActivityTabState extends State<_UsersActivityTab> {
  String _search = '';
  String _roleFilter = 'all';

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
      stream: widget.adminSvc.streamAllUsers(),
      builder: (_, uSnap) {
        final userDocs = uSnap.data ?? const [];
        return StreamBuilder<List<PurohitProfile>>(
          stream: widget.adminSvc.streamAllPurohits(),
          builder: (_, pSnap) {
            final pMap = {
              for (final p in (pSnap.data ?? const <PurohitProfile>[])) p.uid: p,
            };
            return StreamBuilder<List<ClientJob>>(
              stream: widget.adminSvc.streamAllJobs(),
              builder: (_, jSnap) {
                final jobs = jSnap.data ?? const [];
                final jobsByClient = <String, int>{};
                for (final j in jobs) {
                  jobsByClient[j.clientUid] =
                      (jobsByClient[j.clientUid] ?? 0) + 1;
                }

                final filtered = userDocs.where((doc) {
                  final d = doc.data();
                  final name =
                      (d['fullName'] ?? d['displayName'] ?? '').toString();
                  final email = (d['email'] ?? '').toString();
                  final phone = (d['phone'] ?? '').toString();
                  final status = (d['status'] ?? 'active').toString();
                  final roles = (d['roles'] as List<dynamic>? ?? const [])
                      .map((e) => e.toString())
                      .toList();

                  if (_roleFilter == 'purohit' && !pMap.containsKey(doc.id)) {
                    return false;
                  }
                  if (_roleFilter == 'client' && !roles.contains('client')) {
                    return false;
                  }
                  if (_roleFilter == 'blocked' && status != 'blocked') {
                    return false;
                  }
                  if (_search.isNotEmpty) {
                    final hay = '$name $email $phone ${doc.id}'.toLowerCase();
                    if (!hay.contains(_search)) return false;
                  }
                  return true;
                }).toList();

                return ListView(
                  padding: const EdgeInsets.all(14),
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            decoration: const InputDecoration(
                              hintText: 'Search Gmail, name, phone, UID...',
                              prefixIcon: Icon(Icons.search_rounded),
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            onChanged: (v) =>
                                setState(() => _search = v.trim().toLowerCase()),
                          ),
                        ),
                        const SizedBox(width: 8),
                        DropdownButton<String>(
                          value: _roleFilter,
                          items: const [
                            DropdownMenuItem(value: 'all', child: Text('All')),
                            DropdownMenuItem(
                                value: 'purohit', child: Text('Purohits')),
                            DropdownMenuItem(
                                value: 'client', child: Text('Clients')),
                            DropdownMenuItem(
                                value: 'blocked', child: Text('Blocked')),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _roleFilter = v);
                          },
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton.icon(
                          onPressed: () {
                            final buf = StringBuffer(
                              'UID,Name,Email,Phone,Status,JobsPosted,PurohitStatus,PurohitJobsDone,AvgRating\n',
                            );
                            for (final doc in filtered) {
                              final d = doc.data();
                              final p = pMap[doc.id];
                              buf.writeln(
                                '"${doc.id}","${d['fullName'] ?? d['displayName'] ?? ''}",'
                                '"${d['email'] ?? ''}","${d['phone'] ?? ''}",'
                                '"${d['status'] ?? 'active'}",${jobsByClient[doc.id] ?? 0},'
                                '"${p?.status ?? ''}",${p?.jobsDone ?? 0},'
                                '${p != null ? p.avgRating.toStringAsFixed(1) : ''}',
                              );
                            }
                            Clipboard.setData(
                                ClipboardData(text: buf.toString()));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('CSV copied to clipboard!')),
                            );
                          },
                          icon: const Icon(Icons.copy_rounded, size: 17),
                          label: const Text('Copy CSV'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text('Showing ${filtered.length} users',
                        style: const TextStyle(fontSize: 12, color: Colors.grey)),
                    const SizedBox(height: 6),
                    for (final doc in filtered) ...[
                      Builder(builder: (_) {
                        final d = doc.data();
                        final name =
                            (d['fullName'] ?? d['displayName'] ?? 'User')
                                .toString();
                        final email = (d['email'] ?? '').toString();
                        final phone = (d['phone'] ?? '').toString();
                        final blocked = (d['status'] ?? 'active') == 'blocked';
                        final p = pMap[doc.id];
                        final posted = jobsByClient[doc.id] ?? 0;

                        return Card(
                          child: ListTile(
                            title: Row(
                              children: [
                                Expanded(
                                  child: Text(name,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold)),
                                ),
                                if (blocked)
                                  const StatusPill(
                                      label: 'BLOCKED', color: Colors.red),
                              ],
                            ),
                            subtitle: Text(
                              '$email · UID: ${doc.id}\n'
                              'Phone: ${phone.isNotEmpty ? phone : '—'} · Jobs posted: $posted'
                              '${p != null ? '\nPurohit (${p.status}): ${p.jobsDone} done · ★ ${p.avgRating.toStringAsFixed(1)} · ${p.cancellations} cancels' : ''}',
                            ),
                            isThreeLine: true,
                            trailing: TextButton(
                              onPressed: () => widget.adminSvc.toggleBlockUser(
                                adminUid: widget.adminUid,
                                adminEmail: widget.adminEmail,
                                targetUid: doc.id,
                                targetEmail: email,
                                block: !blocked,
                              ),
                              child: Text(
                                blocked ? 'Unblock' : 'Block',
                                style: TextStyle(
                                    color: blocked ? Colors.green : Colors.red),
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  ],
                );
              },
            );
          },
        );
      },
    );
  }
}

// ── 4. JOBS & PEER REQUESTS ─────────────────────────────────────────────────
class _JobsAndPeerTab extends StatelessWidget {
  final PurohitAdminService adminSvc;
  final String adminUid;
  final String adminEmail;

  const _JobsAndPeerTab({
    required this.adminSvc,
    required this.adminUid,
    required this.adminEmail,
  });

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          const TabBar(
            tabs: [
              Tab(text: 'Client Jobs'),
              Tab(text: 'Peer Requests'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                StreamBuilder<List<ClientJob>>(
                  stream: adminSvc.streamAllJobs(),
                  builder: (_, snap) {
                    final list = snap.data ?? const [];
                    return ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: list.length,
                      itemBuilder: (_, i) {
                        final j = list[i];
                        return Card(
                          child: ListTile(
                            title: Text(
                              '${PoojaMasterData.labelFor(j.poojaCode, 'en', otherText: j.otherText)}'
                              '${j.urgent ? ' [URGENT]' : ''}',
                            ),
                            subtitle: Text(
                              'By ${j.clientName} · ${KarnatakaDistricts.labelFor(j.district, 'en')} · '
                              '${ContactLauncher.formatDate(j.poojaDate)} · Status: ${j.status}',
                            ),
                            trailing: j.isOpen
                                ? TextButton(
                                    onPressed: () => adminSvc.removeFakeJob(
                                      adminUid: adminUid,
                                      adminEmail: adminEmail,
                                      job: j,
                                    ),
                                    child: const Text('Remove',
                                        style: TextStyle(color: Colors.red)),
                                  )
                                : null,
                          ),
                        );
                      },
                    );
                  },
                ),
                StreamBuilder<List<PeerRequest>>(
                  stream: adminSvc.streamAllPeerRequests(),
                  builder: (_, snap) {
                    final list = snap.data ?? const [];
                    return ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: list.length,
                      itemBuilder: (_, i) {
                        final r = list[i];
                        return Card(
                          child: ListTile(
                            title: Text(
                              '${PoojaMasterData.labelFor(r.poojaCode, 'en', otherText: r.otherText)} '
                              '(${r.approvedCount}/${r.positions})',
                            ),
                            subtitle: Text(
                              'By ${r.posterName} · ${KarnatakaDistricts.labelFor(r.district, 'en')} · '
                              '${ContactLauncher.formatDateTime(r.start)} · Status: ${r.status}',
                            ),
                            trailing: r.isOpen
                                ? TextButton(
                                    onPressed: () =>
                                        adminSvc.removeFakePeerRequest(
                                      adminUid: adminUid,
                                      adminEmail: adminEmail,
                                      req: r,
                                    ),
                                    child: const Text('Close',
                                        style: TextStyle(color: Colors.red)),
                                  )
                                : null,
                          ),
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── 5. CLIENT FLAGS ─────────────────────────────────────────────────────────
class _FlagsTab extends StatelessWidget {
  final PurohitAdminService adminSvc;
  final String adminUid;
  final String adminEmail;

  const _FlagsTab({
    required this.adminSvc,
    required this.adminUid,
    required this.adminEmail,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ClientFlag>>(
      stream: adminSvc.streamAllFlags(),
      builder: (_, snap) {
        final flags = snap.data ?? const [];
        if (flags.isEmpty) {
          return const Center(child: Text('No client flags recorded.'));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(14),
          itemCount: flags.length,
          itemBuilder: (_, i) {
            final f = flags[i];
            return Card(
              child: ListTile(
                leading: Icon(
                  Icons.flag_rounded,
                  color: f.removed ? Colors.grey : Colors.red,
                ),
                title: Text(
                  '${f.clientName.isNotEmpty ? f.clientName : f.clientUid} — '
                  '${PurohitL10n.flagReasonLabel(f.reason, 'en')}',
                ),
                subtitle: Text(
                  'Reported by ${f.byPurohitName} · Job: ${f.jobId}'
                  '${f.note.isNotEmpty ? '\nNote: ${f.note}' : ''}'
                  '${f.removed ? '\n[REMOVED BY ADMIN]' : ''}',
                ),
                isThreeLine: true,
                trailing: f.removed
                    ? null
                    : Wrap(
                        spacing: 4,
                        children: [
                          TextButton(
                            onPressed: () => adminSvc.removeClientFlag(
                              adminUid: adminUid,
                              adminEmail: adminEmail,
                              flagId: f.id,
                            ),
                            child: const Text('Dismiss'),
                          ),
                          TextButton(
                            onPressed: () => adminSvc.toggleBlockUser(
                              adminUid: adminUid,
                              adminEmail: adminEmail,
                              targetUid: f.clientUid,
                              targetEmail: f.clientName,
                              block: true,
                            ),
                            child: const Text('Block Client',
                                style: TextStyle(color: Colors.red)),
                          ),
                        ],
                      ),
              ),
            );
          },
        );
      },
    );
  }
}

// ── 6. ADMINS MANAGEMENT ────────────────────────────────────────────────────
class _AdminsTab extends StatefulWidget {
  final PurohitAdminService adminSvc;
  final String adminUid;
  final String adminEmail;
  final bool isSuperAdmin;

  const _AdminsTab({
    required this.adminSvc,
    required this.adminUid,
    required this.adminEmail,
    required this.isSuperAdmin,
  });

  @override
  State<_AdminsTab> createState() => _AdminsTabState();
}

class _AdminsTabState extends State<_AdminsTab> {
  final _uidCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  String _role = 'admin';

  @override
  void dispose() {
    _uidCtrl.dispose();
    _emailCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Bootstrap Super Admins',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                for (final e in PurohitSevaService.bootstrapSuperAdmins)
                  Text('• $e (Super Admin)'),
              ],
            ),
          ),
        ),
        if (widget.isSuperAdmin) ...[
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Add Additional Admin',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 4),
                  const Text(
                    'Copy the user\'s UID from "Users & Activity" tab after they sign in once.',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _uidCtrl,
                    decoration: const InputDecoration(
                      labelText: 'User Firebase UID *',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _emailCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Admin Gmail *',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _nameCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Name',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      DropdownButton<String>(
                        value: _role,
                        items: const [
                          DropdownMenuItem(value: 'admin', child: Text('Admin')),
                          DropdownMenuItem(
                              value: 'super', child: Text('Super Admin')),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _role = v);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton.icon(
                    onPressed: () async {
                      if (_uidCtrl.text.trim().isEmpty ||
                          !_emailCtrl.text.contains('@')) return;
                      await widget.adminSvc.addAdmin(
                        adminUid: widget.adminUid,
                        adminEmail: widget.adminEmail,
                        newAdminUid: _uidCtrl.text.trim(),
                        newAdminEmail: _emailCtrl.text.trim(),
                        newAdminName: _nameCtrl.text.trim(),
                        role: _role,
                      );
                      _uidCtrl.clear();
                      _emailCtrl.clear();
                      _nameCtrl.clear();
                    },
                    icon: const Icon(Icons.add_moderator_rounded),
                    label: const Text('Add Admin'),
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        StreamBuilder<List<AdminRecord>>(
          stream: widget.adminSvc.streamAdmins(),
          builder: (_, snap) {
            final list = snap.data ?? const [];
            return Column(
              children: list.map((a) {
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.shield_outlined),
                    title: Text('${a.name.isNotEmpty ? a.name : a.email} (${a.role})'),
                    subtitle: Text('${a.email} · UID: ${a.uid} · Added by ${a.addedBy}'),
                    trailing: widget.isSuperAdmin
                        ? IconButton(
                            icon: const Icon(Icons.delete_outline_rounded,
                                color: Colors.red),
                            onPressed: () => widget.adminSvc.removeAdmin(
                              adminUid: widget.adminUid,
                              adminEmail: widget.adminEmail,
                              targetUid: a.uid,
                              targetEmail: a.email,
                            ),
                          )
                        : null,
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}

// ── 7. CONFIG ───────────────────────────────────────────────────────────────
class _ConfigTab extends StatefulWidget {
  final PurohitAdminService adminSvc;
  final String adminUid;
  final String adminEmail;
  final PurohitSevaConfig initialConfig;

  const _ConfigTab({
    required this.adminSvc,
    required this.adminUid,
    required this.adminEmail,
    required this.initialConfig,
  });

  @override
  State<_ConfigTab> createState() => _ConfigTabState();
}

class _ConfigTabState extends State<_ConfigTab> {
  late TextEditingController _adminPhoneCtrl;
  late TextEditingController _maxDistCtrl;
  late TextEditingController _urgentHoursCtrl;
  late TextEditingController _phoneRetCtrl;
  late TextEditingController _logRetCtrl;
  late TextEditingController _dirViewsCtrl;

  @override
  void initState() {
    super.initState();
    final c = widget.initialConfig;
    _adminPhoneCtrl = TextEditingController(text: c.adminPhone);
    _maxDistCtrl = TextEditingController(text: '${c.maxWorkDistricts}');
    _urgentHoursCtrl = TextEditingController(text: '${c.urgentHours}');
    _phoneRetCtrl = TextEditingController(text: '${c.phoneRetentionDays}');
    _logRetCtrl = TextEditingController(text: '${c.logRetentionDays}');
    _dirViewsCtrl =
        TextEditingController(text: '${c.dailyDirectoryPhoneViews}');
  }

  @override
  void dispose() {
    _adminPhoneCtrl.dispose();
    _maxDistCtrl.dispose();
    _urgentHoursCtrl.dispose();
    _phoneRetCtrl.dispose();
    _logRetCtrl.dispose();
    _dirViewsCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          controller: _adminPhoneCtrl,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(
            labelText: 'Admin Contact / WhatsApp Phone (for pending purohits)',
            hintText: '+91 98XXXXXXXX',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _maxDistCtrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Max Work Districts per Purohit (1–5)',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _urgentHoursCtrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Urgent Window (hours)',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _phoneRetCtrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Client Phone Retention (days after pooja)',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _logRetCtrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Audit Log Retention (days)',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _dirViewsCtrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Daily Directory Phone Views per Client',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: () async {
            final updated = PurohitSevaConfig(
              adminPhone: _adminPhoneCtrl.text.trim(),
              maxWorkDistricts:
                  (int.tryParse(_maxDistCtrl.text.trim()) ?? 5).clamp(1, 5),
              urgentHours: int.tryParse(_urgentHoursCtrl.text.trim()) ?? 48,
              phoneRetentionDays: int.tryParse(_phoneRetCtrl.text.trim()) ?? 7,
              logRetentionDays: int.tryParse(_logRetCtrl.text.trim()) ?? 90,
              dailyDirectoryPhoneViews:
                  (int.tryParse(_dirViewsCtrl.text.trim()) ?? 30).clamp(1, 30),
            );
            await widget.adminSvc.updateConfig(
              adminUid: widget.adminUid,
              adminEmail: widget.adminEmail,
              config: updated,
            );
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Configuration saved!')),
              );
            }
          },
          icon: const Icon(Icons.save_rounded),
          label: const Text('Save Configuration'),
        ),
      ],
    );
  }
}

// ── 8. CLEANUP & AUDIT LOG ──────────────────────────────────────────────────
class _CleanupAndLogsTab extends StatefulWidget {
  final PurohitAdminService adminSvc;
  final String adminUid;
  final String adminEmail;
  final bool isSuperAdmin;
  final PurohitSevaConfig config;

  const _CleanupAndLogsTab({
    required this.adminSvc,
    required this.adminUid,
    required this.adminEmail,
    required this.isSuperAdmin,
    required this.config,
  });

  @override
  State<_CleanupAndLogsTab> createState() => _CleanupAndLogsTabState();
}

class _CleanupAndLogsTabState extends State<_CleanupAndLogsTab> {
  bool _running = false;
  CleanupReport? _lastReport;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Manual Retention Cleanup (Spark Plan)',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                const SizedBox(height: 6),
                Text(
                  'Expires past-date jobs & peer posts, deletes client phone docs older than ${widget.config.phoneRetentionDays} days after pooja, and purges audit logs older than ${widget.config.logRetentionDays} days.',
                  style: const TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: _running
                      ? null
                      : () async {
                          setState(() => _running = true);
                          final rep = await widget.adminSvc.runCleanup(
                            adminUid: widget.adminUid,
                            adminEmail: widget.adminEmail,
                            isSuperAdmin: widget.isSuperAdmin,
                            config: widget.config,
                          );
                          if (mounted) {
                            setState(() {
                              _running = false;
                              _lastReport = rep;
                            });
                          }
                        },
                  icon: _running
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.cleaning_services_rounded),
                  label: const Text('Run Cleanup Now'),
                ),
                if (_lastReport != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Done: ${_lastReport!.expiredJobsClosed} jobs expired · '
                    '${_lastReport!.privatePhonesDeleted} phone docs deleted · '
                    '${_lastReport!.expiredPeerRequestsClosed} peer requests closed · '
                    '${_lastReport!.oldAuditLogsDeleted} old logs purged.',
                    style: TextStyle(
                        color: Colors.green.shade800,
                        fontWeight: FontWeight.w600),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        const Text('Audit Log (90-day immutable trail)',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        StreamBuilder<List<AuditLogEntry>>(
          stream: widget.adminSvc.streamAuditLogs(),
          builder: (_, snap) {
            final logs = snap.data ?? const [];
            if (logs.isEmpty) {
              return const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No audit actions logged yet.'),
                ),
              );
            }
            return Column(
              children: logs.map((l) {
                return Card(
                  child: ListTile(
                    dense: true,
                    title: Text('${l.action} → ${l.target}',
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(
                      '${l.adminEmail}'
                      '${l.details.isNotEmpty ? ' · ${l.details}' : ''}'
                      '${l.at != null ? ' · ${ContactLauncher.formatDateTime(l.at!)}' : ''}',
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}
