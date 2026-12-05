import 'package:flutter_test/flutter_test.dart';
import 'package:qcollect_assessor/src/core/config.dart';

void main() {
  test('application identity is configured', () {
    expect(AppConfig.appName, 'QCollect Assessor');
  });
}
