import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cally/core/theme/theme_controller.dart';
import 'package:cally/features/calendar/presentation/widgets/samsung_time_wheel_picker.dart';

/// Modal Time Picker 24 Jam khusus ala Samsung One UI
/// Menggunakan roller wheel 00 - 23 dan 00 - 55 tanpa AM/PM
class Samsung24HourPickerSheet extends StatefulWidget {
  final String title;
  final TimeOfDay initialTime;
  final ValueChanged<TimeOfDay> onTimeConfirmed;

  const Samsung24HourPickerSheet({
    super.key,
    required this.title,
    required this.initialTime,
    required this.onTimeConfirmed,
  });

  @override
  State<Samsung24HourPickerSheet> createState() =>
      _Samsung24HourPickerSheetState();
}

class _Samsung24HourPickerSheetState extends State<Samsung24HourPickerSheet> {
  late TimeOfDay _tempTime;

  @override
  void initState() {
    super.initState();
    _tempTime = widget.initialTime;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = ThemeController.instance.isDarkMode;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E2433) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag Handle bar khas Samsung One UI
          Center(
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: isDark ? Colors.white24 : Colors.black12,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Header Title & Waktu Terpilih (Format 24 Jam)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                widget.title,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF3B82F6).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${_tempTime.hour.toString().padLeft(2, '0')}:${_tempTime.minute.toString().padLeft(2, '0')}',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF3B82F6),
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Wheel Time Picker (Murni 24 Jam)
          SamsungTimeWheelPicker(
            initialHour: _tempTime.hour,
            initialMinute: _tempTime.minute,
            onChanged: (newTime) {
              setState(() => _tempTime = newTime);
            },
          ),

          const SizedBox(height: 24),

          // Tombol Batal & Simpan
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: TextButton(
                    style: TextButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      backgroundColor: isDark
                          ? Colors.white.withValues(alpha: 0.06)
                          : const Color(0xFFF1F5F9),
                    ),
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      'Batal',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      backgroundColor: const Color(0xFF3B82F6),
                      elevation: 0,
                    ),
                    onPressed: () {
                      widget.onTimeConfirmed(_tempTime);
                      Navigator.pop(context);
                    },
                    child: Text(
                      'Terapkan',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
