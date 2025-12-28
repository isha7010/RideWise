import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

class SafetySettingsPage extends StatefulWidget {
  const SafetySettingsPage({super.key});

  @override
  State<SafetySettingsPage> createState() => _SafetySettingsPageState();
}

class _SafetySettingsPageState extends State<SafetySettingsPage> {
  bool abuseDetectionEnabled = true;
  String confirmMethod = 'face'; // face | pin
  final TextEditingController pinController = TextEditingController();

  @override
  void dispose() {
    pinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryBlack,
      appBar: AppBar(title: const Text('Safety & Confirmation')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SwitchListTile(
            value: abuseDetectionEnabled,
            title: const Text('Abuse detection during rides', style: TextStyle(color: Colors.white)),
            subtitle: const Text('Flag abusive speech during a booked ride', style: TextStyle(color: Colors.white70)),
            onChanged: (v) => setState(() => abuseDetectionEnabled = v),
          ),
          const Divider(color: Colors.white12),
          const Text('Confirm ride on driver arrival', style: TextStyle(color: Colors.white70)),
          RadioListTile(
            value: 'face',
            groupValue: confirmMethod,
            onChanged: (v) => setState(() => confirmMethod = v as String),
            activeColor: AppColors.accentGreen,
            title: const Text('Face recognition (lightweight)', style: TextStyle(color: Colors.white)),
          ),
          RadioListTile(
            value: 'pin',
            groupValue: confirmMethod,
            onChanged: (v) => setState(() => confirmMethod = v as String),
            activeColor: AppColors.accentGreen,
            title: const Text('PIN confirmation', style: TextStyle(color: Colors.white)),
          ),
          if (confirmMethod == 'pin')
            TextField(
              controller: pinController,
              keyboardType: TextInputType.number,
              obscureText: true,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(hintText: 'Set 4-digit PIN'),
              maxLength: 4,
            ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, {
              'abuseDetection': abuseDetectionEnabled,
              'confirmMethod': confirmMethod,
              'pin': pinController.text,
            }),
            child: const Text('Save settings'),
          ),
        ],
      ),
    );
  }
}


