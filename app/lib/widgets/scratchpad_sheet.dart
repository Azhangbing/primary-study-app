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
///
/// 内部拆分两个通知通道：
/// - 自身（`ChangeNotifier`）：仅供画布 `CustomPaint(repaint: controller)` 监听，
///   书写移动时只触发极轻量的 canvas 重绘，绝不触发任何 Widget rebuild。
/// - [metaNotifier]：仅在工具切换或 `hasContent` 布尔值变化时通知工具栏/按钮重建，
///   彻底消除第一笔与连续书写时的卡顿。
class ScratchpadController extends ChangeNotifier {
  final List<ScratchStroke> _strokes = [];
  ScratchStroke? _activeStroke;
  bool _hasEraserStroke = false;

  Color _penColor = penBlue;
  bool _isEraser = false;

  /// 仅在工具颜色/橡皮状态或是否有内容发生切换时递增
  final ValueNotifier<int> metaNotifier = ValueNotifier<int>(0);

  static const Color penBlue = Color(0xFF1F4178);
  static const Color penRed = Color(0xFF9F2538);
  static const Color penInk = Color(0xFF2C313C);

  List<ScratchStroke> get strokes => List.unmodifiable(_strokes);
  Color get penColor => _penColor;
  bool get isEraser => _isEraser;
  bool get hasContent => _strokes.isNotEmpty;
  bool get hasEraserStroke => _hasEraserStroke;

  void _bumpMeta() {
    metaNotifier.value++;
  }

  void selectPen(Color color) {
    if (!_isEraser && _penColor == color) return;
    _isEraser = false;
    _penColor = color;
    _bumpMeta();
  }

  void selectEraser() {
    if (_isEraser) return;
    _isEraser = true;
    _bumpMeta();
  }

  void startStroke(Offset point) {
    final wasEmpty = _strokes.isEmpty;
    final stroke = ScratchStroke(
      color: _penColor,
      width: _isEraser ? 22.0 : 2.8,
      isEraser: _isEraser,
      firstPoint: point,
    );
    _activeStroke = stroke;
    _strokes.add(stroke);
    if (_isEraser) _hasEraserStroke = true;
    notifyListeners();
    if (wasEmpty) _bumpMeta();
  }

  void appendPoint(Offset point) {
    final active = _activeStroke;
    if (active == null) return;
    if (active.points.isNotEmpty &&
        (point - active.points.last).distance < 1.0) {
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
    _hasEraserStroke = _strokes.any((s) => s.isEraser);
    notifyListeners();
    _bumpMeta();
  }

  void clear() {
    if (_strokes.isEmpty && _activeStroke == null) return;
    _strokes.clear();
    _activeStroke = null;
    _hasEraserStroke = false;
    notifyListeners();
    _bumpMeta();
  }

  @override
  void dispose() {
    metaNotifier.dispose();
    super.dispose();
  }
}

/// 暖纸方格手写草稿板浮层（不离开题目，抬头对照题干演算）
class ScratchpadOverlay extends StatefulWidget {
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

  @override
  State<ScratchpadOverlay> createState() => _ScratchpadOverlayState();
}

class _ScratchpadOverlayState extends State<ScratchpadOverlay> {
  static const Color _paperBg = Color(0xFFF7F3E8);
  static const Color _gridLine = Color(0xFFE4DDCC);
  static const Color _barBg = Color(0xFFF2EDE0);
  static const Color _ruleColor = Color(0xFFDFD7C5);
  static const Color _mathNavy = Color(0xFF1F4178);

  int? _activePointerId;
  double _dragDeltaY = 0;

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.sizeOf(context).height;
    // 加高默认书写空间：半屏默认 58%，放大态 78%，仍保留顶部题干可见
    final sheetH = (widget.expanded ? screenH * 0.78 : screenH * 0.58)
        .clamp(widget.expanded ? 460.0 : 360.0, screenH * 0.84);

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
      child: Column(
        children: [
          // 顶部可拖拽把手 + 工具栏（仅监听 metaNotifier，书写过程零 rebuild）
          GestureDetector(
            behavior: HitTestBehavior.translucent,
            onVerticalDragStart: (_) => _dragDeltaY = 0,
            onVerticalDragUpdate: (d) => _dragDeltaY += d.delta.dy,
            onVerticalDragEnd: (_) {
              if (_dragDeltaY < -28 && !widget.expanded) {
                widget.onToggleExpanded();
              } else if (_dragDeltaY > 28 && widget.expanded) {
                widget.onToggleExpanded();
              }
              _dragDeltaY = 0;
            },
            child: ValueListenableBuilder<int>(
              valueListenable: widget.controller.metaNotifier,
              builder: (context, _, __) {
                final c = widget.controller;
                return Container(
                  decoration: const BoxDecoration(
                    color: _barBg,
                    border: Border(bottom: BorderSide(color: _ruleColor)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        margin: const EdgeInsets.only(top: 5, bottom: 2),
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFCBC3B0),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 2, 10, 6),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.edit_outlined,
                              size: 14.5,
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
                              selected: !c.isEraser &&
                                  c.penColor == ScratchpadController.penBlue,
                              tooltip: '藏蓝笔',
                              onTap: () =>
                                  c.selectPen(ScratchpadController.penBlue),
                            ),
                            _PenDot(
                              color: ScratchpadController.penRed,
                              selected: !c.isEraser &&
                                  c.penColor == ScratchpadController.penRed,
                              tooltip: '红笔标记',
                              onTap: () =>
                                  c.selectPen(ScratchpadController.penRed),
                            ),
                            _PenDot(
                              color: ScratchpadController.penInk,
                              selected: !c.isEraser &&
                                  c.penColor == ScratchpadController.penInk,
                              tooltip: '铅笔灰',
                              onTap: () =>
                                  c.selectPen(ScratchpadController.penInk),
                            ),
                            const SizedBox(width: 4),
                            _MiniToolBtn(
                              label: '橡皮',
                              active: c.isEraser,
                              onTap: c.selectEraser,
                            ),
                            const SizedBox(width: 4),
                            _MiniToolBtn(
                              label: '撤销',
                              enabled: c.hasContent,
                              onTap: c.undo,
                            ),
                            const SizedBox(width: 4),
                            _MiniToolBtn(
                              label: '清空',
                              enabled: c.hasContent,
                              onTap: c.clear,
                            ),
                            const SizedBox(width: 4),
                            _MiniToolBtn(
                              label: widget.expanded ? '还原' : '放大',
                              onTap: widget.onToggleExpanded,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),

          // 方格手写画布：Listener 直通触控事件（跳过手势竞技场，第一笔零延迟落墨）
          Expanded(
            child: Stack(
              children: [
                const Positioned.fill(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _GridPainter(lineColor: _gridLine),
                    ),
                  ),
                ),
                Positioned(
                  top: 8,
                  left: 14,
                  child: IgnorePointer(
                    child: ValueListenableBuilder<int>(
                      valueListenable: widget.controller.metaNotifier,
                      builder: (_, __, ___) => Opacity(
                        opacity: widget.controller.hasContent ? 0.0 : 1.0,
                        child: const Text(
                          '在此列竖式或打草稿（上滑顶栏可继续放大）',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0x8C535A6B),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Listener(
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: (e) {
                      if (_activePointerId != null) return;
                      _activePointerId = e.pointer;
                      widget.controller.startStroke(e.localPosition);
                    },
                    onPointerMove: (e) {
                      if (e.pointer != _activePointerId) return;
                      widget.controller.appendPoint(e.localPosition);
                    },
                    onPointerUp: (e) {
                      if (e.pointer != _activePointerId) return;
                      _activePointerId = null;
                      widget.controller.endStroke();
                    },
                    onPointerCancel: (e) {
                      if (e.pointer != _activePointerId) return;
                      _activePointerId = null;
                      widget.controller.endStroke();
                    },
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: _StrokePainter(controller: widget.controller),
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 精简底栏
          ValueListenableBuilder<int>(
            valueListenable: widget.controller.metaNotifier,
            builder: (_, __, ___) => Container(
              padding: const EdgeInsets.fromLTRB(12, 5, 12, 5),
              decoration: const BoxDecoration(
                color: _barBg,
                border: Border(top: BorderSide(color: _ruleColor)),
              ),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    Text(
                      widget.controller.hasContent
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
                      onTap: widget.onClose,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4.5,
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
          ),
        ],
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
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
        decoration: BoxDecoration(
          color: active
              ? const Color(0xFF1F4178)
              : Colors.white.withValues(alpha: enabled ? 0.72 : 0.35),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color:
                active ? const Color(0xFF1F4178) : const Color(0xFFD5CEBD),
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
  _StrokePainter({required this.controller}) : super(repaint: controller);

  final ScratchpadController controller;

  @override
  void paint(Canvas canvas, Size size) {
    final strokes = controller._strokes;
    if (strokes.isEmpty) return;

    // 仅当存在橡皮擦笔迹时才创建离屏图层，避免第一笔普通书写触发 GPU saveLayer 分配卡顿
    final useLayer = controller.hasEraserStroke;
    if (useLayer) {
      canvas.saveLayer(Offset.zero & size, Paint());
    }

    for (final s in strokes) {
      final pts = s.points;
      if (pts.isEmpty) continue;

      if (pts.length == 1) {
        final dotPaint = Paint()
          ..style = PaintingStyle.fill
          ..blendMode = s.isEraser ? BlendMode.clear : BlendMode.srcOver
          ..color = s.isEraser ? Colors.transparent : s.color;
        canvas.drawCircle(pts.first, s.width / 2, dotPaint);
        continue;
      }

      final paint = Paint()
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke
        ..strokeWidth = s.width
        ..blendMode = s.isEraser ? BlendMode.clear : BlendMode.srcOver
        ..color = s.isEraser ? Colors.transparent : s.color;

      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (var i = 1; i < pts.length - 1; i++) {
        final p0 = pts[i];
        final p1 = pts[i + 1];
        final mid = Offset((p0.dx + p1.dx) / 2, (p0.dy + p1.dy) / 2);
        path.quadraticBezierTo(p0.dx, p0.dy, mid.dx, mid.dy);
      }
      path.lineTo(pts.last.dx, pts.last.dy);
      canvas.drawPath(path, paint);
    }

    if (useLayer) {
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _StrokePainter oldDelegate) =>
      oldDelegate.controller != controller;
}
