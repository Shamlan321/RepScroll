import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_application_1/services/time_bank_manager.dart';

/// Simple integration test for core functionality
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  
  group('Core Functionality Tests', () {
    test('Test time bank manager basic operations', () async {
      // Test setting and getting daily limit
      await TimeBankManager.setDailyLimitMinutes(30);
      int dailyLimit = await TimeBankManager.getDailyLimitMinutes();
      expect(dailyLimit, 30);
      
      // Test reset to daily limit (now resets to 0 minutes)
      await TimeBankManager.resetToDailyLimit();
      int balance = await TimeBankManager.getBalanceSeconds();
      expect(balance, 0); // 0 minutes = 0 seconds
      
      // Test time deduction
      bool deducted = await TimeBankManager.deductSecond();
      expect(deducted, true);
      
      int newBalance = await TimeBankManager.getBalanceSeconds();
      expect(newBalance, 1799); // Should be 1 second less
      
      // Test adding time
      await TimeBankManager.addMinutes(5);
      balance = await TimeBankManager.getBalanceSeconds();
      expect(balance, 1799 + 300); // Should have 5 more minutes (300 seconds)
    });

    test('Test time running out scenario', () async {
      // Set time to 2 seconds
      await TimeBankManager.setDailyLimitMinutes(0);
      await TimeBankManager.resetToDailyLimit();
      await TimeBankManager.addMinutes(1); // Add 1 minute (60 seconds)
      
      // Deduct 59 seconds to leave 1 second
      for (int i = 0; i < 59; i++) {
        await TimeBankManager.deductSecond();
      }
      
      int timeLeft = await TimeBankManager.getBalanceSeconds();
      expect(timeLeft, 1);
      
      // Deduct the last second
      bool deducted = await TimeBankManager.deductSecond();
      expect(deducted, true);
      
      // Now time should be 0
      timeLeft = await TimeBankManager.getBalanceSeconds();
      expect(timeLeft, 0);
      
      // Next deduction should fail
      deducted = await TimeBankManager.deductSecond();
      expect(deducted, false);
    });
  });
}