import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/settings_provider.dart';
import '../services/time_bank_manager.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _dailyLimitController = TextEditingController();
  final _pushupMinutesController = TextEditingController();
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  void _loadSettings() async {
    final settingsProvider = Provider.of<SettingsProvider>(context, listen: false);
    final dailyLimit = await TimeBankManager.getDailyLimitMinutes();
    final pushupMinutesPerRep = await TimeBankManager.getPushupMinutesPerRep();

    setState(() {
      _dailyLimitController.text = dailyLimit.toString();
      _pushupMinutesController.text = pushupMinutesPerRep.toStringAsFixed(2);
      _isLoading = false;
    });
  }

  void _saveSettings() async {
    final dailyLimit = int.tryParse(_dailyLimitController.text);
    final pushupMinutes = double.tryParse(_pushupMinutesController.text);

    if (dailyLimit == null || dailyLimit <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid daily limit (greater than 0)')),
      );
      return;
    }

    if (pushupMinutes == null || pushupMinutes <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid pushup conversion rate (greater than 0)')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final settingsProvider = Provider.of<SettingsProvider>(context, listen: false);
      
      // Save daily limit
      await settingsProvider.setDailyLimitMinutes(dailyLimit);
      
      // Save pushup conversion rate
      await TimeBankManager.setPushupMinutesPerRep(pushupMinutes);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Settings saved successfully!')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error saving settings: $e')),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _dailyLimitController.dispose();
    _pushupMinutesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: Colors.blue,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Daily Starting Limit',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _dailyLimitController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Minutes',
                hintText: 'Enter daily starting limit in minutes',
                border: OutlineInputBorder(),
                suffixText: 'minutes',
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Pushup Conversion Rate',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _pushupMinutesController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Minutes per pushup',
                hintText: 'Enter minutes earned per pushup',
                border: OutlineInputBorder(),
                suffixText: 'minutes per pushup',
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _saveSettings,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                        'Save Settings',
                        style: TextStyle(fontSize: 16, color: Colors.white),
                      ),
              ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Current Settings:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text('Daily limit: ${_dailyLimitController.text} minutes'),
                  Text('1 pushup = ${_pushupMinutesController.text} minutes'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}