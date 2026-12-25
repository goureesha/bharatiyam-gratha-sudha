import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../data/karnataka_districts.dart';
import '../l10n/purohit_l10n.dart';
import '../models/purohit_models.dart';
import '../services/purohit_seva_service.dart';
import '../utils/contact_launcher.dart';
import '../widgets/purohit_common_widgets.dart';

class PurohitCalendarScreen extends StatefulWidget {
  const PurohitCalendarScreen({super.key});

  @override
  State<PurohitCalendarScreen> createState() => _PurohitCalendarScreenState();
}

class _PurohitCalendarScreenState extends State<PurohitCalendarScreen> {
  DateTime _focusedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _selectedDay = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    DateTime.now().day,
  );
  bool _showSharedDistrict = false;

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  Future<void> _showAddSlotDialog() async {
    final svc = context.read<PurohitSevaService>();
    final langSvc = context.read<PurohitLangService>();
    final lang = langSvc.lang;

    String district = svc.myProfile?.homeDistrict ?? 'BENGALURU_URBAN';
    TimeOfDay startTime = const TimeOfDay(hour: 7, minute: 0);
    TimeOfDay endTime = const TimeOfDay(hour: 13, minute: 0);
    String state = 'free';
    int repeatWeeks = 1;
    bool online = svc.myProfile?.online ?? false;
    final kmCtrl = TextEditingController(text: '30');
    final titleCtrl = TextEditingController();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(langSvc.t('add_free_slot')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${langSvc.t('date')}: ${ContactLauncher.formatDate(_selectedDay)}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final t = await showTimePicker(
                              context: ctx, initialTime: startTime);
                          if (t != null) setModalState(() => startTime = t);
                        },
                        child: Text(ContactLauncher.formatTimeOfDay(startTime)),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6),
                      child: Text('–'),
                    ),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final t = await showTimePicker(
                              context: ctx, initialTime: endTime);
                          if (t != null) setModalState(() => endTime = t);
                        },
                        child: Text(ContactLauncher.formatTimeOfDay(endTime)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                DistrictDropdown(
                  value: district,
                  lang: lang,
                  label: langSvc.t('district'),
                  onChanged: (v) {
                    if (v != null && v.isNotEmpty) {
                      setModalState(() => district = v);
                    }
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: state,
                  decoration: const InputDecoration(
                    labelText: 'Slot Type',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: [
                    DropdownMenuItem(
                        value: 'free', child: Text(langSvc.t('slot_free'))),
                    DropdownMenuItem(
                        value: 'blocked',
                        child: Text(langSvc.t('slot_blocked'))),
                  ],
                  onChanged: (v) {
                    if (v != null) setModalState(() => state = v);
                  },
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: kmCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Travel km',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        value: repeatWeeks,
                        decoration: const InputDecoration(
                          labelText: 'Repeat',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: const [
                          DropdownMenuItem(value: 1, child: Text('Once')),
                          DropdownMenuItem(value: 2, child: Text('2 weeks')),
                          DropdownMenuItem(value: 4, child: Text('4 weeks')),
                        ],
                        onChanged: (v) {
                          if (v != null) setModalState(() => repeatWeeks = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Optional note',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: online,
                  title: Text(langSvc.t('online')),
                  onChanged: (v) => setModalState(() => online = v ?? false),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(langSvc.t('cancel')),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(langSvc.t('save')),
            ),
          ],
        ),
      ),
    );

    if (saved == true && mounted) {
      final start = DateTime(
        _selectedDay.year,
        _selectedDay.month,
        _selectedDay.day,
        startTime.hour,
        startTime.minute,
      );
      var end = DateTime(
        _selectedDay.year,
        _selectedDay.month,
        _selectedDay.day,
        endTime.hour,
        endTime.minute,
      );
      if (!end.isAfter(start)) end = start.add(const Duration(hours: 3));

      await svc.addAvailabilitySlot(
        start: start,
        end: end,
        district: district,
        travelKm: int.tryParse(kmCtrl.text.trim()) ?? 30,
        online: online,
        state: state,
        repeatWeeks: repeatWeeks,
        title: titleCtrl.text.trim(),
      );
    }

    kmCtrl.dispose();
    titleCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final svc = context.watch<PurohitSevaService>();
    final langSvc = context.watch<PurohitLangService>();
    final lang = langSvc.lang;
    final uid = svc.uid;
    final homeDistrict = svc.myProfile?.homeDistrict ?? 'BENGALURU_URBAN';

    if (uid == null) return const SizedBox.shrink();

    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: SegmentedButton<bool>(
              segments: [
                ButtonSegment(
                  value: false,
                  label: Text('My ${langSvc.t('tab_calendar')}'),
                  icon: const Icon(Icons.event_available_rounded, size: 17),
                ),
                ButtonSegment(
                  value: true,
                  label: Text(
                      '${KarnatakaDistricts.labelFor(homeDistrict, lang)} Free'),
                  icon: const Icon(Icons.groups_outlined, size: 17),
                ),
              ],
              selected: {_showSharedDistrict},
              onSelectionChanged: (s) =>
                  setState(() => _showSharedDistrict = s.first),
            ),
          ),
          Expanded(
            child: _showSharedDistrict
                ? _buildSharedDistrictList(svc, homeDistrict, lang)
                : _buildMyCalendar(svc, uid, langSvc),
          ),
        ],
      ),
      floatingActionButton: _showSharedDistrict
          ? null
          : FloatingActionButton.extended(
              onPressed: _showAddSlotDialog,
              icon: const Icon(Icons.add_rounded),
              label: Text(langSvc.t('add_free_slot')),
            ),
    );
  }

  Widget _buildSharedDistrictList(
    PurohitSevaService svc,
    String district,
    String lang,
  ) {
    return StreamBuilder<List<AvailabilitySlot>>(
      stream: svc.streamDistrictFreeSlots(district),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final slots = snap.data ?? const [];
        if (slots.isEmpty) {
          return Center(
            child: Text(
              'No shared free slots in ${KarnatakaDistricts.labelFor(district, lang)} yet.',
              style: TextStyle(color: Colors.grey.shade600),
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: slots.length,
          itemBuilder: (_, i) {
            final s = slots[i];
            return Card(
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Colors.green,
                  child: Icon(Icons.check_rounded, color: Colors.white),
                ),
                title: Text(s.purohitName),
                subtitle: Text(
                  '${ContactLauncher.formatDateTime(s.start)} – '
                  '${ContactLauncher.formatTimeOfDay(TimeOfDay.fromDateTime(s.end))}\n'
                  'Travel up to ${s.travelKm} km${s.online ? ' · Online OK' : ''}',
                ),
                isThreeLine: true,
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildMyCalendar(
    PurohitSevaService svc,
    String uid,
    PurohitLangService langSvc,
  ) {
    final lang = langSvc.lang;
    return StreamBuilder<List<AvailabilitySlot>>(
      stream: svc.streamMyAvailability(uid),
      builder: (context, snap) {
        final allSlots = snap.data ?? const [];
        final daySlots =
            allSlots.where((s) => _sameDay(s.start, _selectedDay)).toList();

        return ListView(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 90),
          children: [
            _buildMonthGrid(context, allSlots),
            const SizedBox(height: 12),
            Text(
              '${ContactLauncher.formatDate(_selectedDay)} (${daySlots.length})',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            if (daySlots.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'No slots on this date. Tap "${langSvc.t('add_free_slot')}" to share your free time.',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ),
              ),
            for (final slot in daySlots)
              Card(
                child: ListTile(
                  leading: Icon(
                    slot.state == 'booked'
                        ? Icons.event_busy_rounded
                        : slot.state == 'blocked'
                            ? Icons.block_rounded
                            : Icons.event_available_rounded,
                    color: slot.state == 'booked'
                        ? Colors.deepOrange
                        : slot.state == 'blocked'
                            ? Colors.grey
                            : Colors.green.shade700,
                  ),
                  title: Text(
                    '${ContactLauncher.formatTimeOfDay(TimeOfDay.fromDateTime(slot.start))} – '
                    '${ContactLauncher.formatTimeOfDay(TimeOfDay.fromDateTime(slot.end))}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    '${langSvc.t('slot_${slot.state}')} · ${KarnatakaDistricts.labelFor(slot.district, lang)}'
                    '${slot.refTitle != null && slot.refTitle!.isNotEmpty ? '\n${slot.refTitle}' : ''}',
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline_rounded,
                        color: Colors.red),
                    onPressed: () => svc.deleteAvailabilitySlot(slot.id),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildMonthGrid(BuildContext context, List<AvailabilitySlot> slots) {
    final primary = Theme.of(context).colorScheme.primary;
    final firstOfMonth = DateTime(_focusedMonth.year, _focusedMonth.month, 1);
    final daysInMonth =
        DateTime(_focusedMonth.year, _focusedMonth.month + 1, 0).day;
    final startWeekday = firstOfMonth.weekday % 7; // Sun=0..Sat=6
    const monthNames = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December',
    ];
    const weekdays = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left_rounded),
                  onPressed: () => setState(() {
                    _focusedMonth = DateTime(
                        _focusedMonth.year, _focusedMonth.month - 1);
                  }),
                ),
                Text(
                  '${monthNames[_focusedMonth.month - 1]} ${_focusedMonth.year}',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right_rounded),
                  onPressed: () => setState(() {
                    _focusedMonth = DateTime(
                        _focusedMonth.year, _focusedMonth.month + 1);
                  }),
                ),
              ],
            ),
            Row(
              children: weekdays
                  .map((w) => Expanded(
                        child: Center(
                          child: Text(w,
                              style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey)),
                        ),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 6),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: startWeekday + daysInMonth,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                childAspectRatio: 1.05,
              ),
              itemBuilder: (_, idx) {
                if (idx < startWeekday) return const SizedBox.shrink();
                final dayNum = idx - startWeekday + 1;
                final day = DateTime(
                    _focusedMonth.year, _focusedMonth.month, dayNum);
                final isSelected = _sameDay(day, _selectedDay);
                final daySlots =
                    slots.where((s) => _sameDay(s.start, day)).toList();
                final hasBooked = daySlots.any((s) => s.state == 'booked');
                final hasFree = daySlots.any((s) => s.state == 'free');

                return InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => setState(() => _selectedDay = day),
                  child: Container(
                    margin: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? primary
                          : (hasBooked
                              ? Colors.deepOrange.withOpacity(0.14)
                              : hasFree
                                  ? Colors.green.withOpacity(0.14)
                                  : null),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '$dayNum',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: isSelected ? Colors.white : null,
                          ),
                        ),
                        if (hasBooked || hasFree)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (hasFree)
                                Container(
                                  width: 5,
                                  height: 5,
                                  margin: const EdgeInsets.only(top: 2, right: 2),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? Colors.white
                                        : Colors.green.shade700,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              if (hasBooked)
                                Container(
                                  width: 5,
                                  height: 5,
                                  margin: const EdgeInsets.only(top: 2),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? Colors.amber
                                        : Colors.deepOrange,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                            ],
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
