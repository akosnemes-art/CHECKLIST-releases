import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Dart console diagnostics use fixed text in debug builds only', () {
    final guardedDiagnostic = RegExp(
      r"""if\s*\(kDebugMode\)\s*\{\s*debugPrint\(\s*'[^'$\\]*'\s*,?\s*\);\s*\}""",
    );
    for (final file
        in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.dart')) continue;
      final source = file.readAsStringSync().replaceAll(guardedDiagnostic, '');
      expect(
        source,
        isNot(matches(RegExp(r'\b(debugPrint|print)\s*\('))),
        reason:
            'Use a fixed debugPrint message inside if (kDebugMode) in ${file.path}',
      );
    }
  });
}
