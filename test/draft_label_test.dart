import 'package:flutter_test/flutter_test.dart';
import 'package:qcollect_assessor/src/core/draft_label.dart';

void main() {
  test('siteNameFromAnswers prefers site_name', () {
    expect(
      siteNameFromAnswers({
        'notes': 'hello',
        'site_name': 'Bridge North',
      }),
      'Bridge North',
    );
  });

  test('draftCardTitle includes site distinguisher', () {
    expect(
      draftCardTitle(formName: 'Road Site Check Form', siteName: 'Bridge North'),
      'Road Site Check Form · Bridge North',
    );
    expect(
      draftCardTitle(formName: 'Road Site Check Form', siteName: null),
      'Road Site Check Form',
    );
  });

  test('draftCardSubtitle keeps short id and optional site', () {
    expect(
      draftCardSubtitle(submissionId: '1dfecc3e-aaaa-bbbb'),
      'Draft 1dfecc3e',
    );
    expect(
      draftCardSubtitle(
        submissionId: '1dfecc3e-aaaa-bbbb',
        siteName: 'Bridge North',
        includeSiteInSubtitle: false,
      ),
      'Draft 1dfecc3e',
    );
  });

  test('parseDraftAnswers unwraps nested answers object', () {
    final answers = parseDraftAnswers(
      '{"answers":{"site_name":"Yard A","condition":"Good"}}',
    );
    expect(answers['site_name'], 'Yard A');
  });
}
