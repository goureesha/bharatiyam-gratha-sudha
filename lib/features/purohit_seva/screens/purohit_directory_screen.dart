import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../data/karnataka_districts.dart';
import '../data/pooja_master_data.dart';
import '../l10n/purohit_l10n.dart';
import '../models/purohit_models.dart';
import '../services/purohit_seva_service.dart';
import '../utils/contact_launcher.dart';
import '../widgets/purohit_common_widgets.dart';

class PurohitDirectoryScreen extends StatefulWidget {
  final bool peerReviewMode;
  const PurohitDirectoryScreen({super.key, this.peerReviewMode = false});

  @override
  State<PurohitDirectoryScreen> createState() => _PurohitDirectoryScreenState();
}

class _PurohitDirectoryScreenState extends State<PurohitDirectoryScreen> {
  String _search = '';
  String _selectedDistrict = '';
  String? _selectedPooja;
  bool _onlineOnly = false;

  @override
  Widget build(BuildContext context) {
    final svc = context.watch<PurohitSevaService>();
    final langSvc = context.watch<PurohitLangService>();
    final lang = langSvc.lang;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
          child: Column(
            children: [
              TextField(
                decoration: InputDecoration(
                  hintText: '${langSvc.t('search')} (name, town, shakha...)',
                  prefixIcon: const Icon(Icons.search_rounded),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  isDense: true,
                ),
                onChanged: (v) => setState(() => _search = v.trim().toLowerCase()),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: DistrictDropdown(
                      value: _selectedDistrict,
                      lang: lang,
                      label: langSvc.t('district'),
                      includeAllOption: true,
                      onChanged: (v) =>
                          setState(() => _selectedDistrict = v ?? ''),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: Text(langSvc.t('online')),
                    selected: _onlineOnly,
                    onSelected: (v) => setState(() => _onlineOnly = v),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.local_fire_department_rounded,
                        size: 16),
                    label: Text(
                      _selectedPooja == null
                          ? '${langSvc.t('pooja_type')}: ${langSvc.t('all')}'
                          : PoojaMasterData.labelFor(_selectedPooja!, lang),
                    ),
                    onPressed: () async {
                      final picked = await showPoojaPickerSheet(
                        context,
                        lang: lang,
                        selectedCode: _selectedPooja,
                      );
                      if (picked != null) {
                        setState(() => _selectedPooja = picked);
                      }
                    },
                  ),
                  if (_selectedPooja != null) ...[
                    const SizedBox(width: 6),
                    IconButton(
                      icon: const Icon(Icons.clear_rounded, size: 18),
                      onPressed: () => setState(() => _selectedPooja = null),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<List<PurohitProfile>>(
            stream: svc.streamApprovedPurohits(),
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final all = snap.data ?? const [];
              final filtered = all.where((p) {
                if (_selectedDistrict.isNotEmpty &&
                    !p.workDistricts.contains(_selectedDistrict)) {
                  return false;
                }
                if (_onlineOnly && !p.online) return false;
                if (_selectedPooja != null && !p.poojas.contains(_selectedPooja)) {
                  return false;
                }
                if (_search.isNotEmpty) {
                  final hay =
                      '${p.name} ${p.town} ${p.shakha} ${p.bio}'.toLowerCase();
                  if (!hay.contains(_search)) return false;
                }
                return true;
              }).toList();

              if (filtered.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'No verified purohits match your filters yet.',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
                itemCount: filtered.length,
                itemBuilder: (_, idx) => _PurohitDirectoryCard(
                  purohit: filtered[idx],
                  peerReviewMode: widget.peerReviewMode,
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _PurohitDirectoryCard extends StatelessWidget {
  final PurohitProfile purohit;
  final bool peerReviewMode;
  const _PurohitDirectoryCard({
    required this.purohit,
    this.peerReviewMode = false,
  });

  Future<void> _promptDirectPeerReview(
    BuildContext context,
    PurohitProfile target,
  ) async {
    final langSvc = context.read<PurohitLangService>();
    final svc = context.read<PurohitSevaService>();
    final res = await showRatingDialog(
      context,
      title: '${langSvc.t('give_peer_review')} — ${target.name}',
      lang: langSvc.lang,
    );
    if (res == null || !context.mounted) return;
    final ok = await svc.submitDirectPeerReview(
      toPurohitUid: target.uid,
      stars: res.stars,
      text: res.text,
    );
    if (!context.mounted) return;
    final msg = ok
        ? langSvc.t('peer_review_saved')
        : (svc.error == 'ALREADY_REVIEWED'
            ? langSvc.t('already_reviewed_peer')
            : (svc.error ?? 'Could not submit review.'));
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final langSvc = context.watch<PurohitLangService>();
    final lang = langSvc.lang;
    final svc = context.read<PurohitSevaService>();
    final primary = Theme.of(context).colorScheme.primary;

    final districtsText = purohit.workDistricts
        .map((c) => KarnatakaDistricts.labelFor(c, lang))
        .join(', ');

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _openDetails(context, purohit),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: primary.withOpacity(0.14),
                    backgroundImage: purohit.photoUrl != null
                        ? NetworkImage(purohit.photoUrl!)
                        : null,
                    child: purohit.photoUrl == null
                        ? Text(
                            purohit.name.isNotEmpty
                                ? purohit.name[0].toUpperCase()
                                : 'P',
                            style: TextStyle(
                                color: primary, fontWeight: FontWeight.bold),
                          )
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                purohit.name,
                                style: const TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.bold),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const Icon(Icons.verified_rounded,
                                size: 18, color: Colors.green),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${PurohitL10n.shakhaLabel(purohit.shakha, lang)}'
                          '${purohit.experienceYears > 0 ? ' · ${purohit.experienceYears} yrs' : ''}',
                          style: TextStyle(
                              fontSize: 12.5, color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  StatusPill(
                    label: purohit.ratingCount > 0
                        ? '★ ${purohit.avgRating.toStringAsFixed(1)} (${purohit.ratingCount})'
                        : '★ New',
                    color: Colors.amber.shade800,
                  ),
                  if (purohit.peerRatingCount > 0)
                    StatusPill(
                      label:
                          '${langSvc.t('peer_rating_label')} ★ ${purohit.peerAvgRating.toStringAsFixed(1)} (${purohit.peerRatingCount})',
                      color: Colors.deepPurple,
                    ),
                  StatusPill(
                    label: '${purohit.jobsDone} jobs',
                    color: primary,
                  ),
                  if (purohit.online)
                    StatusPill(
                      label: langSvc.t('online'),
                      color: Colors.teal,
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.location_on_outlined,
                      size: 16, color: Colors.grey),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      districtsText,
                      style: const TextStyle(fontSize: 12.5),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              if (peerReviewMode &&
                  svc.isApprovedPurohit &&
                  purohit.uid != svc.uid) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _promptDirectPeerReview(context, purohit),
                    icon: Icon(Icons.star_rate_rounded,
                        size: 18, color: Colors.amber.shade800),
                    label: Text(langSvc.t('give_peer_review')),
                  ),
                ),
              ] else if (purohit.phone.isNotEmpty) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final ok = await svc.contactDirectoryPurohit(
                            purohit: purohit,
                            type: 'call',
                          );
                          if (!ok && context.mounted && svc.error != null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(svc.error!)),
                            );
                          }
                        },
                        icon: const Icon(Icons.call_rounded, size: 17),
                        label: Text(
                          '${langSvc.t('call')} (${purohit.phone})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green.shade700,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () async {
                        final ok = await svc.contactDirectoryPurohit(
                          purohit: purohit,
                          type: 'whatsapp',
                        );
                        if (!ok && context.mounted && svc.error != null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(svc.error!)),
                          );
                        }
                      },
                      icon: const Icon(Icons.chat_rounded, size: 17),
                      label: Text(langSvc.t('whatsapp')),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _openDetails(BuildContext context, PurohitProfile p) {
    final langSvc = context.read<PurohitLangService>();
    final lang = langSvc.lang;
    final svc = context.read<PurohitSevaService>();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.78,
        maxChildSize: 0.94,
        builder: (_, ctrl) => ListView(
          controller: ctrl,
          padding: const EdgeInsets.all(18),
          children: [
            Text(p.name,
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(
              '${PurohitL10n.shakhaLabel(p.shakha, lang)} · '
              '${KarnatakaDistricts.labelFor(p.homeDistrict, lang)}'
              '${p.town.isNotEmpty ? ' (${p.town})' : ''}',
            ),
            if (p.bio.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(p.bio, style: const TextStyle(fontSize: 14, height: 1.4)),
            ],
            const SizedBox(height: 12),
            Text('Languages: ${p.languages.map((c) => PurohitL10n.spokenLangLabel(c, lang)).join(', ')}'),
            const SizedBox(height: 10),
            Text('${langSvc.t('pooja_type')} (${p.poojas.length})',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: p.poojas
                  .map((c) => Chip(
                        label: Text(PoojaMasterData.labelFor(c, lang),
                            style: const TextStyle(fontSize: 12)),
                        visualDensity: VisualDensity.compact,
                      ))
                  .toList(),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Expanded(
                  child: Text('Reviews',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                ),
                if (svc.isApprovedPurohit && p.uid != svc.uid)
                  ElevatedButton.icon(
                    onPressed: () => _promptDirectPeerReview(context, p),
                    icon: const Icon(Icons.star_rate_rounded, size: 17),
                    label: Text(langSvc.t('give_peer_review')),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            StreamBuilder<List<PurohitReview>>(
              stream: svc.streamReviewsForPurohit(p.uid),
              builder: (_, snap) {
                final reviews = snap.data ?? const [];
                if (reviews.isEmpty) {
                  return const Text('No reviews yet.',
                      style: TextStyle(color: Colors.grey));
                }
                return Column(
                  children: reviews.map((r) {
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: Colors.amber.shade100,
                        child: Text('${r.stars}★',
                            style: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                      title: Text(
                        '${r.fromName} ${r.type == 'peer' ? '(Peer)' : ''}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '${r.text.isNotEmpty ? '${r.text}\n' : ''}'
                        '${r.createdAt != null ? ContactLauncher.formatDate(r.createdAt!) : ''}',
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
