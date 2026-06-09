import 'package:flutter_test/flutter_test.dart';
import 'package:monk_doc/firebase_options.dart';

void main() {
  test('missing Firebase web config explains the local run command', () {
    expect(
      () => DefaultFirebaseOptions.web,
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'message',
          contains('flutter run -d chrome --dart-define-from-file=.env'),
        ),
      ),
    );
  });
}
