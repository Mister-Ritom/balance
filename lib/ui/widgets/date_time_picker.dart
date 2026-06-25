import 'package:balance/ui/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';

class DatePickerCard extends StatelessWidget {
  const DatePickerCard({
    super.key,
    required this.selectedDate,
    required this.onDateSelected,
    required this.iconColor,
  });

  final DateTime selectedDate;
  final ValueChanged<DateTime> onDateSelected;
  final Color iconColor;

  Future<void> _pickDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && picked != selectedDate) {
      onDateSelected(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _InteractiveSmallInfoCard(
      label: 'Date',
      icon: Symbols.calendar_today,
      iconColor: iconColor,
      value: DateFormat('MMM dd, yyyy').format(selectedDate),
      onTap: () => _pickDate(context),
    );
  }
}

class TimePickerCard extends StatelessWidget {
  const TimePickerCard({
    super.key,
    required this.selectedTime,
    required this.onTimeSelected,
    required this.iconColor,
  });

  final TimeOfDay selectedTime;
  final ValueChanged<TimeOfDay> onTimeSelected;
  final Color iconColor;

  Future<void> _pickTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: selectedTime,
    );
    if (picked != null && picked != selectedTime) {
      onTimeSelected(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final dt = DateTime(
      now.year,
      now.month,
      now.day,
      selectedTime.hour,
      selectedTime.minute,
    );

    return _InteractiveSmallInfoCard(
      label: 'Time',
      icon: Symbols.schedule,
      iconColor: iconColor,
      value: DateFormat('hh:mm a').format(dt),
      onTap: () => _pickTime(context),
    );
  }
}

/// Exact replica of your _SmallInfoCard but with an InkWell wrapper.
class _InteractiveSmallInfoCard extends StatelessWidget {
  const _InteractiveSmallInfoCard({
    required this.label,
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color iconColor;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color:
                AppTheme.surfaceContainerLowest, // Preserved your theme token
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label.toUpperCase(),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontSize: 10,
                  letterSpacing: 1.6,
                  color: Colors.grey.shade400,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(icon, size: 16, color: iconColor), // Strict icon size
                  const SizedBox(width: 8),
                  Text(
                    value,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
