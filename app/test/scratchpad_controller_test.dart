import 'package:flutter_test/flutter_test.dart';
import 'package:primary_study_app/widgets/scratchpad_sheet.dart';

void main() {
  test('ScratchpadController records strokes, switches tools, undoes and clears', () {
    final ctrl = ScratchpadController();
    expect(ctrl.hasContent, isFalse);
    expect(ctrl.isEraser, isFalse);
    expect(ctrl.penColor, ScratchpadController.penBlue);

    ctrl.startStroke(const Offset(10, 10));
    ctrl.appendPoint(const Offset(10.5, 10.5)); // ignored (< 1.0px jitter)
    ctrl.appendPoint(const Offset(24, 30));
    ctrl.endStroke();

    expect(ctrl.hasContent, isTrue);
    expect(ctrl.hasEraserStroke, isFalse);
    expect(ctrl.strokes.length, 1);
    expect(ctrl.strokes.first.points.length, 2);

    var metaChanges = 0;
    ctrl.metaNotifier.addListener(() => metaChanges++);
    ctrl.startStroke(const Offset(40, 40));
    ctrl.appendPoint(const Offset(50, 50));
    ctrl.endStroke();
    expect(metaChanges, 0); // continuous pen strokes never rebuild toolbar

    ctrl.selectEraser();
    expect(ctrl.isEraser, isTrue);
    ctrl.startStroke(const Offset(15, 15));
    ctrl.appendPoint(const Offset(25, 25));
    ctrl.endStroke();
    expect(ctrl.strokes.length, 3);
    expect(ctrl.hasEraserStroke, isTrue);
    expect(ctrl.strokes.last.isEraser, isTrue);

    ctrl.selectPen(ScratchpadController.penRed);
    expect(ctrl.isEraser, isFalse);
    expect(ctrl.penColor, ScratchpadController.penRed);

    ctrl.undo();
    expect(ctrl.strokes.length, 2);
    expect(ctrl.hasEraserStroke, isFalse);

    ctrl.clear();
    expect(ctrl.hasContent, isFalse);
  });
}
