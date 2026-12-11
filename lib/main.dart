import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

// =============================================================
//  WATER REMINDER APP
//  Concepts: Navigation, Forms, State Management (Provider),
//  Dynamic ListView, Local Storage (shared_preferences), CRUD,
//  LayoutBuilder (optional)
// =============================================================

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState();
  await state.load();
  runApp(ChangeNotifierProvider.value(value: state, child: const WaterApp()));
}

// ---------------------------------------------------------------
//  Helpers
// ---------------------------------------------------------------
String fmt(int n) => n.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+$)'),
      (m) => '${m[1]}.',
    );

String hhmm(int h, int m) =>
    '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

const kBlue = Color(0xFF00A0E3);
const kTeal = Color(0xFF0A7A91);

extension Pal on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color get panel =>
      isDark ? const Color(0xFF2C2C2C) : const Color(0xFFD9D9D9);
  Color get card => isDark ? const Color(0xFF1E1E1E) : Colors.white;
  Color get ink => isDark ? Colors.white : Colors.black;
}

const TextStyle kTitle = TextStyle(
  fontFamily: 'serif',
  fontSize: 34,
  fontWeight: FontWeight.w500,
);

// ---------------------------------------------------------------
//  Translations
// ---------------------------------------------------------------
const Map<String, Map<String, String>> _strings = {
  'en': {
    'home': 'Home',
    'schedule': 'Schedule',
    'history': 'History',
    'settings': 'Settings',
    'today_progress': 'Today’s Progress',
    'hi': 'Hi',
    'daily_goal': 'Daily Goal',
    'set_goal': 'Set daily goal (ml)',
    'next_reminder': 'Next Reminder',
    'no_reminder': 'No active reminder',
    'add_drink': 'Add drink',
    'edit_drink': 'Edit drink',
    'amount_ml': 'Amount (ml)',
    'cancel': 'Cancel',
    'save': 'Save',
    'delete': 'Delete',
    'invalid': 'Enter a valid number',
    'range': 'Must be between 50 and 10000',
    'bedtime': 'Bedtime',
    'wake': 'Wake up',
    'add_reminder': 'Add reminder',
    'edit_reminder': 'Edit reminder',
    'pick_time': 'Pick time',
    'duplicate': 'A reminder at this time already exists',
    'no_reminders': 'No reminders yet. Tap + to add one.',
    'hydration_history': 'Hydration History',
    'this_week': 'This Week',
    'week': 'Week',
    'ml_consumed': 'mL Consumed',
    'entries': 'Drinks',
    'no_entries': 'No drinks recorded this day.',
    'goal': 'Goal',
    'total': 'Total',
    'account': 'Account',
    'appearance': 'Appearance',
    'language': 'Language',
    'dark_mode': 'Dark mode',
    'name': 'Your name',
    'name_required': 'Please enter at least 2 characters',
    'saved': 'Saved',
    'reset_data': 'Reset all data',
    'reset_confirm': 'Delete all drinks and reset reminders?',
    'english': 'English',
    'indonesian': 'Bahasa Indonesia',
  },
  'id': {
    'home': 'Beranda',
    'schedule': 'Jadwal',
    'history': 'Riwayat',
    'settings': 'Pengaturan',
    'today_progress': 'Progres Hari Ini',
    'hi': 'Halo',
    'daily_goal': 'Target Harian',
    'set_goal': 'Atur target harian (ml)',
    'next_reminder': 'Pengingat Berikutnya',
    'no_reminder': 'Tidak ada pengingat aktif',
    'add_drink': 'Tambah minum',
    'edit_drink': 'Ubah minum',
    'amount_ml': 'Jumlah (ml)',
    'cancel': 'Batal',
    'save': 'Simpan',
    'delete': 'Hapus',
    'invalid': 'Masukkan angka yang valid',
    'range': 'Harus antara 50 dan 10000',
    'bedtime': 'Waktu tidur',
    'wake': 'Bangun',
    'add_reminder': 'Tambah pengingat',
    'edit_reminder': 'Ubah pengingat',
    'pick_time': 'Pilih waktu',
    'duplicate': 'Pengingat di jam ini sudah ada',
    'no_reminders': 'Belum ada pengingat. Tekan + untuk menambah.',
    'hydration_history': 'Riwayat Hidrasi',
    'this_week': 'Minggu Ini',
    'week': 'Minggu',
    'ml_consumed': 'mL Dikonsumsi',
    'entries': 'Minum',
    'no_entries': 'Belum ada catatan minum hari ini.',
    'goal': 'Target',
    'total': 'Total',
    'account': 'Akun',
    'appearance': 'Tampilan',
    'language': 'Bahasa',
    'dark_mode': 'Mode gelap',
    'name': 'Nama kamu',
    'name_required': 'Isi minimal 2 karakter',
    'saved': 'Tersimpan',
    'reset_data': 'Reset semua data',
    'reset_confirm': 'Hapus semua catatan minum dan reset pengingat?',
    'english': 'English',
    'indonesian': 'Bahasa Indonesia',
  },
};

const _months = [
  'JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN',
  'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'
];

// ---------------------------------------------------------------
//  Models
// ---------------------------------------------------------------
class Intake {
  final String id;
  int ml;
  DateTime time;

  Intake({required this.id, required this.ml, required this.time});

  Map<String, dynamic> toJson() =>
      {'id': id, 'ml': ml, 'time': time.toIso8601String()};

  factory Intake.fromJson(Map<String, dynamic> j) =>
      Intake(id: j['id'], ml: j['ml'], time: DateTime.parse(j['time']));
}

class Reminder {
  final String id;
  int hour;
  int minute;
  int ml;
  bool enabled;

  Reminder({
    required this.id,
    required this.hour,
    required this.minute,
    required this.ml,
    this.enabled = true,
  });

  int get minutes => hour * 60 + minute;

  Map<String, dynamic> toJson() => {
        'id': id,
        'hour': hour,
        'minute': minute,
        'ml': ml,
        'enabled': enabled,
      };

  factory Reminder.fromJson(Map<String, dynamic> j) => Reminder(
        id: j['id'],
        hour: j['hour'],
        minute: j['minute'],
        ml: j['ml'],
        enabled: j['enabled'],
      );
}

// ---------------------------------------------------------------
//  State management (Provider + ChangeNotifier) + local storage
// ---------------------------------------------------------------
class AppState extends ChangeNotifier {
  late SharedPreferences _p;

  int goal = 2000;
  List<Intake> intakes = [];
  List<Reminder> reminders = [];
  bool dark = false;
  String lang = 'en';
  String userName = '';
  int bedMinutes = 22 * 60;
  int wakeMinutes = 5 * 60;

  String t(String key) => _strings[lang]![key] ?? key;

  List<String> get dayNames => lang == 'id'
      ? ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min']
      : ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  static int _idCounter = 0;
  String _newId() =>
      '${DateTime.now().microsecondsSinceEpoch}_${_idCounter++}';

  List<Reminder> _defaultReminders() => [
        for (final h in [8, 10, 12, 14, 16, 18])
          Reminder(id: _newId(), hour: h, minute: 0, ml: 200),
      ];

  // ---------- load / save ----------
  Future<void> load() async {
    _p = await SharedPreferences.getInstance();
    goal = _p.getInt('goal') ?? 2000;
    dark = _p.getBool('dark') ?? false;
    lang = _p.getString('lang') ?? 'en';
    userName = _p.getString('name') ?? '';
    bedMinutes = _p.getInt('bed') ?? 22 * 60;
    wakeMinutes = _p.getInt('wake') ?? 5 * 60;

    final rawIntakes = _p.getString('intakes');
    if (rawIntakes != null) {
      intakes = (jsonDecode(rawIntakes) as List)
          .map((e) => Intake.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    final rawReminders = _p.getString('reminders');
    if (rawReminders != null) {
      reminders = (jsonDecode(rawReminders) as List)
          .map((e) => Reminder.fromJson(e as Map<String, dynamic>))
          .toList();
    } else {
      reminders = _defaultReminders();
    }
    _sort();
  }

  Future<void> _save() async {
    await _p.setInt('goal', goal);
    await _p.setBool('dark', dark);
    await _p.setString('lang', lang);
    await _p.setString('name', userName);
    await _p.setInt('bed', bedMinutes);
    await _p.setInt('wake', wakeMinutes);
    await _p.setString(
        'intakes', jsonEncode(intakes.map((e) => e.toJson()).toList()));
    await _p.setString(
        'reminders', jsonEncode(reminders.map((e) => e.toJson()).toList()));
  }

  void _sort() => reminders.sort((a, b) => a.minutes.compareTo(b.minutes));

  void _commit() {
    _sort();
    notifyListeners();
    _save();
  }

  // ---------- intake CRUD ----------
  List<Intake> intakesOn(DateTime day) {
    final list = intakes.where((i) => sameDay(i.time, day)).toList();
    list.sort((a, b) => a.time.compareTo(b.time));
    return list;
  }

  int totalOn(DateTime day) =>
      intakes.where((i) => sameDay(i.time, day)).fold(0, (s, i) => s + i.ml);

  int get todayTotal => totalOn(DateTime.now());

  void addIntake(int ml, [DateTime? day]) {
    final now = DateTime.now();
    final time = (day == null || sameDay(day, now))
        ? now
        : DateTime(day.year, day.month, day.day, 12);
    intakes.add(Intake(id: _newId(), ml: ml, time: time));
    _commit();
  }

  void updateIntake(String id, int ml) {
    intakes.firstWhere((i) => i.id == id).ml = ml;
    _commit();
  }

  void deleteIntake(String id) {
    intakes.removeWhere((i) => i.id == id);
    _commit();
  }

  // ---------- reminder CRUD ----------
  bool hasReminderAt(int hour, int minute, {String? exceptId}) => reminders
      .any((r) => r.hour == hour && r.minute == minute && r.id != exceptId);

  void addReminder(int hour, int minute, int ml) {
    reminders.add(Reminder(id: _newId(), hour: hour, minute: minute, ml: ml));
    _commit();
  }

  void updateReminder(String id, int hour, int minute, int ml) {
    final r = reminders.firstWhere((r) => r.id == id);
    r.hour = hour;
    r.minute = minute;
    r.ml = ml;
    _commit();
  }

  void toggleReminder(String id, bool value) {
    reminders.firstWhere((r) => r.id == id).enabled = value;
    _commit();
  }

  void deleteReminder(String id) {
    reminders.removeWhere((r) => r.id == id);
    _commit();
  }

  Reminder? nextReminder() {
    final active = reminders.where((r) => r.enabled).toList();
    if (active.isEmpty) return null;
    final now = TimeOfDay.now();
    final nowM = now.hour * 60 + now.minute;
    for (final r in active) {
      if (r.minutes > nowM) return r;
    }
    return active.first; // tomorrow's first reminder
  }

  // ---------- settings ----------
  void setGoal(int v) {
    goal = v;
    _commit();
  }

  void setDark(bool v) {
    dark = v;
    _commit();
  }

  void setLang(String v) {
    lang = v;
    _commit();
  }

  void setName(String v) {
    userName = v;
    _commit();
  }

  void setBed(int minutes) {
    bedMinutes = minutes;
    _commit();
  }

  void setWake(int minutes) {
    wakeMinutes = minutes;
    _commit();
  }

  void resetAll() {
    intakes = [];
    reminders = _defaultReminders();
    goal = 2000;
    bedMinutes = 22 * 60;
    wakeMinutes = 5 * 60;
    _commit();
  }
}

// ---------------------------------------------------------------
//  App root
// ---------------------------------------------------------------
class WaterApp extends StatelessWidget {
  const WaterApp({super.key});

  ThemeData _theme(Brightness b) => ThemeData(
        useMaterial3: true,
        brightness: b,
        colorSchemeSeed: kBlue,
        scaffoldBackgroundColor: b == Brightness.light
            ? const Color(0xFFFFFBEF)
            : const Color(0xFF121212),
      );

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return MaterialApp(
      title: 'Water Reminder',
      debugShowCheckedModeBanner: false,
      themeMode: s.dark ? ThemeMode.dark : ThemeMode.light,
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      home: const RootPage(),
    );
  }
}

class RootPage extends StatefulWidget {
  const RootPage({super.key});

  @override
  State<RootPage> createState() => _RootPageState();
}

class _RootPageState extends State<RootPage> {
  int _index = 0;

  static const _pages = <Widget>[
    HomePage(),
    SchedulePage(),
    HistoryPage(),
    SettingsPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: IndexedStack(index: _index, children: _pages),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 10),
          child: NavPill(
            index: _index,
            onTap: (i) => setState(() => _index = i),
          ),
        ),
      ),
    );
  }
}

class NavPill extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  const NavPill({super.key, required this.index, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final items = <(IconData, String)>[
      (Icons.home_filled, 'home'),
      (Icons.schedule, 'schedule'),
      (Icons.history, 'history'),
      (Icons.settings_outlined, 'settings'),
    ];
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      decoration: BoxDecoration(
        color: context.panel,
        borderRadius: BorderRadius.circular(40),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(items.length, (i) {
          final sel = i == index;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onTap(i),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: sel ? context.card : Colors.transparent,
                  ),
                  child: Icon(items[i].$1, size: 28, color: context.ink),
                ),
                Text(
                  s.t(items[i].$2),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: context.ink,
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

class Pill extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  const Pill({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.panel,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

// ---------------------------------------------------------------
//  Reusable forms (dialogs)
// ---------------------------------------------------------------
Future<void> showIntakeForm(
  BuildContext context, {
  Intake? existing,
  DateTime? day,
  int? initialMl,
}) async {
  final s = context.read<AppState>();
  final ctrl =
      TextEditingController(text: (existing?.ml ?? initialMl ?? 200).toString());
  final key = GlobalKey<FormState>();

  await showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(existing == null ? s.t('add_drink') : s.t('edit_drink')),
      content: Form(
        key: key,
        child: TextFormField(
          controller: ctrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: s.t('amount_ml'),
            border: const OutlineInputBorder(),
          ),
          validator: (v) {
            final n = int.tryParse((v ?? '').trim());
            if (n == null) return s.t('invalid');
            if (n < 10 || n > 5000) return '10 - 5000';
            return null;
          },
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx), child: Text(s.t('cancel'))),
        FilledButton(
          onPressed: () {
            if (!key.currentState!.validate()) return;
            final ml = int.parse(ctrl.text.trim());
            if (existing == null) {
              s.addIntake(ml, day);
            } else {
              s.updateIntake(existing.id, ml);
            }
            Navigator.pop(ctx);
          },
          child: Text(s.t('save')),
        ),
      ],
    ),
  );
}

Future<void> showGoalForm(BuildContext context) async {
  final s = context.read<AppState>();
  final ctrl = TextEditingController(text: s.goal.toString());
  final key = GlobalKey<FormState>();

  await showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(s.t('set_goal')),
      content: Form(
        key: key,
        child: TextFormField(
          controller: ctrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(border: OutlineInputBorder()),
          validator: (v) {
            final n = int.tryParse((v ?? '').trim());
            if (n == null) return s.t('invalid');
            if (n < 500 || n > 10000) return '500 - 10000';
            return null;
          },
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx), child: Text(s.t('cancel'))),
        FilledButton(
          onPressed: () {
            if (!key.currentState!.validate()) return;
            s.setGoal(int.parse(ctrl.text.trim()));
            Navigator.pop(ctx);
          },
          child: Text(s.t('save')),
        ),
      ],
    ),
  );
}

// ---------------------------------------------------------------
//  PAGE 1 : HOME
// ---------------------------------------------------------------
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final next = s.nextReminder();
    final progress = s.goal == 0
        ? 0.0
        : (s.todayTotal / s.goal).clamp(0.0, 1.0).toDouble();

    return LayoutBuilder(
      builder: (context, c) {
        final bottleH = (c.maxHeight * 0.40).clamp(160.0, 340.0).toDouble();
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: Column(
            children: [
              Text(s.t('today_progress'),
                  textAlign: TextAlign.center, style: kTitle),
              if (s.userName.isNotEmpty)
                Text('${s.t('hi')}, ${s.userName}!',
                    style: const TextStyle(fontSize: 16)),
              const SizedBox(height: 16),
              TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: progress),
                duration: const Duration(milliseconds: 700),
                curve: Curves.easeOut,
                builder: (context, v, _) => SizedBox(
                  width: bottleH * 0.42,
                  height: bottleH,
                  child: CustomPaint(painter: BottlePainter(v)),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '${fmt(s.todayTotal)} / ${fmt(s.goal)} ml',
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  Pill(
                    onTap: () => showGoalForm(context),
                    child: Text(
                      '${s.t('daily_goal')}: ${fmt(s.goal)} ml',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ),
                  Pill(
                    onTap: () => s.setGoal(s.goal + 250),
                    child: const Icon(Icons.add, size: 22),
                  ),
                  Pill(
                    onTap: () {
                      if (s.goal > 500) s.setGoal(s.goal - 250);
                    },
                    child: const Icon(Icons.remove, size: 22),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () =>
                    showIntakeForm(context, initialMl: next?.ml ?? 200),
                icon: const Icon(Icons.local_drink),
                label: Text(s.t('add_drink')),
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                color: context.panel,
                child: next == null
                    ? Text(s.t('no_reminder'),
                        style: const TextStyle(fontSize: 18))
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${s.t('next_reminder')}:\n${hhmm(next.hour, next.minute)}',
                            style: const TextStyle(fontSize: 18),
                          ),
                          Text('[ ${fmt(next.ml)} ml ]',
                              style: const TextStyle(fontSize: 20)),
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class BottlePainter extends CustomPainter {
  final double progress;
  BottlePainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final capH = h * 0.08;
    final neckH = h * 0.05;
    final shoulderTop = capH + neckH;
    final shoulderBottom = shoulderTop + h * 0.18;

    final body = Path()
      ..moveTo(w * 0.36, capH)
      ..lineTo(w * 0.64, capH)
      ..lineTo(w * 0.64, shoulderTop)
      ..quadraticBezierTo(w * 0.98, shoulderTop + h * 0.06, w * 0.98,
          shoulderBottom)
      ..lineTo(w * 0.98, h - w * 0.1)
      ..quadraticBezierTo(w * 0.98, h, w * 0.88, h)
      ..lineTo(w * 0.12, h)
      ..quadraticBezierTo(w * 0.02, h, w * 0.02, h - w * 0.1)
      ..lineTo(w * 0.02, shoulderBottom)
      ..quadraticBezierTo(w * 0.02, shoulderTop + h * 0.06, w * 0.36,
          shoulderTop)
      ..close();

    // bottle glass
    canvas.drawPath(
        body, Paint()..color = const Color(0x1A00A0E3)..style = PaintingStyle.fill);

    // water
    final top = h - (h - capH) * progress;
    canvas.save();
    canvas.clipPath(body);
    canvas.drawRect(
        Rect.fromLTRB(0, top, w, h), Paint()..color = kBlue);
    canvas.restore();

    // outline
    canvas.drawPath(
      body,
      Paint()
        ..color = kTeal
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );

    // cap
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTRB(w * 0.34, 0, w * 0.66, capH), const Radius.circular(6)),
      Paint()..color = kTeal,
    );
  }

  @override
  bool shouldRepaint(covariant BottlePainter old) => old.progress != progress;
}

// ---------------------------------------------------------------
//  PAGE 2 : SCHEDULE  (Dynamic ListView + CRUD)
// ---------------------------------------------------------------
class SchedulePage extends StatelessWidget {
  const SchedulePage({super.key});

  Future<void> _pickMinutes(
      BuildContext context, int current, ValueChanged<int> onPicked) async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
    );
    if (t != null) onPicked(t.hour * 60 + t.minute);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();

    Widget header(IconData icon, String label, int minutes,
        ValueChanged<int> onPicked) {
      return Expanded(
        child: InkWell(
          onTap: () => _pickMinutes(context, minutes, onPicked),
          child: Column(
            children: [
              Icon(icon, color: Colors.white, size: 40),
              const SizedBox(height: 4),
              Text(
                hhmm(minutes ~/ 60, minutes % 60),
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.w800),
              ),
              Text(label,
                  style: const TextStyle(color: Colors.white70, fontSize: 12)),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton(
        onPressed: () => showReminderForm(context),
        child: const Icon(Icons.add),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: context.panel,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Row(
                  children: [
                    header(Icons.nightlight_round, s.t('bedtime'),
                        s.bedMinutes, s.setBed),
                    header(Icons.wb_sunny, s.t('wake'), s.wakeMinutes,
                        s.setWake),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: context.card,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: s.reminders.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(s.t('no_reminders'),
                                textAlign: TextAlign.center),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                          itemCount: s.reminders.length,
                          separatorBuilder: (_, __) =>
                              Divider(color: context.ink, height: 1),
                          itemBuilder: (context, i) {
                            final r = s.reminders[i];
                            return Dismissible(
                              key: ValueKey(r.id),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                color: Colors.red,
                                alignment: Alignment.centerRight,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 20),
                                child: const Icon(Icons.delete,
                                    color: Colors.white),
                              ),
                              onDismissed: (_) => s.deleteReminder(r.id),
                              child: ListTile(
                                contentPadding: EdgeInsets.zero,
                                onTap: () =>
                                    showReminderForm(context, existing: r),
                                title: Text(
                                  hhmm(r.hour, r.minute),
                                  style: const TextStyle(
                                      fontSize: 30,
                                      fontWeight: FontWeight.w800),
                                ),
                                subtitle: Text('${fmt(r.ml)} ml'),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Switch(
                                      value: r.enabled,
                                      onChanged: (v) =>
                                          s.toggleReminder(r.id, v),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline),
                                      onPressed: () => s.deleteReminder(r.id),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> showReminderForm(BuildContext context, {Reminder? existing}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (_) => ReminderForm(existing: existing),
  );
}

class ReminderForm extends StatefulWidget {
  final Reminder? existing;
  const ReminderForm({super.key, this.existing});

  @override
  State<ReminderForm> createState() => _ReminderFormState();
}

class _ReminderFormState extends State<ReminderForm> {
  final _key = GlobalKey<FormState>();
  late TimeOfDay _time;
  late TextEditingController _ml;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _time = e != null
        ? TimeOfDay(hour: e.hour, minute: e.minute)
        : const TimeOfDay(hour: 8, minute: 0);
    _ml = TextEditingController(text: (e?.ml ?? 200).toString());
  }

  @override
  void dispose() {
    _ml.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final t = await showTimePicker(context: context, initialTime: _time);
    if (t != null) setState(() => _time = t);
  }

  void _submit() {
    final s = context.read<AppState>();
    if (!_key.currentState!.validate()) return;
    final ml = int.parse(_ml.text.trim());
    final e = widget.existing;

    if (s.hasReminderAt(_time.hour, _time.minute, exceptId: e?.id)) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.t('duplicate'))));
      return;
    }
    if (e == null) {
      s.addReminder(_time.hour, _time.minute, ml);
    } else {
      s.updateReminder(e.id, _time.hour, _time.minute, ml);
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Form(
        key: _key,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.existing == null
                  ? s.t('add_reminder')
                  : s.t('edit_reminder'),
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _pick,
              icon: const Icon(Icons.access_time),
              label: Text(
                '${s.t('pick_time')}: ${hhmm(_time.hour, _time.minute)}',
                style: const TextStyle(fontSize: 18),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _ml,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: s.t('amount_ml'),
                border: const OutlineInputBorder(),
              ),
              validator: (v) {
                final n = int.tryParse((v ?? '').trim());
                if (n == null) return s.t('invalid');
                if (n < 10 || n > 5000) return '10 - 5000';
                return null;
              },
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: _submit, child: Text(s.t('save'))),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------
//  PAGE 3 : HISTORY  (weekly chart + list of drinks, CRUD)
// ---------------------------------------------------------------
class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  int _offset = 0; // 0 = this week, -1 = last week ...
  int _sel = DateTime.now().weekday - 1; // selected day index (Mon = 0)

  DateTime _monday(DateTime d) =>
      DateTime(d.year, d.month, d.day - (d.weekday - 1));

  Future<void> _pickDate(DateTime selDay) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: selDay.isAfter(now) ? now : selDay,
      firstDate: DateTime(2020),
      lastDate: now,
    );
    if (picked != null) {
      final diff = _monday(picked).difference(_monday(now)).inDays;
      setState(() {
        _offset = (diff / 7).round();
        _sel = picked.weekday - 1;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final m = _monday(DateTime.now());
    final start = DateTime(m.year, m.month, m.day + 7 * _offset);
    final days =
        List.generate(7, (i) => DateTime(start.year, start.month, start.day + i));
    final totals = days.map(s.totalOn).toList();

    int maxV = s.goal;
    for (final t in totals) {
      if (t > maxV) maxV = t;
    }
    maxV = ((maxV + 499) ~/ 500) * 500;

    final selDay = days[_sel];
    final entries = s.intakesOn(selDay);
    final end = days.last;
    final range =
        '${_months[start.month - 1]} ${start.day} - ${_months[end.month - 1]} ${end.day}, ${end.year}';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: context.panel,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const SizedBox(width: 48),
                  Flexible(
                    child: Text(s.t('hydration_history'),
                        textAlign: TextAlign.center,
                        style: kTitle.copyWith(fontSize: 28)),
                  ),
                  IconButton(
                    icon: const Icon(Icons.calendar_month, size: 30),
                    onPressed: () => _pickDate(selDay),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          color: Colors.white,
                          icon: const Icon(Icons.arrow_back_ios_new),
                          onPressed: () => setState(() => _offset--),
                        ),
                        Column(
                          children: [
                            Text(
                              _offset == 0 ? s.t('this_week') : s.t('week'),
                              style: kTitle.copyWith(
                                  color: Colors.white,
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold),
                            ),
                            Text(range,
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 12)),
                          ],
                        ),
                        IconButton(
                          color: Colors.white,
                          icon: const Icon(Icons.arrow_forward_ios),
                          onPressed:
                              _offset >= 0 ? null : () => setState(() => _offset++),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
                      decoration: BoxDecoration(
                        color: context.card,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        children: [
                          Text(s.t('ml_consumed'),
                              style: kTitle.copyWith(fontSize: 26)),
                          const SizedBox(height: 12),
                          _chart(context, s, days, totals, maxV),
                          const SizedBox(height: 6),
                          Text(
                            '${s.t('goal')}: ${fmt(s.goal)} ml  (- - -)',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          '${s.dayNames[_sel]}, ${_months[selDay.month - 1]} ${selDay.day} · '
          '${s.t('total')}: ${fmt(totals[_sel])} ml',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => showIntakeForm(context, day: selDay),
          icon: const Icon(Icons.add),
          label: Text(s.t('add_drink')),
        ),
        const SizedBox(height: 8),
        if (entries.isEmpty)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Center(child: Text(s.t('no_entries'))),
          )
        else
          ...entries.map(
            (e) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: context.panel,
                borderRadius: BorderRadius.circular(16),
              ),
              child: ListTile(
                leading: const Icon(Icons.water_drop, color: kBlue),
                title: Text('${fmt(e.ml)} ml',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(hhmm(e.time.hour, e.time.minute)),
                onTap: () => showIntakeForm(context, existing: e),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => s.deleteIntake(e.id),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _chart(BuildContext context, AppState s, List<DateTime> days,
      List<int> totals, int maxV) {
    const labelH = 22.0;
    const chartH = 200.0;
    return LayoutBuilder(
      builder: (context, c) {
        return SizedBox(
          height: chartH + labelH,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                bottom: labelH + chartH * (s.goal / maxV) - 1,
                child: CustomPaint(
                  size: Size(c.maxWidth, 2),
                  painter: DashedLinePainter(context.ink),
                ),
              ),
              Positioned.fill(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: List.generate(7, (i) {
                    final selected = i == _sel;
                    return Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => setState(() => _sel = i),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 400),
                              height: chartH * totals[i] / maxV,
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              decoration: BoxDecoration(
                                color: selected
                                    ? kBlue
                                    : const Color(0xFF757575),
                                borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(6)),
                              ),
                            ),
                            SizedBox(
                              height: labelH,
                              child: Center(
                                child: Text(
                                  s.dayNames[i],
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: selected
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class DashedLinePainter extends CustomPainter {
  final Color color;
  DashedLinePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 2;
    double x = 0;
    while (x < size.width) {
      canvas.drawLine(Offset(x, 1), Offset(x + 6, 1), p);
      x += 10;
    }
  }

  @override
  bool shouldRepaint(covariant DashedLinePainter old) => old.color != color;
}

// ---------------------------------------------------------------
//  PAGE 4 : SETTINGS (+ sub pages, navigation with Navigator.push)
// ---------------------------------------------------------------
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();

    Widget item(IconData icon, String key, Widget page) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Pill(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          onTap: () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => page)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon),
              const SizedBox(width: 10),
              Text(s.t(key), style: const TextStyle(fontSize: 24)),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.circular(36),
        ),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.panel,
            borderRadius: BorderRadius.circular(26),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                decoration: BoxDecoration(
                  color: context.card,
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Text(s.t('settings'), style: kTitle),
              ),
              const SizedBox(height: 20),
              item(Icons.person_outline, 'account', const AccountPage()),
              item(Icons.palette_outlined, 'appearance',
                  const AppearancePage()),
              item(Icons.language, 'language', const LanguagePage()),
            ],
          ),
        ),
      ),
    );
  }
}

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  final _key = GlobalKey<FormState>();
  late final TextEditingController _name;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: context.read<AppState>().userName);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text(s.t('account'))),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _key,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _name,
                decoration: InputDecoration(
                  labelText: s.t('name'),
                  prefixIcon: const Icon(Icons.person),
                  border: const OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().length < 2)
                    ? s.t('name_required')
                    : null,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  if (!_key.currentState!.validate()) return;
                  s.setName(_name.text.trim());
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(s.t('saved'))));
                },
                child: Text(s.t('save')),
              ),
              const SizedBox(height: 32),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                icon: const Icon(Icons.delete_forever),
                label: Text(s.t('reset_data')),
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      content: Text(s.t('reset_confirm')),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: Text(s.t('cancel'))),
                        FilledButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: Text(s.t('delete'))),
                      ],
                    ),
                  );
                  if (ok == true) s.resetAll();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AppearancePage extends StatelessWidget {
  const AppearancePage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text(s.t('appearance'))),
      body: ListView(
        children: [
          SwitchListTile(
            secondary: const Icon(Icons.dark_mode),
            title: Text(s.t('dark_mode')),
            value: s.dark,
            onChanged: s.setDark,
          ),
        ],
      ),
    );
  }
}

class LanguagePage extends StatelessWidget {
  const LanguagePage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    Widget tile(String code, String label) => ListTile(
          title: Text(label),
          trailing: s.lang == code
              ? const Icon(Icons.check_circle, color: kBlue)
              : const Icon(Icons.circle_outlined),
          onTap: () => s.setLang(code),
        );
    return Scaffold(
      appBar: AppBar(title: Text(s.t('language'))),
      body: ListView(
        children: [
          tile('en', s.t('english')),
          tile('id', s.t('indonesian')),
        ],
      ),
    );
  }
}