import 'package:flutter_test/flutter_test.dart';
import 'package:primary_study_app/widgets/scratchpad_sheet.dart';

void main() {
  test('ScratchpadController records strokes, switches tools, undoes and clears', () {
    final ctrl = ScratchpadController();
    expect(ctrl.hasContent, isFalse);
    expect(ctrl.isEraser, isFalse);
    expect(ctrl.penColor, ScratchpadController.penBlue);

    ctrl.startStroke(const Offset(10, 10));
    ctrl.appendPoint(const Offset(10.5, 10.5)); // ignored (< 1.5px jitter)
    ctrl.appendPoint(const Offset(24, 30));
    ctrl.endStroke();

    expect(ctrl.hasContent, isTrue);
    expect(ctrl.strokes.length, 1);
    expect(ctrl.strokes.first.points.length, 2);

    ctrl.selectEraser();
    expect(ctrl.isEraser, isTrue);
    ctrl.startStroke(const Offset(15, 15));
    ctrl.appendPoint(const Offset(25, 25));
    ctrl.endStroke();
    expect(ctrl.strokes.length, 2);
    expect(ctrl.strokes.last.isEraser, isTrue);

    ctrl.selectPen(ScratchpadController.penRed);
    expect(ctrl.isEraser, isFalse);
    expect(ctrl.penColor, ScratchpadController.penRed);

    ctrl.undo();
    expect(ctrl.strokes.length, 1);

    ctrl.clear();
    expect(ctrl.hasContent, isFalse);
  });
}
