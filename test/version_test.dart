import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:cinammon/update.dart';

void main() {
  test('appVersion coincide con pubspec.yaml', () {
    final v = RegExp(r'^version: (\d+\.\d+\.\d+)', multiLine: true).firstMatch(File('pubspec.yaml').readAsStringSync())!.group(1);
    expect(appVersion, v);
  });
}
