import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/network/api_result.dart';
import '../models/calendar_event_model.dart';

abstract class CalendarRepository {
  Future<ApiResult<List<CalendarEventItem>>> getEvents({int? year, int? month});
  Future<ApiResult<CalendarEventItem>> createEvent(CalendarEventItem event);
  Future<ApiResult<CalendarEventItem>> updateEvent(CalendarEventItem event);
  Future<ApiResult<bool>> deleteEvent(String id);
}

/// Implementasi penyimpanan lokal 100% offline menggunakan SharedPreferences + JSON
class CalendarRepositoryImpl implements CalendarRepository {
  static const String _storageKey = 'cally_calendar_events_v1';

  Future<List<CalendarEventItem>> _readAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) return [];

    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((item) => CalendarEventItem.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> _writeAll(List<CalendarEventItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(items.map((e) => e.toJson()).toList());
    await prefs.setString(_storageKey, encoded);
  }

  @override
  Future<ApiResult<List<CalendarEventItem>>> getEvents({int? year, int? month}) async {
    try {
      final all = await _readAll();
      final filtered = (year != null && month != null)
          ? all.where((e) => e.date.year == year && e.date.month == month).toList()
          : all;

      filtered.sort((a, b) {
        final dateCmp = a.date.compareTo(b.date);
        if (dateCmp != 0) return dateCmp;
        return a.time.compareTo(b.time);
      });

      return ApiResult.success(filtered);
    } catch (e) {
      debugPrint('Error reading local calendar events: $e');
      return ApiResult.failure('Gagal memuat pengingat lokal: $e');
    }
  }

  @override
  Future<ApiResult<CalendarEventItem>> createEvent(CalendarEventItem event) async {
    try {
      final all = await _readAll();
      final savedEvent = event.id.isEmpty
          ? event.copyWith(id: 'cally_${DateTime.now().microsecondsSinceEpoch}')
          : event;

      all.add(savedEvent);
      await _writeAll(all);
      return ApiResult.success(savedEvent);
    } catch (e) {
      debugPrint('Error creating local calendar event: $e');
      return ApiResult.failure('Gagal menyimpan pengingat: $e');
    }
  }

  @override
  Future<ApiResult<CalendarEventItem>> updateEvent(CalendarEventItem event) async {
    try {
      final all = await _readAll();
      final index = all.indexWhere((e) => e.id == event.id);
      if (index != -1) {
        all[index] = event;
        await _writeAll(all);
      }
      return ApiResult.success(event);
    } catch (e) {
      debugPrint('Error updating local calendar event: $e');
      return ApiResult.failure('Gagal memperbarui pengingat: $e');
    }
  }

  @override
  Future<ApiResult<bool>> deleteEvent(String id) async {
    try {
      final all = await _readAll();
      all.removeWhere((e) => e.id == id);
      await _writeAll(all);
      return const ApiResult.success(true);
    } catch (e) {
      debugPrint('Error deleting local calendar event: $e');
      return ApiResult.failure('Gagal menghapus pengingat: $e');
    }
  }
}
