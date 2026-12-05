import 'package:flutter_test/flutter_test.dart';
import 'package:qcollect_assessor/src/core/models.dart';

void main() {
  test('login response keeps only ACCESSOR projects for assessor navigation', () {
    final session = AuthSession.fromJson({
      'accessToken': 'token',
      'userId': 'u1',
      'tenantId': 't1',
      'projects': [
        {'projectId': 'p1', 'projectName': 'One', 'role': 'ACCESSOR'},
        {'projectId': 'p2', 'projectName': 'Two', 'role': 'QUALITY_CHECKER'},
      ],
    });
    expect(session.accessorProjects, hasLength(1));
    expect(session.accessorProjects.single.projectId, 'p1');
  });
}
