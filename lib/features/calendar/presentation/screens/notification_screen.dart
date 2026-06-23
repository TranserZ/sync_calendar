import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';

class NotificationScreen extends StatelessWidget {
  const NotificationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.cream,
      appBar: AppBar(
        title: const Text('알림', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.notifications_none_outlined, size: 64, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(
              '알림이 없어요',
              style: TextStyle(fontSize: 16, color: Colors.grey[400], fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }
}
