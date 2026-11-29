import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cally/core/theme/theme_controller.dart';
import 'package:cally/features/calendar/domain/models/calendar_event_model.dart';
import 'package:cally/features/calendar/domain/repositories/calendar_repository.dart';
import 'package:cally/features/calendar/presentation/widgets/samsung_month_grid.dart';
import 'package:cally/features/calendar/presentation/widgets/day_agenda_bottom_sheet.dart';
import 'package:cally/features/calendar/presentation/widgets/calendar_add_action_sheet.dart';
import 'package:cally/features/calendar/presentation/screens/samsung_reminder_form_screen.dart';
import 'package:cally/features/calendar/presentation/screens/reminder_alarm_screen.dart';
import 'package:cally/features/calendar/domain/services/reminder_widget_sync_service.dart';
import 'package:cally/core/services/notification_service.dart';

// Re-export model & data untuk kompatibilitas
export 'package:cally/features/calendar/domain/models/calendar_event_model.dart';
export 'package:cally/features/calendar/domain/calendar_samsung_data.dart';

const _monthNamesShort = [
  'JAN', 'FEB', 'MAR', 'APR', 'MEI', 'JUN',
  'JUL', 'AGU', 'SEP', 'OKT', 'NOV', 'DES'
];
const _monthNamesLong = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
];

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _themeController;
  late final Animation<double> _themeAnim;

  final CalendarRepository _calendarRepository = CalendarRepositoryImpl();

  // Tanggal saat ini dinamis
  late DateTime _currentMonth;
  late int _selectedDay;

  // Data event kalender yang terpetakan per tanggal (hari -> list event)
  Map<int, List<CalendarEventItem>> _events = {};

  // Sinkronisasi tugas perkuliahan jatuh tempo
  final List<Map<String, dynamic>> _dueTasks = [];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _currentMonth = DateTime(now.year, now.month, 1);
    _selectedDay = now.day;

    _loadEventsFromDatabase();

    _themeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
      value: ThemeController.instance.isDarkMode ? 0.0 : 1.0,
    );
    _themeAnim = CurvedAnimation(
      parent: _themeController,
      curve: Curves.easeInOutCubic,
    );
    ThemeController.instance.addListener(_onThemeChanged);
  }

  /// Mengambil data event dari Supabase berdasarkan bulan yang sedang dilihat
  Future<void> _loadEventsFromDatabase() async {
    final result = await _calendarRepository.getEvents(
      year: _currentMonth.year,
      month: _currentMonth.month,
    );

    if (!mounted) return;

    result.when(
      success: (eventList) {
        final Map<int, List<CalendarEventItem>> mapped = {};
        for (final ev in eventList) {
          final day = ev.date.day;
          mapped.putIfAbsent(day, () => []).add(ev);
          if (!ev.isCompleted) {
            NotificationService.instance.scheduleReminder(ev);
          }
        }
        setState(() {
          _events = mapped;
        });
        _syncWidget();
      },
      failure: (msg, code) {
        debugPrint('Gagal memuat event kalender: $msg');
      },
    );
  }

  @override
  void dispose() {
    ThemeController.instance.removeListener(_onThemeChanged);
    _themeController.dispose();
    super.dispose();
  }

  void _onThemeChanged() {
    if (!mounted) return;
    if (ThemeController.instance.isDarkMode) {
      _themeController.reverse();
    } else {
      _themeController.forward();
    }
  }

  // ─── Buka Agenda Hari Terpilih di atas Navbar (useRootNavigator: true) ─────
  void _showDayAgendaSheet() {
    final currentEvents = _events[_selectedDay] ?? [];
    final todayTasks = _dueTasks.where((t) => t['dueDay'] == _selectedDay).toList();

    showModalBottomSheet(
      context: context,
      useRootNavigator: true, // PENTING: Muncul di atas bottom navigation bar
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheetState) => DayAgendaBottomSheet(
          selectedDay: _selectedDay,
          monthName: _monthNamesLong[_currentMonth.month - 1],
          year: _currentMonth.year,
          events: currentEvents,
          dueTasks: todayTasks,
          onAddEvent: _openAddOptionSheet,
          onToggleTaskDone: (task) {
            setState(() {
              task['isDone'] = !(task['isDone'] as bool);
            });
            setSheetState(() {});
          },
          onEventTap: (event) {
            _openReminderAlarmPreview(event, setSheetState);
          },
        ),
      ),
    );
  }

  void _openReminderAlarmPreview(CalendarEventItem event, StateSetter setSheetState) {
    final messenger = ScaffoldMessenger.of(context);

    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        builder: (_) => ReminderAlarmScreen(
          title: event.title,
          time: event.time,
          alertMode: event.alertMode,
          onComplete: () async {
            final updated = event.copyWith(isCompleted: true);
            await _calendarRepository.updateEvent(updated);
            await NotificationService.instance.cancelReminder(event.id);

            if (!mounted) return;
            setState(() {
              final list = _events[_selectedDay];
              if (list != null) {
                final idx = list.indexWhere((e) => e.id == event.id);
                if (idx != -1) {
                  final newList = List<CalendarEventItem>.from(list);
                  newList[idx] = updated;
                  _events[_selectedDay] = newList;
                }
              }
            });
            _syncWidget();
            setSheetState(() {});
          },
          onDelete: () async {
            await _calendarRepository.deleteEvent(event.id);
            await NotificationService.instance.cancelReminder(event.id);
            if (!mounted) return;
            setState(() {
              _events[_selectedDay]?.removeWhere((e) => e.id == event.id);
            });
            _syncWidget();
            setSheetState(() {});
            messenger.showSnackBar(
              const SnackBar(
                content: Text('Pengingat berhasil dihapus ✓'),
                backgroundColor: Color(0xFF10B981),
                duration: Duration(seconds: 2),
              ),
            );
          },
          onDismiss: () {
            // Dismiss
          },
          onSnooze: (minutes) {
            messenger.showSnackBar(
              SnackBar(
                content: Text('Pengingat ditunda $minutes menit'),
                behavior: SnackBarBehavior.floating,
                duration: const Duration(seconds: 2),
              ),
            );
          },
        ),
      ),
    );
  }

  void _syncWidget() {
    final allEvents = _events.values.expand((list) => list).toList();
    ReminderWidgetSyncService.syncReminders(events: allEvents);
  }

  // ─── Modal Pilihan Tambah: Pengingat vs Jadwal Acara ─────────────
  void _openAddOptionSheet() {
    showModalBottomSheet(
      context: context,
      useRootNavigator: true, // Muncul di atas navbar
      backgroundColor: Colors.transparent,
      builder: (ctx) => CalendarAddActionSheet(
        selectedDay: _selectedDay,
        monthName: _monthNamesShort[_currentMonth.month - 1],
        onOptionSelected: (option) {
          switch (option) {
            case CalendarAddOption.reminder:
              _openAddReminderScreen();
              break;
            case CalendarAddOption.scheduleEvent:
              _openAddReminderScreen(); // Form acara & waktu
              break;
          }
        },
      ),
    );
  }

  // ─── Form 1: Pengingat Baru (Samsung One UI) ──────────────────────────────
  void _openAddReminderScreen() {
    final messenger = ScaffoldMessenger.of(context);

    Navigator.of(context, rootNavigator: true).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 320),
        pageBuilder: (routeCtx, anim, secondaryAnim) => SamsungReminderFormScreen(
          initialDate: DateTime(_currentMonth.year, _currentMonth.month, _selectedDay),
          onSave: (newEvent) async {
            // 1. Simpan langsung ke Supabase
            final result = await _calendarRepository.createEvent(newEvent);

            if (!mounted) return;

            result.when(
              success: (savedEvent) {
                setState(() {
                  final day = savedEvent.date.day;
                  if (_events[day] != null) {
                    _events[day]!.insert(0, savedEvent);
                  } else {
                    _events[day] = [savedEvent];
                  }
                });
                messenger.showSnackBar(
                  SnackBar(
                    content: Text('Pengingat "${savedEvent.title}" disimpan ke database ✓'),
                    backgroundColor: const Color(0xFF10B981),
                    duration: const Duration(seconds: 2),
                  ),
                );
                _syncWidget();
                NotificationService.instance.scheduleReminder(savedEvent);
              },
              failure: (msg, code) {
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(msg),
                    backgroundColor: const Color(0xFFEF4444),
                  ),
                );
              },
            );
          },
        ),
        transitionsBuilder: (context, anim, secondaryAnim, child) {
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.08),
              end: Offset.zero,
            ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
            child: FadeTransition(opacity: anim, child: child),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _themeAnim,
      builder: (context, _) {
        final t = _themeAnim.value;
        final isDark = t < 0.5;

        final currentEvents = _events[_selectedDay] ?? [];

        return Scaffold(
          backgroundColor: isDark ? const Color(0xFF000000) : const Color(0xFFF8FAFC),
          body: SafeArea(
            bottom: true,
            child: Column(
              children: [
                // ─── Top Bar: Bulan (OKT/NOV...), Navigasi Bulan, Search, Hari Ini ──
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                  child: Row(
                    children: [
                      // Tombol Navigasi Bulan Sebelumnya
                      IconButton(
                        icon: const Icon(Icons.chevron_left_rounded, size: 28),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        color: isDark ? Colors.white70 : const Color(0xFF0F172A),
                        onPressed: () {
                          setState(() {
                            _currentMonth = DateTime(_currentMonth.year, _currentMonth.month - 1, 1);
                          });
                          _loadEventsFromDatabase();
                        },
                      ),
                      const SizedBox(width: 8),

                      // Bulan Kapital Tegas Dinamis + Tahun
                      Text(
                        '${_monthNamesShort[_currentMonth.month - 1]} ${_currentMonth.year}',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                          color: isDark ? Colors.white : const Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(width: 8),

                      // Tombol Navigasi Bulan Berikutnya
                      IconButton(
                        icon: const Icon(Icons.chevron_right_rounded, size: 28),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        color: isDark ? Colors.white70 : const Color(0xFF0F172A),
                        onPressed: () {
                          setState(() {
                            _currentMonth = DateTime(_currentMonth.year, _currentMonth.month + 1, 1);
                          });
                          _loadEventsFromDatabase();
                        },
                      ),

                      const Spacer(),

                      // Tombol Toggle Dark / Light Mode
                      IconButton(
                        icon: Icon(
                          isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                          size: 22,
                        ),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        tooltip: isDark ? 'Mode Terang' : 'Mode Gelap',
                        color: isDark ? const Color(0xFFFBBF24) : const Color(0xFF475569),
                        onPressed: () {
                          ThemeController.instance.toggleTheme();
                        },
                      ),
                      const SizedBox(width: 14),

                      // Tombol Cepat Tes Notifikasi
                      IconButton(
                        icon: const Icon(Icons.notifications_active_outlined, size: 22),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        tooltip: 'Tes Notifikasi Langsung',
                        color: isDark ? const Color(0xFF60A5FA) : const Color(0xFF2563EB),
                        onPressed: () async {
                          final messenger = ScaffoldMessenger.of(context);
                          await NotificationService.instance.showImmediateNotification(
                            title: 'Tes Alarm Cally 🔔',
                            body: 'Layanan notifikasi & alarm aktif dengan normal!',
                          );
                          if (!mounted) return;
                          messenger.showSnackBar(
                            const SnackBar(
                              content: Text('Notifikasi tes dikirim! Cek bilah status HP Anda.'),
                              behavior: SnackBarBehavior.floating,
                              duration: Duration(seconds: 2),
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: 14),

                      // Search Icon
                      Icon(
                        Icons.search_rounded,
                        size: 24,
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                      ),
                      const SizedBox(width: 14),

                      // Shortcut Icon Tanggal Hari Ini Khas Samsung
                      GestureDetector(
                        onTap: () {
                          final now = DateTime.now();
                          setState(() {
                            _currentMonth = DateTime(now.year, now.month, 1);
                            _selectedDay = now.day;
                          });
                          _loadEventsFromDatabase();
                          _showDayAgendaSheet();
                        },
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: isDark ? Colors.white70 : const Color(0xFF0F172A),
                              width: 1.6,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              '${DateTime.now().day}',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: isDark ? Colors.white : const Color(0xFF0F172A),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // ─── Grid Kalender Bulanan Samsung (Full Viewport) ───────────
                Expanded(
                  child: SamsungMonthGrid(
                    currentMonth: _currentMonth,
                    selectedDay: _selectedDay,
                    events: _events,
                    isDark: isDark,
                    onDaySelected: (day) {
                      final isSameDay = _selectedDay == day;
                      setState(() => _selectedDay = day);

                      // Ketuk tanggal -> langsung perbarui dan jika diketuk lagi atau ada event, buka agenda sheet
                      if (isSameDay || (_events[day]?.isNotEmpty ?? false)) {
                        _showDayAgendaSheet();
                      }
                    },
                  ),
                ),

                // ─── Bottom Bar Samsung One UI ───────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
                  child: Row(
                    children: [
                      // Kapsul Input Lonjong Khas Samsung
                      Expanded(
                        child: GestureDetector(
                          onTap: () {
                            if (currentEvents.isNotEmpty) {
                              _showDayAgendaSheet();
                            } else {
                              _openAddOptionSheet();
                            }
                          },
                          child: Container(
                            height: 52,
                            padding: const EdgeInsets.symmetric(horizontal: 18),
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF000000) : const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(26),
                              border: Border.all(
                                color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
                                width: 1.2,
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Tmbh acr pd $_selectedDay ${_monthNamesShort[_currentMonth.month - 1]}',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w500,
                                      color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                                    ),
                                  ),
                                ),
                                if (currentEvents.isNotEmpty)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF3B82F6).withValues(alpha: 0.18),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          '${currentEvents.length} Acara',
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: const Color(0xFF3B82F6),
                                          ),
                                        ),
                                        const SizedBox(width: 3),
                                        const Icon(
                                          Icons.keyboard_arrow_up_rounded,
                                          size: 14,
                                          color: Color(0xFF3B82F6),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(width: 12),

                      // Tombol Bulat Putih Besar (+) Sesuai Gambar 3
                      GestureDetector(
                        onTap: _openAddOptionSheet,
                        child: Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.24),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.add_rounded,
                              size: 32,
                              color: Color(0xFF000000), // Plus hitam tebal khas Samsung
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
