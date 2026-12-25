import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../services/auth_service.dart';
import '../data/karnataka_districts.dart';
import '../data/pooja_master_data.dart';
import '../l10n/purohit_l10n.dart';
import '../models/purohit_models.dart';
import '../services/purohit_seva_service.dart';
import '../widgets/purohit_common_widgets.dart';

class PurohitOnboardingScreen extends StatefulWidget {
  final bool isEditing;
  const PurohitOnboardingScreen({super.key, this.isEditing = false});

  @override
  State<PurohitOnboardingScreen> createState() =>
      _PurohitOnboardingScreenState();
}

class _PurohitOnboardingScreenState extends State<PurohitOnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _townCtrl = TextEditingController();
  final _expCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();

  String _homeDistrict = 'BENGALURU_URBAN';
  final Set<String> _workDistricts = {'BENGALURU_URBAN'};
  String _shakha = 'RIGVEDA';
  final Set<String> _languages = {'kn'};
  final Set<String> _poojas = {'GANAPATI_HOMA', 'SATYANARAYANA'};
  bool _online = false;
  bool _phoneConsent = false;
  bool _seeded = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _townCtrl.dispose();
    _expCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  void _seedFromExisting(PurohitSevaService svc, AuthService auth) {
    if (_seeded) return;
    _seeded = true;
    final PurohitProfile? p = svc.myProfile;
    if (p != null) {
      _nameCtrl.text = p.name;
      _phoneCtrl.text = p.phone;
      _townCtrl.text = p.town;
      _expCtrl.text = p.experienceYears.toString();
      _bioCtrl.text = p.bio;
      _homeDistrict =
          p.homeDistrict.isNotEmpty ? p.homeDistrict : 'BENGALURU_URBAN';
      _workDistricts
        ..clear()
        ..addAll(p.workDistricts.isNotEmpty ? p.workDistricts : [_homeDistrict]);
      _shakha = p.shakha.isNotEmpty ? p.shakha : 'RIGVEDA';
      _languages
        ..clear()
        ..addAll(p.languages.isNotEmpty ? p.languages : ['kn']);
      _poojas
        ..clear()
        ..addAll(p.poojas);
      _online = p.online;
      _phoneConsent = p.phoneConsent;
    } else {
      _nameCtrl.text = auth.fullName.isNotEmpty
          ? auth.fullName
          : (auth.displayName ?? '');
      _phoneCtrl.text = auth.phone;
    }
  }

  void _onHomeDistrictChanged(String? newDist) {
    if (newDist == null || newDist.isEmpty) return;
    setState(() {
      _homeDistrict = newDist;
      _workDistricts.add(newDist);
      final maxD = context.read<PurohitSevaService>().config.maxWorkDistricts;
      while (_workDistricts.length > maxD) {
        final toRemove =
            _workDistricts.firstWhere((d) => d != _homeDistrict);
        _workDistricts.remove(toRemove);
      }
    });
  }

  void _toggleWorkDistrict(String code, int maxD) {
    if (code == _homeDistrict) return; // Home district is always included
    setState(() {
      if (_workDistricts.contains(code)) {
        _workDistricts.remove(code);
      } else {
        if (_workDistricts.length >= maxD) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Maximum $maxD districts allowed.')),
          );
          return;
        }
        _workDistricts.add(code);
      }
    });
  }

  Future<void> _pickAdditionalDistrict(String lang, int maxD) async {
    if (_workDistricts.length >= maxD) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Maximum $maxD districts allowed.')),
      );
      return;
    }
    final picked = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(PurohitL10n.t('district', lang)),
        children: KarnatakaDistricts.all
            .where((d) => !_workDistricts.contains(d.code))
            .map(
              (d) => SimpleDialogOption(
                onPressed: () => Navigator.pop(ctx, d.code),
                child: Text(d.label(lang)),
              ),
            )
            .toList(),
      ),
    );
    if (picked != null) {
      _toggleWorkDistrict(picked, maxD);
    }
  }

  Future<void> _pickPoojasDialog(String lang) async {
    final temp = Set<String>.from(_poojas);
    String query = '';
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final items = PoojaMasterData.all
              .where((p) => p.code != PoojaMasterData.otherCode)
              .where((p) => p.matchesQuery(query))
              .toList();
          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.85,
            maxChildSize: 0.95,
            builder: (_, scrollCtrl) => Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${PurohitL10n.t('pooja_type', lang)} (${temp.length})',
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                      ElevatedButton(
                        onPressed: () {
                          setState(() {
                            _poojas
                              ..clear()
                              ..addAll(temp);
                          });
                          Navigator.pop(ctx);
                        },
                        child: Text(PurohitL10n.t('save', lang)),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: PurohitL10n.t('search', lang),
                      prefixIcon: const Icon(Icons.search_rounded),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      isDense: true,
                    ),
                    onChanged: (v) => setModalState(() => query = v),
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: ListView.builder(
                    controller: scrollCtrl,
                    itemCount: items.length,
                    itemBuilder: (_, i) {
                      final p = items[i];
                      final checked = temp.contains(p.code);
                      return CheckboxListTile(
                        dense: true,
                        value: checked,
                        title: Text(p.label(lang)),
                        subtitle: Text(
                          PoojaMasterData.categoryLabel(p.category, lang),
                          style: const TextStyle(fontSize: 11.5),
                        ),
                        onChanged: (v) {
                          setModalState(() {
                            if (v == true) {
                              temp.add(p.code);
                            } else {
                              temp.remove(p.code);
                            }
                          });
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!_phoneConsent) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please accept the directory phone visibility consent.'),
        ),
      );
      return;
    }
    if (_poojas.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one pooja.')),
      );
      return;
    }

    final svc = context.read<PurohitSevaService>();
    final ok = await svc.savePurohitProfile(
      name: _nameCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      homeDistrict: _homeDistrict,
      workDistricts: _workDistricts.toList(),
      town: _townCtrl.text.trim(),
      shakha: _shakha,
      languages: _languages.toList(),
      poojas: _poojas.toList(),
      online: _online,
      experienceYears: int.tryParse(_expCtrl.text.trim()) ?? 0,
      bio: _bioCtrl.text.trim(),
      phoneConsent: _phoneConsent,
    );

    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Purohit profile saved.')),
      );
      if (widget.isEditing && Navigator.canPop(context)) {
        Navigator.pop(context);
      }
    } else if (svc.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(svc.error!)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final svc = context.watch<PurohitSevaService>();
    final auth = context.watch<AuthService>();
    final langSvc = context.watch<PurohitLangService>();
    final lang = langSvc.lang;
    final maxD = svc.config.maxWorkDistricts;

    _seedFromExisting(svc, auth);
    final neighbours = KarnatakaDistricts.neighboursOf(_homeDistrict);

    return Scaffold(
      appBar: AppBar(
        title: Text(langSvc.t('purohit_profile_setup')),
        actions: const [LanguageSwitcherButton()],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nameCtrl,
              decoration: InputDecoration(
                labelText: 'Full Name *',
                prefixIcon: const Icon(Icons.person_outline_rounded),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              validator: (v) =>
                  (v?.trim().length ?? 0) < 2 ? 'Enter your name' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: '${langSvc.t('phone_number')} *',
                hintText: '+91 98XXXXXXXX',
                prefixIcon: const Icon(Icons.phone_android_rounded),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              validator: (v) {
                final d = (v ?? '').replaceAll(RegExp(r'[^0-9]'), '');
                return (d.length < 10 || d.length > 15)
                    ? 'Enter a valid mobile number'
                    : null;
              },
            ),
            const SizedBox(height: 14),

            // Work Area Section
            Card(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.location_on_rounded,
                            color: Theme.of(context).colorScheme.primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${langSvc.t('nearby_work_districts')} (${_workDistricts.length}/$maxD)',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DistrictDropdown(
                      value: _homeDistrict,
                      lang: lang,
                      label: langSvc.t('home_district'),
                      onChanged: _onHomeDistrictChanged,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      langSvc.t('suggested_neighbours'),
                      style: const TextStyle(
                          fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        FilterChip(
                          label: Text(
                            '★ ${KarnatakaDistricts.labelFor(_homeDistrict, lang)}',
                          ),
                          selected: true,
                          onSelected: (_) {},
                        ),
                        for (final n in neighbours)
                          FilterChip(
                            label: Text(n.label(lang)),
                            selected: _workDistricts.contains(n.code),
                            onSelected: (_) =>
                                _toggleWorkDistrict(n.code, maxD),
                          ),
                        for (final extra in _workDistricts.where((c) =>
                            c != _homeDistrict &&
                            !neighbours.any((n) => n.code == c)))
                          InputChip(
                            label: Text(KarnatakaDistricts.labelFor(extra, lang)),
                            selected: true,
                            onDeleted: () => _toggleWorkDistrict(extra, maxD),
                          ),
                        ActionChip(
                          avatar: const Icon(Icons.add_rounded, size: 16),
                          label: const Text('Add other'),
                          onPressed: () => _pickAdditionalDistrict(lang, maxD),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _townCtrl,
                      decoration: InputDecoration(
                        labelText: langSvc.t('town_locality'),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12)),
                        isDense: true,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Shakha & Experience
            DropdownButtonFormField<String>(
              value: _shakha,
              decoration: InputDecoration(
                labelText: 'Veda Shakha / Sampradaya',
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              items: PurohitL10n.vedaShakhaCodes
                  .map(
                    (c) => DropdownMenuItem(
                      value: c,
                      child: Text(PurohitL10n.shakhaLabel(c, lang)),
                    ),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _shakha = v);
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _expCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Years of Experience',
                prefixIcon: const Icon(Icons.work_history_outlined),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 12),

            // Languages
            Text(
              'Languages Known',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: PurohitL10n.supportedLanguages.map((l) {
                final sel = _languages.contains(l.code);
                return FilterChip(
                  label: Text(l.nativeName),
                  selected: sel,
                  onSelected: (v) {
                    setState(() {
                      if (v) {
                        _languages.add(l.code);
                      } else if (_languages.length > 1) {
                        _languages.remove(l.code);
                      }
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 12),

            // Poojas Performed
            Card(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              child: ListTile(
                leading: const Icon(Icons.local_fire_department_rounded),
                title: Text('${langSvc.t('pooja_type')} (${_poojas.length})'),
                subtitle: Text(
                  _poojas
                      .take(4)
                      .map((c) => PoojaMasterData.labelFor(c, lang))
                      .join(', '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const Icon(Icons.edit_rounded),
                onTap: () => _pickPoojasDialog(lang),
              ),
            ),
            const SizedBox(height: 8),

            // Online poojas toggle
            SwitchListTile(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              tileColor: Theme.of(context).cardColor,
              title: Text(langSvc.t('online')),
              subtitle: const Text(
                  'Receive online pooja requests from Karnataka, India & NRI clients'),
              value: _online,
              onChanged: (v) => setState(() => _online = v),
            ),
            const SizedBox(height: 12),

            TextFormField(
              controller: _bioCtrl,
              maxLines: 3,
              maxLength: 350,
              decoration: InputDecoration(
                labelText: 'Short Bio / Patashala / Specialization',
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 8),

            CheckboxListTile(
              value: _phoneConsent,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(
                langSvc.t('directory_phone_consent'),
                style: const TextStyle(fontSize: 13),
              ),
              onChanged: (v) => setState(() => _phoneConsent = v ?? false),
            ),
            const SizedBox(height: 16),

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
                  : const Icon(Icons.check_circle_outline_rounded),
              label: Text(
                langSvc.t('save'),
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
