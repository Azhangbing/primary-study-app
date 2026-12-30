import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

/// 像草稿本一样逐列右对齐展示乘法竖式或等步左对齐脱式巧算过程
class VerticalCalcBox extends StatelessWidget {
  const VerticalCalcBox({
    super.key,
    required this.verticalText,
    this.title,
  });

  final String verticalText;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final lines = verticalText.split('\n');
    final isStepCalc =
        verticalText.contains('\n= ') && !verticalText.contains('×     ');
    final headerTitle = title ?? (isStepCalc ? '脱式巧算过程' : '列竖式计算');

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.calculate_outlined,
                size: 15,
                color: Color(0xFF1F4178),
              ),
              const SizedBox(width: 5),
              Text(
                headerTitle,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1F4178),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFF3EFE6),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE0DACB)),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final raw in lines) _buildLine(raw),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLine(String raw) {
    final noteIdx = raw.indexOf('←');
    final bool isDivider = raw.trim().isNotEmpty &&
        raw.trim().replaceAll('─', '').isEmpty;

    if (noteIdx >= 0) {
      final mathPart = raw.substring(0, noteIdx);
      final notePart = raw.substring(noteIdx);
      return Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: mathPart,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontFeatures: [FontFeature.tabularFigures()],
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                height: 1.55,
                color: AppColors.textPrimary,
              ),
            ),
            TextSpan(
              text: notePart,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF535A6B),
                height: 1.55,
              ),
            ),
          ],
        ),
        softWrap: false,
      );
    }

    return Text(
      raw,
      softWrap: false,
      style: TextStyle(
        fontFamily: 'monospace',
        fontFeatures: const [FontFeature.tabularFigures()],
        fontSize: isDivider ? 15.5 : 15.5,
        fontWeight: isDivider ? FontWeight.w400 : FontWeight.w700,
        height: isDivider ? 0.95 : 1.55,
        color: isDivider ? const Color(0xFF1F4178) : AppColors.textPrimary,
      ),
    );
  }
}
