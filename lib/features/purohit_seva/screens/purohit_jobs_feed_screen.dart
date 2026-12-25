import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../data/karnataka_districts.dart';
import '../data/pooja_master_data.dart';
import '../l10n/purohit_l10n.dart';
import '../models/purohit_models.dart';
import '../services/purohit_seva_service.dart';
import '../utils/contact_launcher.dart';
import '../widgets/purohit_common_widgets.dart';

class PurohitJobsFeedScreen extends StatefulWidget {
  const PurohitJobsFeedScreen({super.key});

  @override
  State<PurohitJobsFeedScreen> createState() => _PurohitJobsFeedScreenState();
}

class _PurohitJobsFeedScreenState extends State<PurohitJobsFeedScreen> {
  bool _myWorkAreaOnly = true;
  bool _urgentOnly = false;
  bool _onlineOnly = false;
  String? _selectedPooja;

  @override
  Widget build(BuildContext context) {
    final svc = context.watch<PurohitSevaService>();
    final langSvc = context.watch<PurohitLangService>();
    final lang = langSvc.lang;
    final profile = svc.myProfile;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                FilterChip(
                  label: const Text('My Work Area'),
                  selected: _myWorkAreaOnly,
                  onSelected: (v) => setState(() => _myWorkAreaOnly = v),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: Text(langSvc.t('urgent')),
                  selectedColor: Colors.red.shade100,
                  selected: _urgentOnly,
                  onSelected: (v) => setState(() => _urgentOnly = v),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: Text(langSvc.t('online')),
                  selected: _onlineOnly,
                  onSelected: (v) => setState(() => _onlineOnly = v),
                ),
                const SizedBox(width: 8),
                ActionChip(
                  avatar: const Icon(Icons.filter_list_rounded, size: 16),
                  label: Text(
                    _selectedPooja == null
                        ? langSvc.t('pooja_type')
                        : PoojaMasterData.labelFor(_selectedPooja!, lang),
                  ),
                  onPressed: () async {
                    final code = await showPoojaPickerSheet(
                      context,
                      lang: lang,
                      selectedCode: _selectedPooja,
                    );
                    setState(() => _selectedPooja = code);
                  },
                ),
                if (_selectedPooja != null)
                  IconButton(
                    icon: const Icon(Icons.clear_rounded, size: 18),
                    onPressed: () => setState(() => _selectedPooja = null),
                  ),
              ],
            ),
          ),
        ),
        Expanded(
          child: StreamBuilder<List<ClientJob>>(
            stream: svc.streamOpenJobs(),
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              var jobs = (snap.data ?? const [])
                  .where((j) => !j.isPastDate)
                  .toList();

              if (_myWorkAreaOnly && profile != null) {
                jobs = jobs.where((j) => profile.coversJob(j)).toList();
              }
              if (_urgentOnly) {
                jobs = jobs.where((j) => j.urgent).toList();
              }
              if (_onlineOnly) {
                jobs = jobs.where((j) => j.isOnline).toList();
              }
              if (_selectedPooja != null) {
                jobs = jobs.where((j) => j.poojaCode == _selectedPooja).toList();
              }

              // Urgent jobs pinned to top
              jobs.sort((a, b) {
                if (a.urgent != b.urgent) return a.urgent ? -1 : 1;
                return (b.createdAt ?? DateTime(2000))
                    .compareTo(a.createdAt ?? DateTime(2000));
              });

              if (jobs.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      _myWorkAreaOnly
                          ? 'No open client jobs in your work area right now.'
                          : 'No open client jobs right now.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
                itemCount: jobs.length,
                itemBuilder: (_, idx) {
                  final job = jobs[idx];
                  final inArea = profile != null && profile.coversJob(job);
                  return _PurohitJobCard(job: job, inWorkArea: inArea);
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _PurohitJobCard extends StatelessWidget {
  final ClientJob job;
  final bool inWorkArea;

  const _PurohitJobCard({required this.job, required this.inWorkArea});

  @override
  Widget build(BuildContext context) {
    final langSvc = context.watch<PurohitLangService>();
    final lang = langSvc.lang;
    final primary = Theme.of(context).colorScheme.primary;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: job.urgent
            ? BorderSide(color: Colors.red.shade400, width: 1.4)
            : BorderSide.none,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          builder: (_) => _JobDetailSheet(job: job, inWorkArea: inWorkArea),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      PoojaMasterData.labelFor(
                        job.poojaCode,
                        lang,
                        otherText: job.otherText,
                      ),
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                  if (job.urgent) UrgentBadge(label: langSvc.t('urgent')),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  StatusPill(
                    label: job.isOnline
                        ? langSvc.t('online')
                        : KarnatakaDistricts.labelFor(job.district, lang),
                    color: inWorkArea ? primary : Colors.grey,
                  ),
                  StatusPill(
                    label: ContactLauncher.formatDate(job.poojaDate),
                    color: Colors.indigo,
                  ),
                  StatusPill(
                    label: '${job.purohitsNeeded} ${langSvc.t('tab_directory')}',
                    color: Colors.teal,
                  ),
                ],
              ),
              if (job.town.isNotEmpty || job.timeLabel.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  '${job.town}${job.town.isNotEmpty && job.timeLabel.isNotEmpty ? ' · ' : ''}${job.timeLabel}',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                ),
              ],
              if (!inWorkArea) ...[
                const SizedBox(height: 6),
                Text(
                  langSvc.t('outside_work_area'),
                  style: TextStyle(
                      fontSize: 11.5, color: Colors.orange.shade800),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _JobDetailSheet extends StatefulWidget {
  final ClientJob job;
  final bool inWorkArea;

  const _JobDetailSheet({required this.job, required this.inWorkArea});

  @override
  State<_JobDetailSheet> createState() => _JobDetailSheetState();
}

class _JobDetailSheetState extends State<_JobDetailSheet> {
  JobPrivateDetails? _privateDetails;
  Map<String, int> _flagSummary = const {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final svc = context.read<PurohitSevaService>();
    final flags = await svc.fetchClientFlagSummary(widget.job.clientUid);
    JobPrivateDetails? priv;
    if (widget.inWorkArea) {
      priv = await svc.readJobPrivateDetails(widget.job.id);
    }
    if (!mounted) return;
    setState(() {
      _flagSummary = flags;
      _privateDetails = priv;
      _loading = false;
    });
  }

  Future<void> _showFlagDialog() async {
    final svc = context.read<PurohitSevaService>();
    final langSvc = context.read<PurohitLangService>();
    final lang = langSvc.lang;
    String selectedReason = PurohitL10n.flagReasonCodes.first;
    final noteCtrl = TextEditingController();

    final submit = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(langSvc.t('flag_client')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'This flag is visible only to approved purohits and admin. The client will never see it.',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: selectedReason,
                isExpanded: true,
                decoration: const InputDecoration(border: OutlineInputBorder()),
                items: PurohitL10n.flagReasonCodes
                    .map((r) => DropdownMenuItem(
                          value: r,
                          child: Text(PurohitL10n.flagReasonLabel(r, lang)),
                        ))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => selectedReason = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: noteCtrl,
                maxLines: 2,
                maxLength: 350,
                decoration: InputDecoration(
                  labelText: langSvc.t('notes'),
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(langSvc.t('cancel')),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(langSvc.t('submit')),
            ),
          ],
        ),
      ),
    );

    if (submit == true && mounted) {
      final ok = await svc.flagClient(
        job: widget.job,
        reason: selectedReason,
        note: noteCtrl.text,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ok
                ? 'Flag recorded for other purohits.'
                : (svc.error ?? 'Could not flag client.')),
          ),
        );
        if (ok) _loadData();
      }
    }
    noteCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final svc = context.read<PurohitSevaService>();
    final langSvc = context.watch<PurohitLangService>();
    final lang = langSvc.lang;
    final job = widget.job;
    final totalFlags = _flagSummary.values.fold<int>(0, (a, b) => a + b);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        18,
        18,
        18,
        18 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    PoojaMasterData.labelFor(
                      job.poojaCode,
                      lang,
                      otherText: job.otherText,
                    ),
                    style: const TextStyle(
                        fontSize: 19, fontWeight: FontWeight.bold),
                  ),
                ),
                if (job.urgent) UrgentBadge(label: langSvc.t('urgent')),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${ContactLauncher.formatDate(job.poojaDate)} ${job.timeLabel} · '
              '${job.isOnline ? langSvc.t('online') : '${KarnatakaDistricts.labelFor(job.district, lang)} (${job.town})'}',
            ),
            Text(
              '${langSvc.t('purohits_needed')}: ${job.purohitsNeeded} · '
              '${langSvc.t('language')}: ${PurohitL10n.spokenLangLabel(job.preferredLang, lang)}',
              style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
            ),
            if (job.notes.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(job.notes, style: const TextStyle(fontSize: 14)),
            ],

            // Hidden client flag warning (ONLY visible to approved purohits!)
            if (totalFlags > 0) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red.shade400),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '⚠ ${langSvc.t('flagged_warning')} ($totalFlags)',
                      style: TextStyle(
                        color: Colors.red.shade800,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _flagSummary.entries
                          .map((e) =>
                              '${PurohitL10n.flagReasonLabel(e.key, lang)} (${e.value})')
                          .join(' · '),
                      style: const TextStyle(fontSize: 12.5),
                    ),
                  ],
                ),
              ),
            ],

            const Divider(height: 22),

            if (_loading)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (!widget.inWorkArea)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(langSvc.t('outside_work_area')),
              )
            else if (_privateDetails == null)
              const Text(
                'Client contact details are currently unavailable or expired.',
                style: TextStyle(color: Colors.grey),
              )
            else ...[
              Text(
                'Client: ${_privateDetails!.clientName}',
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 15),
              ),
              if (_privateDetails!.address.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text('Address: ${_privateDetails!.address}'),
              ],
              const SizedBox(height: 4),
              Text('Phone: ${_privateDetails!.phone}',
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => svc.logJobContactAndLaunch(
                        job: job,
                        phone: _privateDetails!.phone,
                        type: 'call',
                        lang: lang,
                      ),
                      icon: const Icon(Icons.call_rounded),
                      label: Text(langSvc.t('call')),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green.shade700,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => svc.logJobContactAndLaunch(
                        job: job,
                        phone: _privateDetails!.phone,
                        type: 'whatsapp',
                        lang: lang,
                      ),
                      icon: const Icon(Icons.chat_rounded),
                      label: Text(langSvc.t('whatsapp')),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  style: TextButton.styleFrom(foregroundColor: Colors.red),
                  onPressed: _showFlagDialog,
                  icon: const Icon(Icons.flag_outlined, size: 18),
                  label: Text(langSvc.t('flag_client')),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
