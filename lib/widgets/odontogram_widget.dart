import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../models/models.dart';

/// Interactive 32-tooth FDI Odontogram widget (read-only for patients,
/// optionally editable via [onToothSelected] for dentists/admins).
class OdontogramWidget extends StatefulWidget {
  const OdontogramWidget({
    super.key,
    required this.records,
    this.initialSelectedTooth,
    this.onToothTap,
  });

  final Map<int, ToothRecord> records;
  final int? initialSelectedTooth;
  final ValueChanged<int>? onToothTap;

  static const List<int> upperRight = [18, 17, 16, 15, 14, 13, 12, 11];
  static const List<int> upperLeft = [21, 22, 23, 24, 25, 26, 27, 28];
  static const List<int> lowerRight = [48, 47, 46, 45, 44, 43, 42, 41];
  static const List<int> lowerLeft = [31, 32, 33, 34, 35, 36, 37, 38];

  @override
  State<OdontogramWidget> createState() => _OdontogramWidgetState();
}

class _OdontogramWidgetState extends State<OdontogramWidget> {
  late int _selectedTooth;

  @override
  void initState() {
    super.initState();
    _selectedTooth = widget.initialSelectedTooth ??
        _firstNonHealthyTooth(widget.records) ??
        16;
  }

  static int? _firstNonHealthyTooth(Map<int, ToothRecord> map) {
    for (final entry in map.entries) {
      if (entry.value.status != ToothStatus.healthy) {
        return entry.key;
      }
    }
    return null;
  }

  _ToothPalette _paletteFor(ToothStatus status, bool isDark) {
    switch (status) {
      case ToothStatus.healthy:
        return isDark
            ? const _ToothPalette(
                bg: Color(0xFF1E293B),
                border: Color(0xFF334155),
                text: Color(0xFFCBD5E1),
                dot: Color(0xFF94A3B8),
              )
            : const _ToothPalette(
                bg: Color(0xFFF1F5F9),
                border: Color(0xFFCBD5E1),
                text: Color(0xFF334155),
                dot: Color(0xFF64748B),
              );
      case ToothStatus.planned:
        return const _ToothPalette(
          bg: Color(0xFF4C1D95),
          border: Color(0xFF8B5CF6),
          text: Color(0xFFEDE9FE),
          dot: Color(0xFFA78BFA),
        );
      case ToothStatus.caries:
        return const _ToothPalette(
          bg: Color(0xFF7F1D1D),
          border: Color(0xFFEF4444),
          text: Color(0xFFFEE2E2),
          dot: Color(0xFFEF4444),
        );
      case ToothStatus.filling:
        return const _ToothPalette(
          bg: Color(0xFF0C4A6E),
          border: Color(0xFF38BDF8),
          text: Color(0xFFE0F2FE),
          dot: Color(0xFF38BDF8),
        );
      case ToothStatus.rootCanal:
        return const _ToothPalette(
          bg: Color(0xFF7C2D12),
          border: Color(0xFFF97316),
          text: Color(0xFFFFEDD5),
          dot: Color(0xFFFB923C),
        );
      case ToothStatus.crown:
        return const _ToothPalette(
          bg: Color(0xFF78350F),
          border: Color(0xFFF59E0B),
          text: Color(0xFFFEF3C7),
          dot: Color(0xFFFBBF24),
        );
      case ToothStatus.implant:
        return const _ToothPalette(
          bg: Color(0xFF064E3B),
          border: Color(0xFF10B981),
          text: Color(0xFFD1FAE5),
          dot: Color(0xFF34D399),
        );
      case ToothStatus.missing:
        return const _ToothPalette(
          bg: Color(0xFF0F172A),
          border: Color(0xFF475569),
          text: Color(0xFF64748B),
          dot: Color(0xFF64748B),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final nonHealthyCount = widget.records.values
        .where((r) => r.status != ToothStatus.healthy)
        .length;
    final healthyCount = (32 - nonHealthyCount).clamp(0, 32);

    final selectedRecord = widget.records[_selectedTooth];
    final selectedStatus = selectedRecord?.status ?? ToothStatus.healthy;
    final selectedPalette = _paletteFor(selectedStatus, isDark);
    final selectedNote = (selectedRecord?.notes ?? '').trim().isNotEmpty
        ? selectedRecord!.notes.trim()
        : 'Sağlıklı — bu dişte kayıtlı bir işlem bulunmuyor.';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceSlate : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark
              ? AppTheme.skyLight.withValues(alpha: 0.22)
              : const Color(0xFFCBD5E1),
        ),
        boxShadow: isDark
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.22),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header + Legend
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 10,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'FDI 32 Diş Şemam',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : AppTheme.midnightNavy,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '$healthyCount / 32 sağlıklı · Detay için dişe dokunun',
                    style: TextStyle(
                      fontSize: 12.5,
                      color:
                          isDark ? AppTheme.skyLight : const Color(0xFF0284C7),
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 12,
                runSpacing: 6,
                children: const [
                  ToothStatus.planned,
                  ToothStatus.caries,
                  ToothStatus.filling,
                  ToothStatus.rootCanal,
                  ToothStatus.crown,
                  ToothStatus.implant,
                  ToothStatus.missing,
                ].map((st) {
                  final p = _paletteFor(st, isDark);
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: p.dot,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        st.label,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: isDark
                              ? const Color(0xFFCBD5E1)
                              : const Color(0xFF475569),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Jaw Grid (Full width on Web, horizontally scrollable on narrow phones)
          LayoutBuilder(
            builder: (context, constraints) {
              final jawWidth =
                  constraints.maxWidth > 540.0 ? constraints.maxWidth : 540.0;
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: jawWidth,
                  child: Column(
                    children: [
                      const Text(
                        'Üst Çene',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.mutedSlate,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _jawRow(
                        left: OdontogramWidget.upperRight,
                        right: OdontogramWidget.upperLeft,
                        isDark: isDark,
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Divider(
                          height: 1,
                          color: isDark
                              ? AppTheme.skyLight.withValues(alpha: 0.2)
                              : const Color(0xFFCBD5E1),
                        ),
                      ),
                      _jawRow(
                        left: OdontogramWidget.lowerRight,
                        right: OdontogramWidget.lowerLeft,
                        isDark: isDark,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Alt Çene',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.mutedSlate,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 18),

          // Selected Tooth Detail Strip
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF101B32) : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isDark
                    ? AppTheme.skyLight.withValues(alpha: 0.22)
                    : const Color(0xFFCBD5E1),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Diş #$_selectedTooth',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : AppTheme.midnightNavy,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: selectedPalette.dot.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: selectedPalette.dot.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        selectedStatus.label,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: selectedPalette.dot,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  selectedNote,
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark
                        ? const Color(0xFFCBD5E1)
                        : const Color(0xFF475569),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _jawRow({
    required List<int> left,
    required List<int> right,
    required bool isDark,
  }) {
    return Row(
      children: [
        for (int i = 0; i < left.length; i++) ...[
          Expanded(child: _toothTile(left[i], isDark)),
          if (i < left.length - 1) const SizedBox(width: 5),
        ],
        const SizedBox(width: 14),
        for (int i = 0; i < right.length; i++) ...[
          Expanded(child: _toothTile(right[i], isDark)),
          if (i < right.length - 1) const SizedBox(width: 5),
        ],
      ],
    );
  }

  Widget _toothTile(int number, bool isDark) {
    final rec = widget.records[number];
    final status = rec?.status ?? ToothStatus.healthy;
    final palette = _paletteFor(status, isDark);
    final isSelected = _selectedTooth == number;

    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () {
        setState(() => _selectedTooth = number);
        widget.onToothTap?.call(number);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        height: 46,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: palette.bg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? AppTheme.skyLight : palette.border,
            width: isSelected ? 2.0 : 1.1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppTheme.skyAccent.withValues(alpha: 0.45),
                    blurRadius: 10,
                  ),
                ]
              : null,
        ),
        child: Text(
          '$number',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: palette.text,
          ),
        ),
      ),
    );
  }
}

class _ToothPalette {
  const _ToothPalette({
    required this.bg,
    required this.border,
    required this.text,
    required this.dot,
  });

  final Color bg;
  final Color border;
  final Color text;
  final Color dot;
}
