import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

class CustomDateRangePickerDialog extends StatefulWidget {
  final DateTimeRange initialDateRange;
  final DateTime firstDate;
  final DateTime lastDate;

  const CustomDateRangePickerDialog({
    super.key,
    required this.initialDateRange,
    required this.firstDate,
    required this.lastDate,
  });

  static Future<DateTimeRange?> show(
    BuildContext context, {
    required DateTimeRange initialDateRange,
    required DateTime firstDate,
    required DateTime lastDate,
  }) {
    return showDialog<DateTimeRange>(
      context: context,
      barrierDismissible: true,
      builder: (_) => CustomDateRangePickerDialog(
        initialDateRange: initialDateRange,
        firstDate: firstDate,
        lastDate: lastDate,
      ),
    );
  }

  @override
  State<CustomDateRangePickerDialog> createState() =>
      _CustomDateRangePickerDialogState();
}

enum _DatePreset {
  today('Today'),
  yesterday('Yesterday'),
  thisWeek('This week'),
  lastWeek('Last week'),
  thisMonth('This month'),
  lastMonth('Last month'),
  thisYear('This year'),
  lastYear('Last year'),
  allTime('All time');

  final String label;
  const _DatePreset(this.label);
}

class _CustomDateRangePickerDialogState
    extends State<CustomDateRangePickerDialog> {
  static final DateFormat _inputFmt = DateFormat('dd/MM/yyyy');
  static final DateFormat _monthYearFmt = DateFormat('MMMM yyyy');

  late final DateTime _firstDay;
  late final DateTime _lastDay;

  late DateTime _draftStart;
  DateTime? _draftEnd;
  late DateTime _visibleMonth;
  _DatePreset? _activePreset;

  late final TextEditingController _startController;
  late final TextEditingController _endController;

  @override
  void initState() {
    super.initState();
    _firstDay = _dateOnly(widget.firstDate);
    _lastDay = _dateOnly(widget.lastDate);
    _draftStart = _clampDate(_dateOnly(widget.initialDateRange.start));
    _draftEnd = _clampDate(_dateOnly(widget.initialDateRange.end));
    if (_draftEnd!.isBefore(_draftStart)) {
      _draftEnd = _draftStart;
    }

    // Set initial left/single month cleanly for both single-month and dual-month layouts
    final endMonth = DateTime(_draftEnd!.year, _draftEnd!.month, 1);
    final startMonth = DateTime(_draftStart.year, _draftStart.month, 1);
    _visibleMonth =
        (startMonth.year == endMonth.year && startMonth.month == endMonth.month)
        ? endMonth
        : startMonth;

    _startController = TextEditingController(
      text: _inputFmt.format(_draftStart),
    );
    _endController = TextEditingController(text: _inputFmt.format(_draftEnd!));
  }

  @override
  void dispose() {
    _startController.dispose();
    _endController.dispose();
    super.dispose();
  }

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  DateTime _clampDate(DateTime d) {
    if (d.isBefore(_firstDay)) return _firstDay;
    if (d.isAfter(_lastDay)) return _lastDay;
    return d;
  }

  void _syncTextFields() {
    _startController.text = _inputFmt.format(_draftStart);
    _endController.text = _inputFmt.format(_draftEnd ?? _draftStart);
  }

  void _onDateTextEdited({required bool isStart, required String value}) {
    final parsed = _tryParseInputDate(value.trim());
    if (parsed == null) return;
    final clamped = _clampDate(parsed);
    setState(() {
      _activePreset = null;
      if (isStart) {
        _draftStart = clamped;
        if (_draftEnd != null && _draftEnd!.isBefore(_draftStart)) {
          _draftEnd = _draftStart;
        }
        _visibleMonth = DateTime(_draftStart.year, _draftStart.month, 1);
      } else {
        final effectiveEnd = clamped;
        if (effectiveEnd.isBefore(_draftStart)) {
          _draftEnd = _draftStart;
          _draftStart = effectiveEnd;
        } else {
          _draftEnd = effectiveEnd;
        }
      }
    });
  }

  DateTime? _tryParseInputDate(String raw) {
    if (raw.length != 10) return null;
    try {
      final parts = raw.split('/');
      if (parts.length != 3) return null;
      final d = int.parse(parts[0]);
      final m = int.parse(parts[1]);
      final y = int.parse(parts[2]);
      if (y < 1900 || m < 1 || m > 12 || d < 1 || d > 31) return null;
      final candidate = DateTime(y, m, d);
      if (candidate.year == y && candidate.month == m && candidate.day == d) {
        return candidate;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  void _applyPreset(_DatePreset preset, {required bool isDual}) {
    final today = _lastDay;
    late DateTime start;
    late DateTime end;

    switch (preset) {
      case _DatePreset.today:
        start = today;
        end = today;
      case _DatePreset.yesterday:
        final y = today.subtract(const Duration(days: 1));
        start = _clampDate(y);
        end = _clampDate(y);
      case _DatePreset.thisWeek:
        final mondayOffset = today.weekday - DateTime.monday;
        start = _clampDate(today.subtract(Duration(days: mondayOffset)));
        end = today;
      case _DatePreset.lastWeek:
        final mondayThisWeek = today.subtract(
          Duration(days: today.weekday - DateTime.monday),
        );
        start = _clampDate(mondayThisWeek.subtract(const Duration(days: 7)));
        end = _clampDate(mondayThisWeek.subtract(const Duration(days: 1)));
      case _DatePreset.thisMonth:
        start = _clampDate(DateTime(today.year, today.month, 1));
        end = today;
      case _DatePreset.lastMonth:
        final firstOfLastMonth = DateTime(today.year, today.month - 1, 1);
        final lastOfLastMonth = DateTime(today.year, today.month, 0);
        start = _clampDate(firstOfLastMonth);
        end = _clampDate(lastOfLastMonth);
      case _DatePreset.thisYear:
        start = _clampDate(DateTime(today.year, 1, 1));
        end = today;
      case _DatePreset.lastYear:
        start = _clampDate(DateTime(today.year - 1, 1, 1));
        end = _clampDate(DateTime(today.year - 1, 12, 31));
      case _DatePreset.allTime:
        start = _firstDay;
        end = today;
    }

    setState(() {
      _activePreset = preset;
      _draftStart = start;
      _draftEnd = end;
      final endMonth = DateTime(end.year, end.month, 1);
      final startMonth = DateTime(start.year, start.month, 1);
      if (isDual &&
          startMonth.year == endMonth.year &&
          startMonth.month == endMonth.month) {
        final prev = DateTime(endMonth.year, endMonth.month - 1, 1);
        _visibleMonth =
            prev.isBefore(DateTime(_firstDay.year, _firstDay.month, 1))
            ? endMonth
            : prev;
      } else {
        _visibleMonth = startMonth;
      }
      _syncTextFields();
    });
  }

  void _onDayTap(DateTime day) {
    if (day.isBefore(_firstDay) || day.isAfter(_lastDay)) return;

    setState(() {
      _activePreset = null;
      if (_draftEnd != null) {
        _draftStart = day;
        _draftEnd = null;
      } else {
        if (day.isBefore(_draftStart)) {
          _draftEnd = _draftStart;
          _draftStart = day;
        } else {
          _draftEnd = day;
        }
      }
      _syncTextFields();
    });
  }

  void _previousMonth() {
    final prev = DateTime(_visibleMonth.year, _visibleMonth.month - 1, 1);
    final minMonth = DateTime(_firstDay.year, _firstDay.month, 1);
    if (!prev.isBefore(minMonth)) {
      setState(() => _visibleMonth = prev);
    }
  }

  void _nextMonth({required bool isDual}) {
    final next = DateTime(_visibleMonth.year, _visibleMonth.month + 1, 1);
    final maxAllowed = isDual
        ? DateTime(_lastDay.year, _lastDay.month - 1, 1)
        : DateTime(_lastDay.year, _lastDay.month, 1);
    if (!next.isAfter(maxAllowed)) {
      setState(() => _visibleMonth = next);
    }
  }

  void _submit() {
    final end = _draftEnd ?? _draftStart;
    final range = end.isBefore(_draftStart)
        ? DateTimeRange(start: end, end: _draftStart)
        : DateTimeRange(start: _draftStart, end: end);
    Navigator.of(context).pop(range);
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isWebDesktop = screenWidth >= 760;

    return Dialog(
      backgroundColor: AppColors.surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      shape: RoundedRectangleBorder(
        borderRadius: AppSpacing.roundedLg,
        side: const BorderSide(color: AppColors.borderSubtle),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: isWebDesktop ? 780 : 360),
        child: isWebDesktop ? _buildDesktopLayout() : _buildMobileLayout(),
      ),
    );
  }

  Widget _buildDesktopLayout() {
    final maxDualLeftMonth = DateTime(_lastDay.year, _lastDay.month - 1, 1);
    final leftMonth = _visibleMonth.isAfter(maxDualLeftMonth)
        ? (maxDualLeftMonth.isBefore(DateTime(_firstDay.year, _firstDay.month, 1))
              ? _visibleMonth
              : maxDualLeftMonth)
        : _visibleMonth;
    final rightMonth = DateTime(leftMonth.year, leftMonth.month + 1, 1);

    return SingleChildScrollView(
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Left Preset Sidebar
            Container(
              width: 152,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
              decoration: const BoxDecoration(
                border: Border(
                  right: BorderSide(color: AppColors.borderSubtle),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final preset in _DatePreset.values)
                    _PresetSidebarTile(
                      label: preset.label,
                      selected: _activePreset == preset,
                      onTap: () => _applyPreset(preset, isDual: true),
                    ),
                ],
              ),
            ),

            // Right Dual Calendar + Footer
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _MonthCalendarPane(
                              month: leftMonth,
                              firstDay: _firstDay,
                              lastDay: _lastDay,
                              today: _lastDay,
                              draftStart: _draftStart,
                              draftEnd: _draftEnd,
                              showPrevArrow: true,
                              showNextArrow: false,
                              onPrev: _previousMonth,
                              onNext: () {},
                              onDayTap: _onDayTap,
                            ),
                          ),
                          const VerticalDivider(
                            width: 28,
                            thickness: 1,
                            color: AppColors.borderSubtle,
                          ),
                          Expanded(
                            child: _MonthCalendarPane(
                              month: rightMonth,
                              firstDay: _firstDay,
                              lastDay: _lastDay,
                              today: _lastDay,
                              draftStart: _draftStart,
                              draftEnd: _draftEnd,
                              showPrevArrow: false,
                              showNextArrow: true,
                              onPrev: () {},
                              onNext: () => _nextMonth(isDual: true),
                              onDayTap: _onDayTap,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Bottom Footer Bar
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                    decoration: const BoxDecoration(
                      border: Border(
                        top: BorderSide(color: AppColors.borderSubtle),
                      ),
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 124,
                          child: _DateInputBox(
                            controller: _startController,
                            hint: 'dd/mm/yyyy',
                            onChanged: (v) =>
                                _onDateTextEdited(isStart: true, value: v),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Text(
                            '–',
                            style: AppTypography.bodyMedium.copyWith(
                              color: AppColors.textTertiary,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 124,
                          child: _DateInputBox(
                            controller: _endController,
                            hint: 'dd/mm/yyyy',
                            onChanged: (v) =>
                                _onDateTextEdited(isStart: false, value: v),
                          ),
                        ),
                        const Spacer(),
                        OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: AppColors.surface,
                            foregroundColor: AppColors.deepCharcoal,
                            side: const BorderSide(color: AppColors.border),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 11,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: AppSpacing.roundedMd,
                            ),
                          ),
                          child: const Text('Cancel'),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: _submit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.earthBrownDark,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 11,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: AppSpacing.roundedMd,
                            ),
                          ),
                          child: const Text('Apply'),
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
    );
  }

  Widget _buildMobileLayout() {
    final mobilePresets = [
      _DatePreset.lastWeek,
      _DatePreset.lastMonth,
      _DatePreset.lastYear,
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Month Navigation
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: _previousMonth,
                icon: const Icon(Icons.chevron_left, size: 20),
                visualDensity: VisualDensity.compact,
                color: AppColors.textSecondary,
              ),
              Text(
                _monthYearFmt.format(_visibleMonth),
                style: AppTypography.titleSmall.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.deepCharcoal,
                ),
              ),
              IconButton(
                onPressed: () => _nextMonth(isDual: false),
                icon: const Icon(Icons.chevron_right, size: 20),
                visualDensity: VisualDensity.compact,
                color: AppColors.textSecondary,
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Side-by-side Date Inputs
          Row(
            children: [
              Expanded(
                child: _DateInputBox(
                  controller: _startController,
                  hint: 'dd/mm/yyyy',
                  onChanged: (v) => _onDateTextEdited(isStart: true, value: v),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  '–',
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColors.textTertiary,
                  ),
                ),
              ),
              Expanded(
                child: _DateInputBox(
                  controller: _endController,
                  hint: 'dd/mm/yyyy',
                  onChanged: (v) => _onDateTextEdited(isStart: false, value: v),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Quick Mobile Preset Links (Last week · Last month · Last year)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (final preset in mobilePresets)
                InkWell(
                  onTap: () => _applyPreset(preset, isDual: false),
                  borderRadius: AppSpacing.roundedSm,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: Text(
                      preset.label,
                      style: AppTypography.labelMedium.copyWith(
                        color: _activePreset == preset
                            ? AppColors.earthBrownDark
                            : AppColors.earthBrown,
                        fontWeight: _activePreset == preset
                            ? FontWeight.w700
                            : FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),

          // Single Month Calendar Grid
          _MonthCalendarPane(
            month: _visibleMonth,
            firstDay: _firstDay,
            lastDay: _lastDay,
            today: _lastDay,
            draftStart: _draftStart,
            draftEnd: _draftEnd,
            showHeader: false,
            showPrevArrow: false,
            showNextArrow: false,
            onPrev: () {},
            onNext: () {},
            onDayTap: _onDayTap,
          ),
          const SizedBox(height: 14),

          // Bottom Split Action Buttons
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.surface,
                    foregroundColor: AppColors.deepCharcoal,
                    side: const BorderSide(color: AppColors.border),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: AppSpacing.roundedMd,
                    ),
                  ),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.earthBrownDark,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: AppSpacing.roundedMd,
                    ),
                  ),
                  child: const Text('Apply'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PresetSidebarTile extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _PresetSidebarTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: InkWell(
        onTap: onTap,
        borderRadius: AppSpacing.roundedSm,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.warmCream : Colors.transparent,
            borderRadius: AppSpacing.roundedSm,
          ),
          child: Text(
            label,
            style: AppTypography.titleSmall.copyWith(
              color: selected ? AppColors.deepCharcoal : AppColors.textSecondary,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _DateInputBox extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;

  const _DateInputBox({
    required this.controller,
    required this.hint,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textAlign: TextAlign.center,
      style: AppTypography.bodySmall.copyWith(
        color: AppColors.deepCharcoal,
        fontWeight: FontWeight.w500,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: AppTypography.caption.copyWith(
          color: AppColors.textTertiary,
        ),
        filled: true,
        fillColor: AppColors.surface,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 10,
        ),
        border: OutlineInputBorder(
          borderRadius: AppSpacing.roundedMd,
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppSpacing.roundedMd,
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppSpacing.roundedMd,
          borderSide: const BorderSide(color: AppColors.earthBrown, width: 1.4),
        ),
      ),
    );
  }
}

class _MonthCalendarPane extends StatelessWidget {
  final DateTime month;
  final DateTime firstDay;
  final DateTime lastDay;
  final DateTime today;
  final DateTime draftStart;
  final DateTime? draftEnd;
  final bool showHeader;
  final bool showPrevArrow;
  final bool showNextArrow;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final ValueChanged<DateTime> onDayTap;

  static final DateFormat _monthYearFmt = DateFormat('MMMM yyyy');
  static const List<String> _weekdays = [
    'Mo',
    'Tu',
    'We',
    'Th',
    'Fr',
    'Sa',
    'Su',
  ];

  const _MonthCalendarPane({
    required this.month,
    required this.firstDay,
    required this.lastDay,
    required this.today,
    required this.draftStart,
    required this.draftEnd,
    this.showHeader = true,
    required this.showPrevArrow,
    required this.showNextArrow,
    required this.onPrev,
    required this.onNext,
    required this.onDayTap,
  });

  List<DateTime> _buildGridDays() {
    final firstOfMonth = DateTime(month.year, month.month, 1);
    final offset = firstOfMonth.weekday - DateTime.monday;
    final gridStart = firstOfMonth.subtract(Duration(days: offset));
    return [for (int i = 0; i < 42; i++) gridStart.add(Duration(days: i))];
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final days = _buildGridDays();
    final effectiveEnd = draftEnd ?? draftStart;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showHeader) ...[
          Row(
            children: [
              SizedBox(
                width: 30,
                height: 30,
                child: showPrevArrow
                    ? IconButton(
                        onPressed: onPrev,
                        padding: EdgeInsets.zero,
                        icon: const Icon(Icons.chevron_left, size: 18),
                        color: AppColors.textSecondary,
                      )
                    : null,
              ),
              Expanded(
                child: Text(
                  _monthYearFmt.format(month),
                  textAlign: TextAlign.center,
                  style: AppTypography.titleSmall.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.deepCharcoal,
                  ),
                ),
              ),
              SizedBox(
                width: 30,
                height: 30,
                child: showNextArrow
                    ? IconButton(
                        onPressed: onNext,
                        padding: EdgeInsets.zero,
                        icon: const Icon(Icons.chevron_right, size: 18),
                        color: AppColors.textSecondary,
                      )
                    : null,
              ),
            ],
          ),
          const SizedBox(height: 10),
        ],

        // Weekday Labels Row
        Row(
          children: [
            for (final wd in _weekdays)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(
                    wd,
                    textAlign: TextAlign.center,
                    style: AppTypography.labelMedium.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
          ],
        ),

        // 6 Weeks Grid
        for (int week = 0; week < 6; week++)
          Row(
            children: [
              for (int col = 0; col < 7; col++)
                Expanded(
                  child: _buildDayCell(
                    days[week * 7 + col],
                    effectiveEnd,
                  ),
                ),
            ],
          ),
      ],
    );
  }

  Widget _buildDayCell(DateTime day, DateTime effectiveEnd) {
    final isCurrentMonth = day.month == month.month && day.year == month.year;
    final isDisabled = day.isBefore(firstDay) || day.isAfter(lastDay);
    final isStart = _sameDay(day, draftStart);
    final isEnd = _sameDay(day, effectiveEnd);
    final isEndpoint = isStart || isEnd;
    final isInRange =
        !isDisabled &&
        day.isAfter(draftStart) &&
        day.isBefore(effectiveEnd);
    final isToday = _sameDay(day, today);

    Color cellBg = Colors.transparent;
    if (isEndpoint && !isDisabled) {
      cellBg = AppColors.earthBrownDark;
    } else if (isInRange) {
      cellBg = AppColors.warmCream;
    }

    Color textColor;
    if (isDisabled) {
      textColor = AppColors.textDisabled;
    } else if (isEndpoint) {
      textColor = Colors.white;
    } else if (!isCurrentMonth) {
      textColor = AppColors.textTertiary;
    } else {
      textColor = AppColors.deepCharcoal;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 1.5),
      child: InkWell(
        onTap: isDisabled ? null : () => onDayTap(day),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: cellBg,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${day.day}',
                style: AppTypography.titleSmall.copyWith(
                  color: textColor,
                  fontWeight: isEndpoint
                      ? FontWeight.w700
                      : (isCurrentMonth ? FontWeight.w500 : FontWeight.w400),
                ),
              ),
              if (isToday)
                Container(
                  width: 4,
                  height: 4,
                  margin: const EdgeInsets.only(top: 1),
                  decoration: BoxDecoration(
                    color: isEndpoint ? Colors.white : AppColors.earthBrown,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
