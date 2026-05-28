import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:autojobmail/controllers/email_composer_controller.dart';

void main() {
  test('Daily email limit enforced and unlock allows sending', () async {
    final today = DateTime.now().toIso8601String().substring(0, 10);

    // Start with empty prefs
    SharedPreferences.setMockInitialValues({});

    final controller = EmailComposerController();

    // First send should be allowed
    // First send should be allowed
    expect(await controller.canSendEmailToday(), isTrue);

    // Second send should be allowed
    expect(await controller.canSendEmailToday(), isTrue);

    // Third send should be allowed (limit = 3)
    expect(await controller.canSendEmailToday(), isTrue);

    // Fourth send should be blocked
    expect(await controller.canSendEmailToday(), isFalse);

    // Simulate payment/unlock by setting prefs directly (unlock for 12 hours)
    final prefs = await SharedPreferences.getInstance();
    final until = DateTime.now().add(Duration(hours: 12));
    await prefs.setString('email_unlocked_until', until.toIso8601String());

    // Now sending should be allowed
    expect(await controller.canSendEmailToday(), isTrue);
  });
}
