import 'package:flutter_test/flutter_test.dart';
import 'package:qcollect_assessor/src/widgets/common.dart';

void main() {
  test('stripExceptionPrefix removes Dart Exception: prefix', () {
    expect(
      stripExceptionPrefix(
        'Exception: Location permission is blocked. Enable it in browser/site settings and try again.',
      ),
      'Location permission is blocked. Enable it in browser/site settings and try again.',
    );
  });

  test('stripExceptionPrefix leaves clean messages unchanged', () {
    expect(
      stripExceptionPrefix('Location permission is required.'),
      'Location permission is required.',
    );
  });
}
