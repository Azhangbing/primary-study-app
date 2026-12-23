import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

/// 单笔手写轨迹
class ScratchStroke {
  ScratchStroke({
    required this.color,
    required this.width,
    required this.isEraser,
    required Offset firstPoint,
  }) : points = [firstPoint];

  final Color color;
  final double width;
  final bool isEraser;
  final List<Offset> points;
}

/// 暖纸方格草稿板状态控制器（按当前题目独立保存，切题时调用 clear）
class ScratchpadController extends ChangeNotifier {
  final List<ScratchStroke> _strokes = [];
  ScratchStroke? _activeStroke;

  Color _penColor = const Color(0xFF1F4178); // 默认藏蓝笔
  bool _isEraser = false;

  static const Color penBlue = Color(0xFF1F4178);
  static const Color penRed = Color(0xFF9F2538);
  static const Color penInk = Color(0xFF2C313C);

  List<ScratchStroke> get strokes => List.unmodifiable(_strokes);
  Color get penColor => _penColor;
  bool get isEraser => _isEraser;
  bool get hasContent => _strokes.isNotEmpty;

  void selectPen(Color color) {
    _isEraser = false;
    _penColor = color;
    notifyListeners();
  }

  void selectEraser() {
    _isEraser = true;
    notifyListeners();
  }

  void startStroke(Offset point) {
    final stroke = ScratchStroke(
      color: _penColor,
      width: _isEraser ? 20.0 : 2.8,
      isEraser: _isEraser,
      firstPoint: point,
    );
    _activeStroke = stroke;
    _strokes.add(stroke);
    notifyListeners();
  }

  void appendPoint(Offset point) {
    final active = _activeStroke;
    if (active == null) return;
    if (active.points.isNotEmpty &&
        (point - active.points.last).distance < 1.5) {
      return;
    }
    active.points.add(point);
    notifyListeners();
  }

  void endStroke() {
    _activeStroke = null;
  }

  void undo() {
    if (_strokes.isEmpty) return;
    _strokes.removeLast();
    _activeStroke = null;
    notifyListeners();
  }

  void clear() {
    if (_strokes.isEmpty && _activeStroke == null) return;
    _strokes.clear();
    _activeStroke = null;
    notifyListeners();
  }
}

/// 暖纸方格手写草稿板浮层（不离开题目，抬头对照题干演算）
class ScratchpadOverlay extends StatelessWidget {
  const ScratchpadOverlay({
    super.key,
    required this.controller,
    required this.expanded,
    required this.onToggleExpanded,
    required this.onClose,
  });

  final ScratchpadController controller;
  final bool expanded;
  final VoidCallback onToggleExpanded;
  final VoidCallback onClose;

  static const Color _paperBg = Color(0xFFF7F3E8);
  static const Color _gridLine = Color(0xFFE4DDCC);
  static const Color _barBg = Color(0xFFF2EDE0);
  static const Color _ruleColor = Color(0xFFDFD7C5);
  static const Color _mathNavy = Color(0xFF1F4178);

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.sizeOf(context).height;
    final sheetH = (expanded ? screenH * 0.64 : screenH * 0.42)
        .clamp(280.0, screenH * 0.72);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      height: sheetH,
      width: double.infinity,
      decoration: BoxDecoration(
        color: _paperBg,
        border: const Border(
          top: BorderSide(color: _mathNavy, width: 2),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.textPrimary.withValues(alpha: 0.2),
            blurRadius: 24,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          return Column(
            children: [
              // 顶部把手
              Container(
                margin: const EdgeInsets.only(top: 7, bottom: 3),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFCBC3B0),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              // 工具栏
              Container(
                padding: const EdgeInsets.fromLTRB(12, 4, 10, 7),
                decoration: const BoxDecoration(
                  color: _barBg,
                  border: Border(bottom: BorderSide(color: _ruleColor)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.edit_outlined,
                      size: 15,
                      color: _mathNavy,
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      '草稿纸',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w900,
                        color: _mathNavy,
                      ),
                    ),
                    const Spacer(),
                    _PenDot(
                      color: ScratchpadController.penBlue,
                      selected: !controller.isEraser &&
                          controller.penColor == ScratchpadController.penBlue,
                      tooltip: '藏蓝笔',
                      onTap: () =>
                          controller.selectPen(ScratchpadController.penBlue),
                    ),
                    _PenDot(
                      color: ScratchpadController.penRed,
                      selected: !controller.isEraser &&
                          controller.penColor == ScratchpadController.penRed,
                      tooltip: '红笔标记',
                      onTap: () =>
                          controller.selectPen(ScratchpadController.penRed),
                    ),
                    _PenDot(
                      color: ScratchpadController.penInk,
                      selected: !controller.isEraser &&
                          controller.penColor == ScratchpadController.penInk,
                      tooltip: '铅笔灰',
                      onTap: () =>
                          controller.selectPen(ScratchpadController.penInk),
                    ),
                    const SizedBox(width: 4),
                    _MiniToolBtn(
                      label: '橡皮',
                      active: controller.isEraser,
                      onTap: controller.selectEraser,
                    ),
                    const SizedBox(width: 4),
                    _MiniToolBtn(
                      label: '撤销',
                      enabled: controller.hasContent,
                      onTap: controller.undo,
                    ),
                    const SizedBox(width: 4),
                    _MiniToolBtn(
                      label: '清空',
                      enabled: controller.hasContent,
                      onTap: controller.clear,
                    ),
                    const SizedBox(width: 4),
                    _MiniToolBtn(
                      label: expanded ? '还原' : '放大',
                      onTap: onToggleExpanded,
                    ),
                  ],
                ),
              ),
              // 方格手写画布
              Expanded(
                child: Stack(
                  children: [
                    const Positioned.fill(
                      child: CustomPaint(
                        painter: _GridPainter(lineColor: _gridLine),
                      ),
                    ),
                    if (!controller.hasContent)
                      const Positioned(
                        top: 10,
                        left: 14,
                        child: IgnorePointer(
                          child: Text(
                            '在此列竖式或打草稿（支持手指直接书写）',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0x8C535A6B),
                            ),
                          ),
                        ),
                      ),
                    Positioned.fill(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onPanStart: (d) =>
                            controller.startStroke(d.localPosition),
                        onPanUpdate: (d) =>
                            controller.appendPoint(d.localPosition),
                        onPanEnd: (_) => controller.endStroke(),
                        onPanCancel: controller.endStroke,
                        child: RepaintBoundary(
                          child: CustomPaint(
                            painter: _StrokePainter(
                              strokes: controller.strokes,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // 底栏收起
              Container(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
                decoration: const BoxDecoration(
                  color: _barBg,
                  border: Border(top: BorderSide(color: _ruleColor)),
                ),
                child: SafeArea(
                  top: false,
                  child: Row(
                    children: [
                      Text(
                        controller.hasContent
                            ? '当前题草稿已暂存，切题自动清空'
                            : '写完可收起继续选答案',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const Spacer(),
                      InkWell(
                        borderRadius: BorderRadius.circular(6),
                        onTap: onClose,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: _mathNavy,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            '收起草稿',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PenDot extends StatelessWidget {
  const _PenDot({
    required this.color,
    required this.selected,
    required this.tooltip,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          width: 26,
          height: 26,
          margin: const EdgeInsets.symmetric(horizontal: 1),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: selected ? Colors.white.withValues(alpha: 0.85) : null,
            border: Border.all(
              color: selected ? AppColors.textPrimary : Colors.transparent,
              width: 1.8,
            ),
          ),
          child: Center(
            child: Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniToolBtn extends StatelessWidget {
  const _MiniToolBtn({
    required this.label,
    required this.onTap,
    this.active = false,
    this.enabled = true,
  });

  final String label;
  final VoidCallback onTap;
  final bool active;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final fg = !enabled
        ? const Color(0xFFA09B90)
        : (active ? Colors.white : AppColors.textPrimary);
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: enabled ? onTap : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4.5),
        decoration: BoxDecoration(
          color: active
              ? const Color(0xFF1F4178)
              : Colors.white.withValues(alpha: enabled ? 0.72 : 0.35),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: active
                ? const Color(0xFF1F4178)
                : const Color(0xFFD5CEBD),
            width: 0.9,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: fg,
          ),
        ),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  const _GridPainter({required this.lineColor});

  final Color lineColor;
  static const double step = 24.0;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = lineColor
      ..strokeWidth = 0.8;

    for (double x = 0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _GridPainter oldDelegate) =>
      oldDelegate.lineColor != lineColor;
}

class _StrokePainter extends CustomPainter {
  const _StrokePainter({required this.strokes});

  final List<ScratchStroke> strokes;

  @override
  void paint(Canvas canvas, Size size) {
    // 独立图层确保橡皮擦 BlendMode.clear 只擦除笔迹，不破坏下方暖纸方格
    canvas.saveLayer(Offset.zero & size, Paint());
    for (final s in strokes) {
      if (s.points.isEmpty) continue;
      final paint = Paint()
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke
        ..strokeWidth = s.width
        ..blendMode = s.isEraser ? BlendMode.clear : BlendMode.srcOver
        ..color = s.isEraser ? Colors.transparent : s.color;

      if (s.points.length == 1) {
        final dotPaint = Paint()
          ..style = PaintingStyle.fill
          ..blendMode = s.isEraser ? BlendMode.clear : BlendMode.srcOver
          ..color = s.isEraser ? Colors.transparent : s.color;
        canvas.drawCircle(s.points.first, s.width / 2, dotPaint);
        continue;
      }

      final path = Path()..moveTo(s.points.first.dx, s.points.first.dy);
      for (var i = 1; i < s.points.length - 1; i++) {
        final p0 = s.points[i];
        final p1 = s.points[i + 1];
        final mid = Offset((p0.dx + p1.dx) / 2, (p0.dy + p1.dy) / 2);
        path.quadraticBezierTo(p0.dx, p0.dy, mid.dx, mid.dy);
      }
      path.lineTo(s.points.last.dx, s.points.last.dy);
      canvas.drawPath(path, paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _StrokePainter oldDelegate) => true;
}
