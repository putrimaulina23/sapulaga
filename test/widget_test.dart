import 'package:flutter_test/flutter_test.dart';
import 'package:sapulaga/core/constants/validators.dart';

void main() {
  test('validasi email', () {
    expect(Validators.email('salah'), isNotNull);
    expect(Validators.email('andi@email.com'), isNull);
  });
}
