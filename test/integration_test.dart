import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/services/time_bank_manager.dart';
import 'package:flutter_application_1/services/notification_service.dart';
import 'package:flutter_application_1/services/instagram_monitor.dart';

/// Integration test for the complete Instagram monitoring flow
void main() {
  group('Instagram Monitoring Integration Tests', () {
    setUpAll(() async {
      // Initialize services
      await NotificationService.initialize();
      await TimeBankManager.initialize();
    });

    test('Test notification updates with time remaining', () async {
      // Test notification with 5 minutes remaining
      await NotificationService.updateNotification(
        minutesRemaining: 5,
        secondsRemaining: 0,
        instagramActive: false,
      );
      
      // Test notification with 2 minutes remaining
      await NotificationService.updateNotification(
        minutesRemaining: 2,
        secondsRemaining: 30,
        instagramActive: true,
      );
      
      // Test notification with 30 seconds remaining (should be critical)
      await NotificationService.updateNotification(
        minutesRemaining: 0,
        secondsRemaining: 30,
        instagramActive: true,
      );
      
      expect(true, true); // Test passes if no exceptions thrown
    });

    test('Test time up notification', () async {
      await NotificationService.showTimeUpNotification();
      expect(true, true); // Test passes if no exceptions thrown
    });

    test('Test Instagram monitor start/stop', () async {
      // Test starting the monitor
      await InstagramMonitor.start(interval: Duration(seconds: 1));
      expect(InstagramMonitor.isRunning, true);
      
      // Let it run for a few seconds
      await Future.delayed(Duration(seconds: 3));
      
      // Test stopping the monitor
      await InstagramMonitor.stop();
      expect(InstagramMonitor.isRunning, false);
    });

    test('Test time deduction when Instagram is active', () async {
      // Set initial time to 2 minutes by directly setting balance
      await TimeBankManager.setDailyLimitMinutes(2);
      await TimeBankManager.resetToDailyLimit(); // Resets to 0
      await TimeBankManager.addMinutes(2); // Manually add 2 minutes for testing
      
      int initialTime = await TimeBankManager.getBalanceSeconds();
      expect(initialTime, 120); // 2 minutes = 120 seconds
      
      // Simulate time deduction (this would normally happen when Instagram is active)
      bool deducted = await TimeBankManager.deductSecond();
      expect(deducted, true);
      
      int newTime = await TimeBankManager.getBalanceSeconds();
      expect(newTime, 119); // Should be 1 second less
    });

    test('Test time running out scenario', () async {
      // Set time to 1 minute by directly setting balance
      await TimeBankManager.setDailyLimitMinutes(1);
      await TimeBankManager.resetToDailyLimit(); // Resets to 0
      await TimeBankManager.addMinutes(1); // Manually add 1 minute for testing
      
      int timeLeft = await TimeBankManager.getBalanceSeconds();
      expect(timeLeft, 60); // 1 minute = 60 seconds
      
      // Deduct 59 seconds to leave 1 second
      for (int i = 0; i < 59; i++) {
        await TimeBankManager.deductSecond();
      }
      
      timeLeft = await TimeBankManager.getBalanceSeconds();
      expect(timeLeft, 1);
      
      // Try to deduct when time is almost out
      bool deducted = await TimeBankManager.deductSecond();
      expect(deducted, true);
      
      // Now time should be 0
      timeLeft = await TimeBankManager.getBalanceSeconds();
      expect(timeLeft, 0);
      
      // Next deduction should fail
      deducted = await TimeBankManager.deductSecond();
      expect(deducted, false);
    });

    tearDownAll(() async {
      // Clean up
      await InstagramMonitor.stop();
      await NotificationService.cancelNotification();
    });
  });
}