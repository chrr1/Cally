import 'package:home_widget/home_widget.dart';
import '../models/calendar_event_model.dart';

/// Service untuk mensinkronisasikan daftar pengingat / acara dari Flutter
/// ke Android Home Screen AppWidget (Alexastant Reminder Widget).
class ReminderWidgetSyncService {
  static const String _widgetProviderName = 'ReminderWidgetProvider';

  /// Sync list acara / pengingat ke Home Screen Widget
  static Future<void> syncReminders({
    required List<CalendarEventItem> events,
    String headerTitle = 'Semua pengingat  ▼',
  }) async {
    try {
      await HomeWidget.saveWidgetData<String>('header_title', headerTitle);

      // Sinkronisasikan hingga 5 item teratas ke widget
      for (int i = 0; i < 5; i++) {
        final slotIndex = i + 1;
        if (i < events.length) {
          final event = events[i];
          final subText = '${_formatDay(event.date)}, ${event.time}';

          await HomeWidget.saveWidgetData<String>('item_${slotIndex}_title', event.title);
          await HomeWidget.saveWidgetData<String>('item_${slotIndex}_sub', subText);
          await HomeWidget.saveWidgetData<bool>('item_${slotIndex}_done', event.isCompleted);
        } else {
          // Clear / set default jika tidak ada event
          await HomeWidget.saveWidgetData<String>('item_${slotIndex}_title', '');
          await HomeWidget.saveWidgetData<String>('item_${slotIndex}_sub', '');
          await HomeWidget.saveWidgetData<bool>('item_${slotIndex}_done', false);
        }
      }

      // Picu pembaruan tampilan native widget Android
      await HomeWidget.updateWidget(
        name: _widgetProviderName,
        androidName: _widgetProviderName,
      );
    } catch (e) {
      // Gracefully handle jika widget belum terpasang di launcher
    }
  }

  static String _formatDay(DateTime date) {
    const days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
    final dayName = days[(date.weekday - 1) % 7];
    final monthName = months[(date.month - 1) % 12];
    return '$dayName, ${date.day} $monthName';
  }
}
