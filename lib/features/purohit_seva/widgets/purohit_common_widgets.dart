import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../data/karnataka_districts.dart';
import '../data/pooja_master_data.dart';
import '../l10n/purohit_l10n.dart';
import '../../../services/auth_service.dart';

class LanguageSwitcherButton extends StatelessWidget {
  const LanguageSwitcherButton({super.key});

  @override
  Widget build(BuildContext context) {
    final langSvc = context.watch<PurohitLangService>();
    final auth = context.read<AuthService>();

    return PopupMenuButton<String>(
      tooltip: langSvc.t('language'),
      icon: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.translate_rounded, size: 20),
          const SizedBox(width: 2),
          Text(
            langSvc.lang.toUpperCase(),
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
          ),
        ],
      ),
      onSelected: (code) => langSvc.setLang(code, uid: auth.uid),
      itemBuilder: (_) => PurohitL10n.supportedLanguages
          .map(
            (l) => PopupMenuItem<String>(
              value: l.code,
              child: Row(
                children: [
                  if (langSvc.lang == l.code)
                    Icon(Icons.check_rounded,
                        size: 18, color: Theme.of(context).colorScheme.primary)
                  else
                    const SizedBox(width: 18),
                  const SizedBox(width: 8),
                  Text(l.nativeName,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(width: 6),
                  Text('(${l.englishName})',
                      style: const TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
          )
          .toList(),
    );
  }
}

class UrgentBadge extends StatelessWidget {
  final String label;
  const UrgentBadge({super.key, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.red.shade700,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.bolt_rounded, size: 13, color: Colors.white),
          const SizedBox(width: 3),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class StatusPill extends StatelessWidget {
  final String label;
  final Color color;
  const StatusPill({super.key, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

Future<String?> showPoojaPickerSheet(
  BuildContext context, {
  required String lang,
  String? selectedCode,
}) async {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => _PoojaPickerSheet(
      lang: lang,
      selectedCode: selectedCode,
    ),
  );
}

class _PoojaPickerSheet extends StatefulWidget {
  final String lang;
  final String? selectedCode;

  const _PoojaPickerSheet({required this.lang, this.selectedCode});

  @override
  State<_PoojaPickerSheet> createState() => _PoojaPickerSheetState();
}

class _PoojaPickerSheetState extends State<_PoojaPickerSheet> {
  String _query = '';
  PoojaCategory? _selectedCategory;

  @override
  Widget build(BuildContext context) {
    final filtered = PoojaMasterData.all.where((p) {
      if (_selectedCategory != null && p.category != _selectedCategory) {
        return false;
      }
      return p.matchesQuery(_query);
    }).toList();

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.82,
      maxChildSize: 0.94,
      minChildSize: 0.5,
      builder: (_, scrollCtrl) => Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade400,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              autofocus: false,
              decoration: InputDecoration(
                hintText: PurohitL10n.t('search', widget.lang),
                prefixIcon: const Icon(Icons.search_rounded),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                isDense: true,
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    label: Text(PurohitL10n.t('all', widget.lang)),
                    selected: _selectedCategory == null,
                    onSelected: (_) => setState(() => _selectedCategory = null),
                  ),
                ),
                for (final cat in PoojaCategory.values)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: Text(PoojaMasterData.categoryLabel(cat, widget.lang)),
                      selected: _selectedCategory == cat,
                      onSelected: (_) => setState(() => _selectedCategory = cat),
                    ),
                  ),
              ],
            ),
          ),
          const Divider(height: 12),
          Expanded(
            child: ListView.builder(
              controller: scrollCtrl,
              itemCount: filtered.length,
              itemBuilder: (_, idx) {
                final item = filtered[idx];
                final isSel = item.code == widget.selectedCode;
                return ListTile(
                  selected: isSel,
                  title: Text(item.label(widget.lang)),
                  subtitle: Text(
                    '${PoojaMasterData.categoryLabel(item.category, widget.lang)}'
                    '${item.supportsOnline ? ' · Online OK' : ''}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: isSel
                      ? Icon(Icons.check_circle_rounded,
                          color: Theme.of(context).colorScheme.primary)
                      : null,
                  onTap: () => Navigator.pop(context, item.code),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class DistrictDropdown extends StatelessWidget {
  final String? value;
  final String lang;
  final String label;
  final bool includeAllOption;
  final ValueChanged<String?> onChanged;

  const DistrictDropdown({
    super.key,
    required this.value,
    required this.lang,
    required this.label,
    this.includeAllOption = false,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      value: value,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ),
      items: [
        if (includeAllOption)
          DropdownMenuItem<String>(
            value: '',
            child: Text(PurohitL10n.t('all', lang)),
          ),
        for (final d in KarnatakaDistricts.all)
          DropdownMenuItem<String>(
            value: d.code,
            child: Text(d.label(lang), overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: onChanged,
    );
  }
}

class RatingDialogResult {
  final int stars;
  final String text;
  const RatingDialogResult(this.stars, this.text);
}

Future<RatingDialogResult?> showRatingDialog(
  BuildContext context, {
  required String title,
  required String lang,
}) async {
  int stars = 5;
  final textCtrl = TextEditingController();

  final res = await showDialog<RatingDialogResult>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (i) {
                final val = i + 1;
                return IconButton(
                  icon: Icon(
                    val <= stars
                        ? Icons.star_rounded
                        : Icons.star_border_rounded,
                    color: Colors.amber.shade700,
                    size: 34,
                  ),
                  onPressed: () => setState(() => stars = val),
                );
              }),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: textCtrl,
              maxLines: 3,
              maxLength: 500,
              decoration: InputDecoration(
                labelText: PurohitL10n.t('notes', lang),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(PurohitL10n.t('cancel', lang)),
          ),
          ElevatedButton(
            onPressed: () =>
                Navigator.pop(ctx, RatingDialogResult(stars, textCtrl.text)),
            child: Text(PurohitL10n.t('submit', lang)),
          ),
        ],
      ),
    ),
  );
  textCtrl.dispose();
  return res;
}

Future<void> showPrivacyPolicyDialog(BuildContext context, String lang) async {
  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(PurohitL10n.t('privacy_and_data', lang)),
      content: const SingleChildScrollView(
        child: Text(
          'Purohit Seva Privacy Notice (DPDP Act 2023):\n\n'
          '1. Client data: We store only your Google account (email, UID) and name. '
          'Phone numbers entered on a pooja job are shared only with admin-approved purohits serving that district, '
          'and are automatically deleted when the job closes or 7 days after the pooja date.\n\n'
          '2. Purohit data: Profile details, mobile number (shown to clients in the Purohit Directory with your consent), '
          'work districts, calendar slots, and work ratings are stored so clients and peer purohits can contact you.\n\n'
          '3. Payments: No money is processed through this app. All dakshina/fees are settled directly.\n\n'
          '4. Personal Backups: Optional backups are stored privately in your own Google Drive hidden App Data folder.\n\n'
          '5. Retention & Deletion: Activity/audit logs are kept for 90 days. You may delete your Purohit Seva data at any time from Settings.',
          style: TextStyle(fontSize: 13.5, height: 1.45),
        ),
      ),
      actions: [
        ElevatedButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(PurohitL10n.t('close', lang)),
        ),
      ],
    ),
  );
}
