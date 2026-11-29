import 'package:flutter/material.dart';

enum CalendarViewMode { month, week }

/// Model Kategori Acara/Pengingat ala Samsung One UI
class CalendarCategoryItem {
  final String id;
  final String name;
  final Color color;
  final IconData icon;
  final int count;

  const CalendarCategoryItem({
    required this.id,
    required this.name,
    required this.color,
    this.icon = Icons.notifications_rounded,
    this.count = 0,
  });

  CalendarCategoryItem copyWith({
    String? id,
    String? name,
    Color? color,
    IconData? icon,
    int? count,
  }) {
    return CalendarCategoryItem(
      id: id ?? this.id,
      name: name ?? this.name,
      color: color ?? this.color,
      icon: icon ?? this.icon,
      count: count ?? this.count,
    );
  }

  factory CalendarCategoryItem.fromJson(Map<String, dynamic> json) {
    return CalendarCategoryItem(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      color: Color(json['color'] as int? ?? 0xFF3B82F6),
      count: json['count'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'color': color.toARGB32(),
      'count': count,
    };
  }
}

/// Model Acara / Agenda / Pengingat ala Samsung One UI
class CalendarEventItem {
  final String id;
  final String title;
  final DateTime date;
  final String time;
  final String duration;
  final String location;
  final Color color;
  final String category;
  final bool isCompleted;
  final bool isAllDay;
  final String repeatRule;
  final String reminderLevel;
  final String alertMode; // 'Hening', 'Berbunyi', 'Bergetar'

  CalendarEventItem({
    required this.id,
    required this.title,
    DateTime? date,
    required this.time,
    this.duration = '1 jam',
    this.location = '',
    required this.color,
    required this.category,
    this.isCompleted = false,
    this.isAllDay = false,
    this.repeatRule = 'Jangan ulangi',
    this.reminderLevel = 'Sedang',
    this.alertMode = 'Hening',
  }) : date = date ?? DateTime.now();

  CalendarEventItem copyWith({
    String? id,
    String? title,
    DateTime? date,
    String? time,
    String? duration,
    String? location,
    Color? color,
    String? category,
    bool? isCompleted,
    bool? isAllDay,
    String? repeatRule,
    String? reminderLevel,
    String? alertMode,
  }) {
    return CalendarEventItem(
      id: id ?? this.id,
      title: title ?? this.title,
      date: date ?? this.date,
      time: time ?? this.time,
      duration: duration ?? this.duration,
      location: location ?? this.location,
      color: color ?? this.color,
      category: category ?? this.category,
      isCompleted: isCompleted ?? this.isCompleted,
      isAllDay: isAllDay ?? this.isAllDay,
      repeatRule: repeatRule ?? this.repeatRule,
      reminderLevel: reminderLevel ?? this.reminderLevel,
      alertMode: alertMode ?? this.alertMode,
    );
  }

  static const List<Color> _categoryPalette = [
    Color(0xFF8B5CF6), // Ungu / Lavender (Pengingat saya)
    Color(0xFFF59E0B), // Kuning / Amber (TUGAS)
    Color(0xFFEF4444), // Coral Red (Kategori 2 / Deadline)
    Color(0xFFA855F7), // Magenta / Violet (Gereja)
    Color(0xFF06B6D4), // Cyan (HIMA)
    Color(0xFF84CC16), // Lime Green (UAS / UTS)
    Color(0xFF3B82F6), // Biru (Webinar)
    Color(0xFFEC4899), // Pink
    Color(0xFF10B981), // Emerald Green
    Color(0xFFF97316), // Oranye
    Color(0xFF0284C7), // Sky Blue (BU)
    Color(0xFFC084FC), // Lilac
  ];

  /// Menentukan warna badge kalender secara akurat berdasarkan kategori
  static Color resolveColor(String category, [dynamic rawColor]) {
    if (rawColor != null) {
      if (rawColor is int && rawColor != 0) return Color(rawColor);
      if (rawColor is String && rawColor.isNotEmpty) {
        final hex = rawColor.replaceFirst('#', '').trim();
        if (hex.length == 6) {
          final parsed = int.tryParse('0xFF$hex');
          if (parsed != null) return Color(parsed);
        } else if (hex.length == 8) {
          final parsed = int.tryParse('0x$hex');
          if (parsed != null) return Color(parsed);
        }
      }
    }

    final catTrimmed = category.trim();
    if (catTrimmed.isEmpty) {
      return const Color(0xFF8B5CF6);
    }

    final catLower = catTrimmed.toLowerCase();

    // 1. Kategori default khas Samsung One UI di Alexastant
    switch (catLower) {
      case 'pengingat saya':
      case 'pengingat':
      case 'umum':
        return const Color(0xFF8B5CF6); // Ungu / Lavender
      case 'tugas':
        return const Color(0xFFF59E0B); // Amber / Kuning
      case 'kategori 2':
        return const Color(0xFFEF4444); // Coral Red
      case 'gereja':
        return const Color(0xFFA855F7); // Magenta
      case 'hima':
        return const Color(0xFF06B6D4); // Cyan
      case 'uas':
      case 'uts':
      case 'ujian':
        return const Color(0xFF84CC16); // Lime Green
      case 'webinar':
        return const Color(0xFF3B82F6); // Blue
      case 'safevol':
        return const Color(0xFF84CC16); // Lime Green
      case 'safevolution fns':
        return const Color(0xFFC084FC); // Soft Purple
      case 'bu':
        return const Color(0xFF0284C7); // Sky Blue
      case 'kategori 1':
        return const Color(0xFF38BDF8); // Cyan Light
    }

    // 2. Heuristik kata kunci umum perkuliahan & aktivitas
    if (catLower.contains('tugas') || catLower.contains('laprak') || catLower.contains('pr') || catLower.contains('kuis') || catLower.contains('makalah')) {
      return const Color(0xFFF59E0B); // Amber / Kuning
    }
    if (catLower.contains('ujian') || catLower.contains('uts') || catLower.contains('uas') || catLower.contains('akademik') || catLower.contains('krs')) {
      return const Color(0xFF84CC16); // Lime Green
    }
    if (catLower.contains('rapat') || catLower.contains('hima') || catLower.contains('organisasi') || catLower.contains('kepanitiaan') || catLower.contains('bema') || catLower.contains('bem')) {
      return const Color(0xFF06B6D4); // Cyan
    }
    if (catLower.contains('kuliah') || catLower.contains('kelas') || catLower.contains('praktikum') || catLower.contains('lab') || catLower.contains('matkul')) {
      return const Color(0xFFA78BFA); // Lavender
    }
    if (catLower.contains('penting') || catLower.contains('deadline') || catLower.contains('urgent') || catLower.contains('darurat')) {
      return const Color(0xFFEF4444); // Red
    }
    if (catLower.contains('webinar') || catLower.contains('seminar') || catLower.contains('workshop') || catLower.contains('pelatihan')) {
      return const Color(0xFF3B82F6); // Blue
    }
    if (catLower.contains('gereja') || catLower.contains('ibadah') || catLower.contains('doa') || catLower.contains('misa')) {
      return const Color(0xFFA855F7); // Magenta
    }

    // 3. Hash deterministik konsisten untuk kategori kustom lainnya
    final hash = catLower.codeUnits.fold(0, (acc, val) => acc + val);
    return _categoryPalette[hash % _categoryPalette.length];
  }

  factory CalendarEventItem.fromJson(Map<String, dynamic> json) {
    DateTime parsedDate;
    if (json['date'] != null) {
      parsedDate = DateTime.tryParse(json['date'] as String) ?? DateTime.now();
    } else {
      parsedDate = DateTime.now();
    }

    final cat = (json['category'] as String?) ?? 'Umum';

    return CalendarEventItem(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      date: parsedDate,
      time: json['time'] as String? ?? '',
      duration: json['duration'] as String? ?? '1 jam',
      location: json['location'] as String? ?? '',
      color: resolveColor(cat, json['color']),
      category: cat,
      isCompleted: (json['is_completed'] ?? json['isCompleted']) as bool? ?? false,
      isAllDay: (json['is_all_day'] ?? json['isAllDay']) as bool? ?? false,
      repeatRule: (json['repeat_rule'] ?? json['repeatRule']) as String? ?? 'Jangan ulangi',
      reminderLevel: (json['reminder_level'] ?? json['reminderLevel']) as String? ?? 'Sedang',
      alertMode: (json['alert_mode'] ?? json['alertMode']) as String? ?? 'Hening',
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'title': title,
      'date': "${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}",
      'time': time,
      'duration': duration,
      'location': location,
      'color': color.toARGB32(),
      'category': category,
      'reminder_level': reminderLevel,
      'alert_mode': alertMode,
      'is_completed': isCompleted,
      'is_all_day': isAllDay,
      'repeat_rule': repeatRule,
    };
  }
}
