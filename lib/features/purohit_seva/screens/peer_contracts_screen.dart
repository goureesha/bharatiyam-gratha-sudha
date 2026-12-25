import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../data/karnataka_districts.dart';
import '../data/pooja_master_data.dart';
import '../l10n/purohit_l10n.dart';
import '../models/purohit_models.dart';
import '../services/purohit_seva_service.dart';
import '../utils/contact_launcher.dart';
import '../widgets/purohit_common_widgets.dart';
import 'purohit_directory_screen.dart';

class PeerContractsScreen extends StatefulWidget {
  const PeerContractsScreen({super.key});

  @override
  State<PeerContractsScreen> createState() => _PeerContractsScreenState();
}

class _PeerContractsScreenState extends State<PeerContractsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
    _tabCtrl.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final langSvc = context.watch<PurohitLangService>();
    final svc = context.watch<PurohitSevaService>();
    final uid = svc.uid;

    if (uid == null) return const SizedBox.shrink();

    return Scaffold(
      body: Column(
        children: [
          TabBar(
            controller: _tabCtrl,
            tabs: [
              const Tab(text: 'Open Requests'),
              const Tab(text: 'My Posted'),
              Tab(text: langSvc.t('fellow_purohits')),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabCtrl,
              children: [
                _OpenPeerRequestsTab(myUid: uid),
                _MyPeerRequestsTab(myUid: uid),
                const PurohitDirectoryScreen(peerReviewMode: true),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: _tabCtrl.index == 2
          ? null
          : FloatingActionButton.extended(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const PostPeerRequestScreen()),
              ),
              icon: const Icon(Icons.add_rounded),
              label: Text(langSvc.t('post_peer_request')),
            ),
    );
  }
}

class _OpenPeerRequestsTab extends StatefulWidget {
  final String myUid;
  const _OpenPeerRequestsTab({required this.myUid});

  @override
  State<_OpenPeerRequestsTab> createState() => _OpenPeerRequestsTabState();
}

class _OpenPeerRequestsTabState extends State<_OpenPeerRequestsTab> {
  bool _myWorkAreaOnly = true;

  @override
  Widget build(BuildContext context) {
    final svc = context.watch<PurohitSevaService>();
    final langSvc = context.watch<PurohitLangService>();
    final lang = langSvc.lang;
    final profile = svc.myProfile;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: Row(
            children: [
              FilterChip(
                label: const Text('My Work Area'),
                selected: _myWorkAreaOnly,
                onSelected: (v) => setState(() => _myWorkAreaOnly = v),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  langSvc.t('phone_after_approval_note'),
                  style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
                  maxLines: 2,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<List<PeerRequest>>(
            stream: svc.streamOpenPeerRequests(),
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              var list = (snap.data ?? const [])
                  .where((r) =>
                      r.isOpen &&
                      r.posterUid != widget.myUid &&
                      r.end.isAfter(DateTime.now()))
                  .toList();

              if (_myWorkAreaOnly && profile != null) {
                list = list
                    .where((r) => profile.coversDistrict(r.district))
                    .toList();
              }

              if (list.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'No open peer requests right now.',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 90),
                itemCount: list.length,
                itemBuilder: (_, idx) => _PeerRequestCard(
                  req: list[idx],
                  isPoster: false,
                  lang: lang,
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _MyPeerRequestsTab extends StatelessWidget {
  final String myUid;
  const _MyPeerRequestsTab({required this.myUid});

  @override
  Widget build(BuildContext context) {
    final svc = context.watch<PurohitSevaService>();
    final lang = context.watch<PurohitLangService>().lang;

    return StreamBuilder<List<PeerRequest>>(
      stream: svc.streamMyPeerRequests(myUid),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final list = snap.data ?? const [];
        if (list.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'You have not posted any peer purohit requirements yet.',
                style: TextStyle(color: Colors.grey.shade600),
              ),
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 90),
          itemCount: list.length,
          itemBuilder: (_, idx) => _PeerRequestCard(
            req: list[idx],
            isPoster: true,
            lang: lang,
          ),
        );
      },
    );
  }
}

class _PeerRequestCard extends StatelessWidget {
  final PeerRequest req;
  final bool isPoster;
  final String lang;

  const _PeerRequestCard({
    required this.req,
    required this.isPoster,
    required this.lang,
  });

  @override
  Widget build(BuildContext context) {
    final langSvc = context.watch<PurohitLangService>();
    final primary = Theme.of(context).colorScheme.primary;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: req.urgent
            ? BorderSide(color: Colors.red.shade400, width: 1.3)
            : BorderSide.none,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PeerRequestDetailScreen(
              req: req,
              isPoster: isPoster,
            ),
          ),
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
                        req.poojaCode,
                        lang,
                        otherText: req.otherText,
                      ),
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                  if (req.urgent) UrgentBadge(label: langSvc.t('urgent')),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  StatusPill(
                    label: '${req.approvedCount}/${req.positions} filled',
                    color: req.isOpen ? Colors.teal : Colors.grey,
                  ),
                  StatusPill(
                    label: KarnatakaDistricts.labelFor(req.district, lang),
                    color: primary,
                  ),
                  if (req.payPerPerson.isNotEmpty)
                    StatusPill(
                      label: '₹${req.payPerPerson}',
                      color: Colors.green.shade800,
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${ContactLauncher.formatDateTime(req.start)} · ${req.town}'
                '${!isPoster ? ' · By ${req.posterName}' : ''}',
                style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700),
              ),
              if (req.skillsNeeded.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  req.skillsNeeded,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class PeerRequestDetailScreen extends StatefulWidget {
  final PeerRequest req;
  final bool isPoster;

  const PeerRequestDetailScreen({
    super.key,
    required this.req,
    required this.isPoster,
  });

  @override
  State<PeerRequestDetailScreen> createState() =>
      _PeerRequestDetailScreenState();
}

class _PeerRequestDetailScreenState extends State<PeerRequestDetailScreen> {
  final _msgCtrl = TextEditingController();
  String? _posterPhone;
  bool _loadingPhone = false;

  @override
  void dispose() {
    _msgCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadPosterPhone() async {
    if (_posterPhone != null || _loadingPhone) return;
    setState(() => _loadingPhone = true);
    final phone =
        await context.read<PurohitSevaService>().readPeerPosterPhone(widget.req.id);
    if (mounted) {
      setState(() {
        _posterPhone = phone;
        _loadingPhone = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final svc = context.watch<PurohitSevaService>();
    final langSvc = context.watch<PurohitLangService>();
    final lang = langSvc.lang;
    final req = widget.req;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          PoojaMasterData.labelFor(req.poojaCode, lang, otherText: req.otherText),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Posted by ${req.posterName}',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      ),
                      StatusPill(
                        label: PurohitL10n.peerStatusLabel(req.status, lang),
                        color: req.isOpen ? Colors.green.shade700 : Colors.grey,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text('Positions: ${req.approvedCount} / ${req.positions} approved'),
                  Text(
                    'Location: ${KarnatakaDistricts.labelFor(req.district, lang)}'
                    '${req.town.isNotEmpty ? ', ${req.town}' : ''}'
                    '${req.venue.isNotEmpty ? ' — ${req.venue}' : ''}',
                  ),
                  Text('Start: ${ContactLauncher.formatDateTime(req.start)}'),
                  Text('End: ${ContactLauncher.formatDateTime(req.end)}'),
                  if (req.payPerPerson.isNotEmpty)
                    Text('Payment per purohit: ₹${req.payPerPerson} (settled directly)',
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                  if (req.travelFood.isNotEmpty)
                    Text('Travel & Food: ${req.travelFood}'),
                  if (req.skillsNeeded.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text('${langSvc.t('skills_needed')}: ${req.skillsNeeded}'),
                  ],
                  if (req.notes.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(req.notes),
                  ],
                  if (!widget.isPoster &&
                      svc.isApprovedPurohit &&
                      req.posterUid != svc.uid) ...[
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final r = await showRatingDialog(
                            context,
                            title:
                                '${langSvc.t('give_peer_review')} — ${req.posterName}',
                            lang: lang,
                          );
                          if (r == null || !context.mounted) return;
                          final ok = await svc.submitDirectPeerReview(
                            toPurohitUid: req.posterUid,
                            stars: r.stars,
                            text: r.text,
                          );
                          if (!context.mounted) return;
                          final msg = ok
                              ? langSvc.t('peer_review_saved')
                              : (svc.error == 'ALREADY_REVIEWED'
                                  ? langSvc.t('already_reviewed_peer')
                                  : (svc.error ?? 'Could not submit review.'));
                          ScaffoldMessenger.of(context)
                              .showSnackBar(SnackBar(content: Text(msg)));
                        },
                        icon: Icon(Icons.star_rate_rounded,
                            size: 17, color: Colors.amber.shade800),
                        label: Text(langSvc.t('give_peer_review')),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          if (widget.isPoster)
            _buildPosterResponsesSection(context, svc, langSvc, req)
          else
            _buildResponderSection(context, svc, langSvc, req),
        ],
      ),
    );
  }

  Widget _buildPosterResponsesSection(
    BuildContext context,
    PurohitSevaService svc,
    PurohitLangService langSvc,
    PeerRequest req,
  ) {
    final lang = langSvc.lang;
    return StreamBuilder<List<PeerResponse>>(
      stream: svc.streamPeerResponses(req.id),
      builder: (context, snap) {
        final responses = snap.data ?? const [];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Interested Purohits (${responses.length})',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
                if (req.isOpen)
                  TextButton(
                    onPressed: () async {
                      await svc.closePeerRequest(req.id);
                      if (context.mounted) Navigator.pop(context);
                    },
                    child: const Text('Close Post'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (responses.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                      'No purohits have tapped "I\'m Interested" yet.'),
                ),
              ),
            for (final resp in responses)
              _ResponderTileForPoster(
                req: req,
                resp: resp,
                lang: lang,
              ),
          ],
        );
      },
    );
  }

  Widget _buildResponderSection(
    BuildContext context,
    PurohitSevaService svc,
    PurohitLangService langSvc,
    PeerRequest req,
  ) {
    final uid = svc.uid!;
    final lang = langSvc.lang;

    return StreamBuilder<PeerResponse?>(
      stream: svc.streamMyPeerResponse(req.id, uid),
      builder: (context, snap) {
        final myResp = snap.data;
        if (myResp == null) {
          return Card(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    langSvc.t('phone_after_approval_note'),
                    style: const TextStyle(fontSize: 13),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _msgCtrl,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: 'Short note (experience / availability)',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: () async {
                      final ok = await svc.expressPeerInterest(
                        req: req,
                        message: _msgCtrl.text,
                      );
                      if (ok && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                                'Interest sent! Waiting for poster approval.'),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.thumb_up_alt_outlined),
                    label: Text(langSvc.t('im_interested')),
                  ),
                ],
              ),
            ),
          );
        }

        if (myResp.isApproved) {
          if (_posterPhone == null && !_loadingPhone) {
            WidgetsBinding.instance
                .addPostFrameCallback((_) => _loadPosterPhone());
          }
          return Card(
            color: Colors.green.withOpacity(0.08),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: Colors.green.shade600),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '✓ ${PurohitL10n.peerStatusLabel('approved', lang)}',
                    style: TextStyle(
                      color: Colors.green.shade800,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (_loadingPhone)
                    const LinearProgressIndicator()
                  else if (_posterPhone != null) ...[
                    Text(
                      '${req.posterName} Phone: $_posterPhone',
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () =>
                                ContactLauncher.callPhone(_posterPhone!),
                            icon: const Icon(Icons.call_rounded),
                            label: Text(langSvc.t('call')),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green.shade700,
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () => ContactLauncher.openWhatsApp(
                              _posterPhone!,
                              message:
                                  'Namaskara ${req.posterName}, thank you for approving me for the peer pooja contract!',
                            ),
                            icon: const Icon(Icons.chat_rounded),
                            label: Text(langSvc.t('whatsapp')),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () async {
                        final r = await showRatingDialog(
                          context,
                          title: 'Peer Rating — ${req.posterName}',
                          lang: lang,
                        );
                        if (r != null) {
                          await svc.submitReview(
                            jobId: req.id,
                            toPurohitUid: req.posterUid,
                            stars: r.stars,
                            text: r.text,
                            type: 'peer',
                          );
                        }
                      },
                      icon: const Icon(Icons.star_outline_rounded),
                      label: const Text('Give Peer Rating'),
                    ),
                  ],
                ],
              ),
            ),
          );
        }

        return Card(
          child: ListTile(
            leading: const Icon(Icons.hourglass_top_rounded),
            title: Text(PurohitL10n.peerStatusLabel(myResp.status, lang)),
            subtitle: Text(langSvc.t('phone_after_approval_note')),
          ),
        );
      },
    );
  }
}

class _ResponderTileForPoster extends StatefulWidget {
  final PeerRequest req;
  final PeerResponse resp;
  final String lang;

  const _ResponderTileForPoster({
    required this.req,
    required this.resp,
    required this.lang,
  });

  @override
  State<_ResponderTileForPoster> createState() =>
      _ResponderTileForPosterState();
}

class _ResponderTileForPosterState extends State<_ResponderTileForPoster> {
  String? _phone;

  @override
  void initState() {
    super.initState();
    if (widget.resp.isApproved) _fetchPhone();
  }

  @override
  void didUpdateWidget(covariant _ResponderTileForPoster oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.resp.isApproved && _phone == null) _fetchPhone();
  }

  Future<void> _fetchPhone() async {
    final p = await context
        .read<PurohitSevaService>()
        .readPeerResponderPhone(widget.req.id, widget.resp.purohitUid);
    if (mounted) setState(() => _phone = p);
  }

  @override
  Widget build(BuildContext context) {
    final svc = context.read<PurohitSevaService>();
    final langSvc = context.watch<PurohitLangService>();
    final r = widget.resp;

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
                    r.purohitName,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                ),
                StatusPill(
                  label: PurohitL10n.peerStatusLabel(r.status, widget.lang),
                  color: r.isApproved ? Colors.green.shade700 : Colors.amber.shade800,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${PurohitL10n.shakhaLabel(r.shakha, widget.lang)} · '
              '${KarnatakaDistricts.labelFor(r.district, widget.lang)} · '
              '${r.jobsDone} jobs'
              '${r.peerRatingAvg > 0 ? ' · Peer ★ ${r.peerRatingAvg.toStringAsFixed(1)}' : ''}',
              style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
            ),
            if (r.message.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(r.message, style: const TextStyle(fontSize: 13)),
            ],
            const SizedBox(height: 10),
            if (r.status == 'interested' && widget.req.isOpen)
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  ElevatedButton.icon(
                    onPressed: () async {
                      final ok = await svc.approvePeerResponder(
                        req: widget.req,
                        responder: r,
                      );
                      if (ok) {
                        _fetchPhone();
                      } else if (context.mounted && svc.error != null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(svc.error!)),
                        );
                      }
                    },
                    icon: const Icon(Icons.verified_user_outlined, size: 18),
                    label: Text(langSvc.t('approve_purohit')),
                  ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final res = await showRatingDialog(
                        context,
                        title:
                            '${langSvc.t('give_peer_review')} — ${r.purohitName}',
                        lang: widget.lang,
                      );
                      if (res == null || !context.mounted) return;
                      final ok = await svc.submitDirectPeerReview(
                        toPurohitUid: r.purohitUid,
                        stars: res.stars,
                        text: res.text,
                      );
                      if (!context.mounted) return;
                      final msg = ok
                          ? langSvc.t('peer_review_saved')
                          : (svc.error == 'ALREADY_REVIEWED'
                              ? langSvc.t('already_reviewed_peer')
                              : (svc.error ?? 'Could not submit review.'));
                      ScaffoldMessenger.of(context)
                          .showSnackBar(SnackBar(content: Text(msg)));
                    },
                    icon: Icon(Icons.star_rate_rounded,
                        size: 17, color: Colors.amber.shade800),
                    label: Text(langSvc.t('give_peer_review')),
                  ),
                ],
              )
            else if (r.isApproved && _phone != null) ...[
              Text('Phone: $_phone',
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: () => ContactLauncher.callPhone(_phone!),
                    icon: const Icon(Icons.call_rounded, size: 17),
                    label: Text(langSvc.t('call')),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green.shade700,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => ContactLauncher.openWhatsApp(_phone!),
                    icon: const Icon(Icons.chat_rounded, size: 17),
                    label: Text(langSvc.t('whatsapp')),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Give Peer Rating',
                    icon: const Icon(Icons.star_outline_rounded),
                    onPressed: () async {
                      final res = await showRatingDialog(
                        context,
                        title: 'Peer Rating — ${r.purohitName}',
                        lang: widget.lang,
                      );
                      if (res != null) {
                        await svc.submitReview(
                          jobId: widget.req.id,
                          toPurohitUid: r.purohitUid,
                          stars: res.stars,
                          text: res.text,
                          type: 'peer',
                        );
                      }
                    },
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

class PostPeerRequestScreen extends StatefulWidget {
  const PostPeerRequestScreen({super.key});

  @override
  State<PostPeerRequestScreen> createState() => _PostPeerRequestScreenState();
}

class _PostPeerRequestScreenState extends State<PostPeerRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _otherCtrl = TextEditingController();
  final _skillsCtrl = TextEditingController();
  final _townCtrl = TextEditingController();
  final _venueCtrl = TextEditingController();
  final _payCtrl = TextEditingController();
  final _travelFoodCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  String _poojaCode = 'VIVAHA';
  String _district = 'BENGALURU_URBAN';
  int _positions = 2;
  DateTime _date = DateTime.now().add(const Duration(days: 3));
  TimeOfDay _startTime = const TimeOfDay(hour: 7, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 13, minute: 0);
  bool _urgent = false;
  bool _seeded = false;

  @override
  void dispose() {
    _otherCtrl.dispose();
    _skillsCtrl.dispose();
    _townCtrl.dispose();
    _venueCtrl.dispose();
    _payCtrl.dispose();
    _travelFoodCtrl.dispose();
    _notesCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final start = DateTime(
      _date.year,
      _date.month,
      _date.day,
      _startTime.hour,
      _startTime.minute,
    );
    var end = DateTime(
      _date.year,
      _date.month,
      _date.day,
      _endTime.hour,
      _endTime.minute,
    );
    if (!end.isAfter(start)) {
      end = start.add(const Duration(hours: 3));
    }

    final svc = context.read<PurohitSevaService>();
    final id = await svc.postPeerRequest(
      poojaCode: _poojaCode,
      otherText: _otherCtrl.text,
      skillsNeeded: _skillsCtrl.text,
      positions: _positions,
      district: _district,
      town: _townCtrl.text,
      venue: _venueCtrl.text,
      start: start,
      end: end,
      payPerPerson: _payCtrl.text,
      travelFood: _travelFoodCtrl.text,
      notes: _notesCtrl.text,
      urgent: _urgent,
      posterPhone: _phoneCtrl.text,
    );
    if (!mounted) return;
    if (id != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Peer requirement posted! Phone stays hidden until you approve a purohit.'),
        ),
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

    if (!_seeded && svc.myProfile != null) {
      _seeded = true;
      _district = svc.myProfile!.homeDistrict;
      _phoneCtrl.text = svc.myProfile!.phone;
    }

    return Scaffold(
      appBar: AppBar(title: Text(langSvc.t('post_peer_request'))),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                leading: const Icon(Icons.local_fire_department_rounded),
                title: Text(langSvc.t('pooja_type')),
                subtitle: Text(
                  PoojaMasterData.labelFor(_poojaCode, lang),
                  style: const TextStyle(fontWeight: FontWeight.bold),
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
                controller: _otherCtrl,
                decoration: InputDecoration(
                  labelText: '${langSvc.t('other_pooja_name')} *',
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                validator: (v) => (v?.trim().isEmpty ?? true) ? 'Required' : null,
              ),
            ],
            const SizedBox(height: 10),
            TextFormField(
              controller: _skillsCtrl,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: '${langSvc.t('skills_needed')} *',
                hintText: 'e.g., Rigveda Ghanapathi, Rudra Parayana, Homa assistants',
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              validator: (v) =>
                  (v?.trim().isEmpty ?? true) ? 'Specify required knowledge' : null,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    value: _positions,
                    decoration: InputDecoration(
                      labelText: langSvc.t('purohits_needed'),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    items: List.generate(20, (i) => i + 1)
                        .map((n) => DropdownMenuItem(value: n, child: Text('$n')))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _positions = v);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _payCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: langSvc.t('pay_per_person'),
                      hintText: '2500',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            DistrictDropdown(
              value: _district,
              lang: lang,
              label: langSvc.t('district'),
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
              validator: (v) => (v?.trim().isEmpty ?? true) ? 'Required' : null,
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _venueCtrl,
              decoration: InputDecoration(
                labelText: 'Venue / Choultry / Temple Name',
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final d = await showDatePicker(
                        context: context,
                        initialDate: _date,
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (d != null) setState(() => _date = d);
                    },
                    icon: const Icon(Icons.calendar_today_rounded, size: 16),
                    label: Text(ContactLauncher.formatDate(_date)),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: () async {
                    final t = await showTimePicker(
                        context: context, initialTime: _startTime);
                    if (t != null) setState(() => _startTime = t);
                  },
                  child: Text(ContactLauncher.formatTimeOfDay(_startTime)),
                ),
                const SizedBox(width: 6),
                OutlinedButton(
                  onPressed: () async {
                    final t = await showTimePicker(
                        context: context, initialTime: _endTime);
                    if (t != null) setState(() => _endTime = t);
                  },
                  child: Text(ContactLauncher.formatTimeOfDay(_endTime)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _travelFoodCtrl,
              decoration: InputDecoration(
                labelText: langSvc.t('travel_food'),
                hintText: 'e.g., Travel reimbursed + breakfast & lunch provided',
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: '${langSvc.t('phone_number')} (shared only after approval) *',
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              validator: (v) {
                final d = (v ?? '').replaceAll(RegExp(r'[^0-9]'), '');
                return d.length < 10 ? 'Valid phone required' : null;
              },
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _notesCtrl,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: langSvc.t('notes'),
                hintText: 'Dress code, items to bring, reporting time...',
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
            SwitchListTile(
              title: Text(langSvc.t('urgent')),
              value: _urgent,
              onChanged: (v) => setState(() => _urgent = v),
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: svc.isLoading ? null : _submit,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.publish_rounded),
              label: Text(langSvc.t('post_peer_request')),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
