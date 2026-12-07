import 'package:flutter/material.dart';
import '../services/inventory_service.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: InventoryService(),
      builder: (context, _) {
        final service = InventoryService();
        final notifs = service.notifications;
        final isDark = service.isDarkMode;

        return Scaffold(
          backgroundColor: isDark ? const Color(0xFF171717) : Colors.white,
          appBar: AppBar(
            backgroundColor: isDark ? const Color(0xFF171717) : Colors.white,
            elevation: 0,
            leading: IconButton(
              icon: Icon(Icons.arrow_back, color: isDark ? Colors.white : const Color(0xFF483D8B)),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              service.tr('notifications'),
              style: TextStyle(
                color: isDark ? Colors.white : Colors.black87,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          body: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 480),
              padding: const EdgeInsets.all(16.0),
              child: notifs.isEmpty
                  ? Center(
                      child: Text(
                        'No active low-stock or expiration alerts!',
                        style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[600]),
                      ),
                    )
                  : ListView.builder(
                      itemCount: notifs.length,
                      itemBuilder: (context, index) {
                        final notif = notifs[index];

                        return Card(
                          elevation: 0,
                          margin: const EdgeInsets.only(bottom: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(
                              color: notif.title.contains('Expiration')
                                  ? Colors.orange
                                  : const Color(0xFF483D8B).withValues(alpha: 0.3),
                            ),
                          ),
                          color: isDark ? const Color(0xFF242424) : Colors.white,
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CircleAvatar(
                                  backgroundColor: notif.title.contains('Expiration')
                                      ? Colors.orange.withValues(alpha: 0.2)
                                      : const Color(0xFFE96423).withValues(alpha: 0.2),
                                  child: Icon(
                                    notif.title.contains('Expiration')
                                        ? Icons.timer_outlined
                                        : Icons.warning_amber_rounded,
                                    color: notif.title.contains('Expiration')
                                        ? Colors.orange[800]
                                        : const Color(0xFFE96423),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        notif.title,
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                          color: isDark ? Colors.white : Colors.black87,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        notif.message,
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: isDark ? Colors.grey[300] : Colors.grey[800],
                                          height: 1.3,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
        );
      },
    );
  }
}
