import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../services/auth_service.dart';
import '../data/karnataka_districts.dart';
import '../data/pooja_master_data.dart';
import '../l10n/purohit_l10n.dart';
import '../models/purohit_models.dart';
import '../services/purohit_seva_service.dart';
import '../utils/contact_launcher.dart';
import '../widgets/purohit_common_widgets.dart';

class ClientJobsScreen extends StatelessWidget {
  const ClientJobsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final svc = context.watch<PurohitSevaService>();
    final langSvc = context.watch<PurohitLangService>();
    final uid = svc.uid;

    if (uid == null) {
      return const Center(child: Text('Please sign in first.'));
    }

    return Scaffold(
      body: StreamBuilder<List<ClientJob>>(
        stream: svc.streamMyClientJobs(uid),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final jobs = snap.data ?? const [];
          final openJobs = jobs.where((j) => j.isOpen).toList();
          final pastJobs = jobs.where((j) => !j.isOpen).toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 90),
            children: [
              if (openJobs.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.amber.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.amber.shade700),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline_rounded,
                          color: Colors.amber.shade900),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          langSvc.t('one_job_limit_note'),
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ),
                    ],
                  ),
                ),
                for (final job in openJobs) _ActiveClientJobCard(job: job),
              ] else ...[
                Card(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        const Text('🪔', style: TextStyle(fontSize: 42)),
                        const SizedBox(height: 10),
                        Text(
                          langSvc.t('post_job'),
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          langSvc.t('role_client_desc'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 13, color: Colors.grey.shade600),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const PostJobScreen(),
                            ),
                          ),
                          icon: const Icon(Icons.add_circle_outline_rounded),
                          label: Text(langSvc.t('post_job')),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              if (pastJobs.isNotEmpty) ...[
                const SizedBox(height: 18),
                const Text(
                  'Past Jobs',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                for (final job in pastJobs) _PastClientJobCard(job: job),
              ],
            ],
          );
        },
      ),
      floatingActionButton: svc.hasOpenJob
          ? null
          : FloatingActionButton.extended(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PostJobScreen()),
              ),
              icon: const Icon(Icons.add_rounded),
              label: Text(langSvc.t('post_job')),
            ),
    );
  }
}

class _ActiveClientJobCard extends StatelessWidget {
  final ClientJob job;
  const _ActiveClientJobCard({required this.job});

  Future<void> _handlePurohitFound(
    BuildContext context,
    List<JobContactRecord> contacts,
  ) async {
    final svc = context.read<PurohitSevaService>();
    final langSvc = context.read<PurohitLangService>();
    final lang = langSvc.lang;

    final chosen = await showModalBottomSheet<Map<String, String>?>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              langSvc.t('select_who_you_chose'),
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            if (contacts.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'No purohits have tapped Call/WhatsApp on this post yet.',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            for (final c in contacts)
              ListTile(
                leading: const CircleAvatar(child: Icon(Icons.person_rounded)),
                title: Text(c.purohitName),
                subtitle: Text(
                  '${c.type.toUpperCase()}${c.at != null ? ' · ${ContactLauncher.formatDateTime(c.at!)}' : ''}',
                ),
                trailing: const Icon(Icons.check_circle_outline_rounded),
                onTap: () => Navigator.pop(ctx, {
                  'uid': c.purohitUid,
                  'name': c.purohitName,
                }),
              ),
            const Divider(),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Colors.grey,
                child: Icon(Icons.public_rounded, color: Colors.white),
              ),
              title: Text(langSvc.t('someone_outside_app')),
              onTap: () => Navigator.pop(ctx, {
                'uid': 'OUTSIDE_APP',
                'name': langSvc.t('someone_outside_app'),
              }),
            ),
          ],
        ),
      ),
    );

    if (chosen == null || !context.mounted) return;
    final ok = await svc.closeJobPurohitFound(
      job: job,
      chosenPurohitUid: chosen['uid'],
      chosenPurohitName: chosen['name'],
    );
    if (!context.mounted) return;
    if (ok && chosen['uid'] != 'OUTSIDE_APP') {
      final rating = await showRatingDialog(
        context,
        title: '${langSvc.t('rate_purohit')} — ${chosen['name']}',
        lang: lang,
      );
      if (rating != null) {
        await svc.submitReview(
          jobId: job.id,
          toPurohitUid: chosen['uid']!,
          stars: rating.stars,
          text: rating.text,
          type: 'client',
          markJobRated: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final svc = context.read<PurohitSevaService>();
    final langSvc = context.watch<PurohitLangService>();
    final lang = langSvc.lang;
    final primary = Theme.of(context).colorScheme.primary;

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: primary.withOpacity(0.35)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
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
                        fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                if (job.urgent) UrgentBadge(label: langSvc.t('urgent')),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                StatusPill(
                  label: PurohitL10n.jobStatusLabel(job.status, lang),
                  color: Colors.green.shade700,
                ),
                StatusPill(
                  label: job.isOnline
                      ? langSvc.t('online')
                      : KarnatakaDistricts.labelFor(job.district, lang),
                  color: primary,
                ),
                StatusPill(
                  label: ContactLauncher.formatDate(job.poojaDate),
                  color: Colors.indigo,
                ),
              ],
            ),
            if (job.town.isNotEmpty || job.timeLabel.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                '${job.town}${job.town.isNotEmpty && job.timeLabel.isNotEmpty ? ' · ' : ''}${job.timeLabel}',
                style: const TextStyle(fontSize: 13),
              ),
            ],
            if (job.notes.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(job.notes,
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade700)),
            ],
            const Divider(height: 22),
            StreamBuilder<List<JobContactRecord>>(
              stream: svc.streamJobContacts(job.id),
              builder: (context, snap) {
                final contacts = snap.data ?? const [];
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '${langSvc.t('contacted_by_count')}: ${contacts.length}',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 13.5),
                    ),
                    if (contacts.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: contacts
                            .map((c) => Chip(
                                  avatar: Icon(
                                    c.type == 'whatsapp'
                                        ? Icons.chat_rounded
                                        : Icons.call_rounded,
                                    size: 15,
                                  ),
                                  label: Text(c.purohitName,
                                      style: const TextStyle(fontSize: 12)),
                                  visualDensity: VisualDensity.compact,
                                ))
                            .toList(),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () =>
                                _handlePurohitFound(context, contacts),
                            icon: const Icon(Icons.check_circle_rounded),
                            label: Text(langSvc.t('purohit_found')),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.red),
                          onPressed: () async {
                            final confirm = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: Text(langSvc.t('cancel')),
                                content: const Text(
                                    'Cancel this pooja post and delete your phone from it?'),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx, false),
                                    child: Text(langSvc.t('close')),
                                  ),
                                  ElevatedButton(
                                    onPressed: () => Navigator.pop(ctx, true),
                                    child: Text(langSvc.t('cancel')),
                                  ),
                                ],
                              ),
                            );
                            if (confirm == true) {
                              await svc.cancelClientJob(job);
                            }
                          },
                          child: Text(langSvc.t('cancel')),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _PastClientJobCard extends StatelessWidget {
  final ClientJob job;
  const _PastClientJobCard({required this.job});

  @override
  Widget build(BuildContext context) {
    final svc = context.read<PurohitSevaService>();
    final langSvc = context.watch<PurohitLangService>();
    final lang = langSvc.lang;
    final hasRealPurohit =
        job.filledBy != null && job.filledBy != 'OUTSIDE_APP';

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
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
                        fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                ),
                StatusPill(
                  label: PurohitL10n.jobStatusLabel(job.status, lang),
                  color: job.status == 'filled'
                      ? Colors.green.shade700
                      : Colors.grey.shade700,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${ContactLauncher.formatDate(job.poojaDate)} · '
              '${job.isOnline ? langSvc.t('online') : KarnatakaDistricts.labelFor(job.district, lang)}'
              '${job.filledByName != null ? ' · ${job.filledByName}' : ''}',
              style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
            ),
            if (job.status == 'filled' && hasRealPurohit) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  if (!job.rated)
                    OutlinedButton.icon(
                      onPressed: () async {
                        final res = await showRatingDialog(
                          context,
                          title:
                              '${langSvc.t('rate_purohit')} — ${job.filledByName ?? ''}',
                          lang: lang,
                        );
                        if (res != null) {
                          await svc.submitReview(
                            jobId: job.id,
                            toPurohitUid: job.filledBy!,
                            stars: res.stars,
                            text: res.text,
                            type: 'client',
                            markJobRated: true,
                          );
                        }
                      },
                      icon: const Icon(Icons.star_outline_rounded, size: 17),
                      label: Text(langSvc.t('rate_purohit')),
                    ),
                  if (!job.purohitCancelled)
                    TextButton.icon(
                      style:
                          TextButton.styleFrom(foregroundColor: Colors.red),
                      onPressed: () async {
                        final ok = await svc.reportPurohitCancelled(job);
                        if (ok && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                  'Recorded cancellation. Purohit ranking updated.'),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.report_problem_outlined, size: 17),
                      label: Text(langSvc.t('purohit_cancelled_btn')),
                    )
                  else
                    const StatusPill(
                      label: 'Cancellation reported',
                      color: Colors.red,
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class PostJobScreen extends StatefulWidget {
  const PostJobScreen({super.key});

  @override
  State<PostJobScreen> createState() => _PostJobScreenState();
}

class _PostJobScreenState extends State<PostJobScreen> {
  final _formKey = GlobalKey<FormState>();
  final _otherPoojaCtrl = TextEditingController();
  final _townCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _timeCtrl = TextEditingController(text: '09:00 AM');
  final _notesCtrl = TextEditingController();

  String _poojaCode = 'GANAPATI_HOMA';
  String _mode = 'in_person';
  DateTime _poojaDate = DateTime.now().add(const Duration(days: 3));
  bool _urgent = false;
  String _district = 'BENGALURU_URBAN';
  int _purohitsNeeded = 1;
  String _preferredLang = 'kn';
  bool _phoneConsent = false;

  @override
  void dispose() {
    _otherPoojaCtrl.dispose();
    _townCtrl.dispose();
    _addressCtrl.dispose();
    _phoneCtrl.dispose();
    _timeCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _poojaDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      final hoursAway = picked.difference(DateTime.now()).inHours;
      setState(() {
        _poojaDate = picked;
        if (hoursAway <= 48) _urgent = true;
      });
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!_phoneConsent) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please accept phone sharing consent.')),
      );
      return;
    }
    final svc = context.read<PurohitSevaService>();
    final auth = context.read<AuthService>();

    final id = await svc.postClientJob(
      clientName: auth.fullName.isNotEmpty
          ? auth.fullName
          : (auth.displayName ?? 'Client'),
      poojaCode: _poojaCode,
      otherText: _otherPoojaCtrl.text.trim(),
      mode: _mode,
      poojaDate: _poojaDate,
      timeLabel: _timeCtrl.text.trim(),
      urgent: _urgent,
      district: _district,
      town: _townCtrl.text.trim(),
      exactAddress: _addressCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      purohitsNeeded: _purohitsNeeded,
      preferredLang: _preferredLang,
      notes: _notesCtrl.text.trim(),
    );

    if (!mounted) return;
    if (id != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Pooja requirement posted! Approved area purohits notified.')),
      );
      Navigator.pop(context);
    } else if (svc.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(svc.error!)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final svc = context.watch<PurohitSevaService>();
    final langSvc = context.watch<PurohitLangService>();
    final lang = langSvc.lang;

    return Scaffold(
      appBar: AppBar(
        title: Text(langSvc.t('post_job')),
        actions: const [LanguageSwitcherButton()],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Pooja selector
            Card(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                leading: const Icon(Icons.local_fire_department_rounded),
                title: Text(langSvc.t('pooja_type')),
                subtitle: Text(
                  PoojaMasterData.labelFor(_poojaCode, lang),
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 15),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () async {
                  final code = await showPoojaPickerSheet(
                    context,
                    lang: lang,
                    selectedCode: _poojaCode,
                  );
                  if (code != null) setState(() => _poojaCode = code);
                },
              ),
            ),
            if (_poojaCode == PoojaMasterData.otherCode) ...[
              const SizedBox(height: 10),
              TextFormField(
                controller: _otherPoojaCtrl,
                decoration: InputDecoration(
                  labelText: '${langSvc.t('other_pooja_name')} *',
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                validator: (v) =>
                    (v?.trim().isEmpty ?? true) ? 'Specify pooja name' : null,
              ),
            ],
            const SizedBox(height: 12),

            // In-Person vs Online
            SegmentedButton<String>(
              segments: [
                ButtonSegment(
                  value: 'in_person',
                  icon: const Icon(Icons.home_outlined),
                  label: Text(langSvc.t('in_person')),
                ),
                ButtonSegment(
                  value: 'online',
                  icon: const Icon(Icons.videocam_outlined),
                  label: Text(langSvc.t('online')),
                ),
              ],
              selected: {_mode},
              onSelectionChanged: (s) => setState(() => _mode = s.first),
            ),
            const SizedBox(height: 12),

            // Date & Time
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: _pickDate,
                    icon: const Icon(Icons.calendar_today_rounded, size: 18),
                    label: Text(ContactLauncher.formatDate(_poojaDate)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _timeCtrl,
                    decoration: InputDecoration(
                      labelText: langSvc.t('time'),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                      isDense: true,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Urgent toggle
            SwitchListTile(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              tileColor: _urgent ? Colors.red.withOpacity(0.08) : null,
              title: Text(langSvc.t('urgent'),
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: _urgent ? Colors.red.shade700 : null)),
              subtitle: const Text(
                  'Mark for urgent ceremonies (e.g., Antyeshti, Shraddha, within 48 hrs)'),
              value: _urgent,
              onChanged: (v) => setState(() => _urgent = v),
            ),
            const SizedBox(height: 10),

            // Location
            if (_mode == 'in_person') ...[
              DistrictDropdown(
                value: _district,
                lang: lang,
                label: '${langSvc.t('district')} *',
                onChanged: (v) {
                  if (v != null && v.isNotEmpty) setState(() => _district = v);
                },
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _townCtrl,
                decoration: InputDecoration(
                  labelText: '${langSvc.t('town_locality')} *',
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                validator: (v) =>
                    (v?.trim().isEmpty ?? true) ? 'Enter town/locality' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _addressCtrl,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: langSvc.t('exact_address'),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 10),
            ],

            // Phone number (fresh per job!)
            TextFormField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: '${langSvc.t('phone_number')} *',
                hintText: '+91 98XXXXXXXX',
                prefixIcon: const Icon(Icons.phone_rounded),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              validator: (v) {
                final d = (v ?? '').replaceAll(RegExp(r'[^0-9]'), '');
                return (d.length < 10 || d.length > 15)
                    ? 'Enter a valid 10-digit mobile number'
                    : null;
              },
            ),
            const SizedBox(height: 10),

            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    value: _purohitsNeeded,
                    decoration: InputDecoration(
                      labelText: langSvc.t('purohits_needed'),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    items: List.generate(10, (i) => i + 1)
                        .map((n) => DropdownMenuItem(value: n, child: Text('$n')))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _purohitsNeeded = v);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _preferredLang,
                    decoration: InputDecoration(
                      labelText: langSvc.t('language'),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    items: PurohitL10n.supportedLanguages
                        .map((l) => DropdownMenuItem(
                              value: l.code,
                              child: Text(l.nativeName),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _preferredLang = v);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            TextFormField(
              controller: _notesCtrl,
              maxLines: 3,
              maxLength: 750,
              decoration: InputDecoration(
                labelText: langSvc.t('notes'),
                hintText: 'Samagri needed, budget expectations, timings...',
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),

            CheckboxListTile(
              value: _phoneConsent,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(
                langSvc.t('phone_consent_job'),
                style: const TextStyle(fontSize: 12.5),
              ),
              onChanged: (v) => setState(() => _phoneConsent = v ?? false),
            ),
            const SizedBox(height: 14),

            ElevatedButton.icon(
              onPressed: svc.isLoading ? null : _submit,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              icon: svc.isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.send_rounded),
              label: Text(
                langSvc.t('post_job'),
                style:
                    const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
