import 'package:flutter_test/flutter_test.dart';
import 'package:primary_study_app/core/services/math_generator.dart';
import 'package:primary_study_app/models/study_models.dart';

void main() {
  test('QuestionItem.checkAnswer normalizes punctuation and aliases', () {
    const q = QuestionItem(
      id: 't1',
      editionId: 'renjiao_2026_math',
      nodeId: 'math_g4a_u4_l2',
      grade: 4,
      semester: 'up',
      subject: 'math',
      knowledgePointIds: [],
      qType: 'fill_blank',
      difficulty: 1,
      sourceTag: '',
      stem: 'test',
      media: {},
      options: [],
      answer: '9870',
      answerAliases: ['9,870'],
      explanation: {},
      verifiedBy: 'rule',
    );
    expect(q.checkAnswer('9870'), isTrue);
    expect(q.checkAnswer(' 9,870 '), isTrue);
    expect(q.checkAnswer('9871'), isFalse);
  });

  test('MathGenerator produces valid self-consistent G4A questions', () {
    final qs = MathGenerator.generateG4aSet(count: 10);
    expect(qs.length, 10);
    for (final q in qs) {
      expect(q.stem.isNotEmpty, isTrue);
      expect(q.answer.isNotEmpty, isTrue);
      expect(q.checkAnswer(q.answer), isTrue);
      expect(q.explanationSteps.isNotEmpty, isTrue);
    }
  });
}
