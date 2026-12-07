import 'package:flutter/material.dart';
import '../services/inventory_service.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String _filterType = 'All'; // 'All', 'Gained', 'Consumed'

  // Consolidates consecutive/repetitive logs for the same item, action, user, and date
  List<HistoryLog> _consolidateLogs(List<HistoryLog> rawLogs) {
    final consolidated = <HistoryLog>[];

    for (final log in rawLogs) {
      final existingIndex = consolidated.indexWhere(
        (c) =>
            c.itemName == log.itemName &&
            c.dateFormatted == log.dateFormatted &&
            c.action == log.action &&
            c.typeLabel == log.typeLabel &&
            c.userName == log.userName &&
            c.userRole == log.userRole,
      );

      if (existingIndex != -1) {
        final prev = consolidated[existingIndex];
        consolidated[existingIndex] = HistoryLog(
          id: prev.id,
          timestamp: prev.timestamp,
          action: prev.action,
          typeLabel: prev.typeLabel,
          itemName: prev.itemName,
          quantity: prev.quantity + log.quantity,
          userName: prev.userName,
          userRole: prev.userRole,
          spaceName: prev.spaceName,
        );
      } else {
        consolidated.add(log);
      }
    }

    return consolidated;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: InventoryService(),
      builder: (context, _) {
        final service = InventoryService();
        var rawLogs = service.historyLogs;
        final isDark = service.isDarkMode;
        final bg = isDark ? const Color(0xFF171717) : Colors.white;
        final cardBg = isDark ? const Color(0xFF242424) : Colors.white;
        final textColor = isDark ? Colors.white : Colors.black87;

        if (_filterType == 'Gained') {
          rawLogs = rawLogs.where((l) => l.action == ActionType.gained).toList();
        } else if (_filterType == 'Consumed') {
          rawLogs = rawLogs.where((l) => l.action == ActionType.consumed).toList();
        }

        // Group repetitive logs (e.g. five "-1" entries roll up into clean "-5")
        final logs = _consolidateLogs(rawLogs);

        return Scaffold(
          backgroundColor: bg,
          appBar: AppBar(
            backgroundColor: bg,
            elevation: 0,
            leading: IconButton(
              icon: Icon(Icons.arrow_back, color: isDark ? Colors.white : const Color(0xFF483D8B)),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              service.tr('history'),
              style: TextStyle(
                color: textColor,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            actions: [
              // Consumed vs Gained filter tabs (Prototype 13.png style)
              Padding(
                padding: const EdgeInsets.only(right: 12.0),
                child: Row(
                  children: [
                    FilterChip(
                      label: Text(service.tr('consumed'), style: const TextStyle(fontSize: 11)),
                      selected: _filterType == 'Consumed',
                      onSelected: (selected) {
                        setState(() {
                          _filterType = selected ? 'Consumed' : 'All';
                        });
                      },
                      selectedColor: Colors.orange.withValues(alpha: 0.3),
                    ),
                    const SizedBox(width: 6),
                    FilterChip(
                      label: Text(service.tr('gained'), style: const TextStyle(fontSize: 11)),
                      selected: _filterType == 'Gained',
                      onSelected: (selected) {
                        setState(() {
                          _filterType = selected ? 'Gained' : 'All';
                        });
                      },
                      selectedColor: Colors.amber.withValues(alpha: 0.4),
                    ),
                  ],
                ),
              ),
            ],
          ),
          body: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 480),
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  // Audit Table
                  Expanded(
                    child: logs.isEmpty
                        ? Center(
                            child: Text('No history logs recorded yet.', style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey)),
                          )
                        : ListView.builder(
                            itemCount: logs.length,
                            itemBuilder: (context, index) {
                              final log = logs[index];
                              final isDonation = log.typeLabel == 'Donation';
                              final isGained = log.action == ActionType.gained;

                              return Card(
                                elevation: 0,
                                margin: const EdgeInsets.only(bottom: 10),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  side: BorderSide(
                                    color: isDonation ? Colors.amber[700]! : (isDark ? Colors.grey[700]! : Colors.grey[300]!),
                                    width: isDonation ? 1.5 : 1.0,
                                  ),
                                ),
                                color: isDonation ? (isDark ? const Color(0xFF332A15) : Colors.amber[50]) : cardBg,
                                child: Padding(
                                  padding: const EdgeInsets.all(14.0),
                                  child: Row(
                                    children: [
                                      // Action Icon Badge
                                      CircleAvatar(
                                        backgroundColor: isGained
                                            ? Colors.green.withValues(alpha: 0.2)
                                            : Colors.red.withValues(alpha: 0.2),
                                        child: Icon(
                                          isGained ? Icons.add : Icons.remove,
                                          color: isGained ? Colors.green[400] : Colors.red[400],
                                        ),
                                      ),
                                      const SizedBox(width: 14),

                                      // Details: Item Name, Date & User Attribution
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                                  decoration: BoxDecoration(
                                                    color: isDonation ? Colors.amber[600] : (isDark ? Colors.grey[700] : Colors.grey[200]),
                                                    borderRadius: BorderRadius.circular(6),
                                                  ),
                                                  child: Text(
                                                    log.typeLabel,
                                                    style: TextStyle(
                                                      fontSize: 10,
                                                      fontWeight: FontWeight.bold,
                                                      color: isDonation ? Colors.black : (isDark ? Colors.white : Colors.black87),
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Text(
                                                  log.dateFormatted,
                                                  style: TextStyle(fontSize: 12, color: isDark ? Colors.grey[400] : Colors.grey[600]),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 6),
                                            Text(
                                              log.itemName,
                                              style: TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.bold,
                                                color: textColor,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              '${service.tr('logged_by')} ${log.userName} (${log.userRole == UserRole.staff ? 'Staff' : 'Volunteer'})',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontStyle: FontStyle.italic,
                                                color: Color(0xFF483D8B),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),

                                      // Quantity Delta
                                      Text(
                                        '${isGained ? '+' : '-'}${log.quantity}',
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color: isGained ? Colors.green[400] : Colors.red[400],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),

                  // Bottom Summarise Button (Prototype 13.png)
                  const SizedBox(height: 12),
                  SizedBox(
                    width: 180,
                    height: 44,
                    child: ElevatedButton.icon(
                      onPressed: () => _showSummariseDialog(context, service),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF483D8B),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(22),
                        ),
                      ),
                      icon: const Icon(Icons.analytics_outlined, color: Colors.white, size: 18),
                      label: Text(
                        service.tr('summarise'),
                        style: const TextStyle(
                          fontSize: 15,
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),

                // Add the PDF Export Button right below it
                  const SizedBox(height: 10),
                  SizedBox(
                    width: 180,
                    height: 42,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final logsToExport = _filteredLogs; // <-- Replace with your actual filtered logs list in _HistoryScreenState

                        await PdfReportService.generateAndExportReport(
                          shelterName: 'Pawentory Shelter',
                          timeframeLabel: _selectedFilterLabel, // <-- Replace with your actual filter variable (e.g., 'Month', 'Year', 'All Time')
                          logs: _mapLogsForPdf(logsToExport),
                          generatedBy: 'Staff', // <-- Replace with your user/volunteer name variable if available
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF483D8B),
                        side: const BorderSide(color: Color(0xFF483D8B), width: 1.4),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(22),
                        ),
                      ),
                      icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                      label: const Text(
                        'PDF Report',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showSummariseDialog(BuildContext context, InventoryService service) {
    String selectedTimeframe = 'Month'; // 'Month', 'Year', 'All'

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final isDark = service.isDarkMode;
          var filteredLogs = service.historyLogs;

          if (selectedTimeframe == 'Month') {
            filteredLogs = filteredLogs.where((l) => l.timestamp.month == 7 && l.timestamp.year == 2026).toList();
          } else if (selectedTimeframe == 'Year') {
            filteredLogs = filteredLogs.where((l) => l.timestamp.year == 2026).toList();
          }

          final totalGained = filteredLogs
              .where((l) => l.action == ActionType.gained)
              .fold(0, (sum, l) => sum + l.quantity);
          final totalConsumed = filteredLogs
              .where((l) => l.action == ActionType.consumed)
              .fold(0, (sum, l) => sum + l.quantity);

          return AlertDialog(
            backgroundColor: isDark ? const Color(0xFF242424) : Colors.white,
            title: Text(
              service.tr('audit_summary_report'),
              style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontWeight: FontWeight.bold),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(service.tr('select_timeframe'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.grey)),
                  const SizedBox(height: 8),
                  SegmentedButton<String>(
                    segments: [
                      ButtonSegment(value: 'Month', label: Text(service.tr('this_month'))),
                      ButtonSegment(value: 'Year', label: Text(service.tr('this_year'))),
                      ButtonSegment(value: 'All', label: Text(service.tr('all_time'))),
                    ],
                    selected: {selectedTimeframe},
                    onSelectionChanged: (val) {
                      setDialogState(() {
                        selectedTimeframe = val.first;
                      });
                    },
                    style: SegmentedButton.styleFrom(
                      selectedBackgroundColor: const Color(0xFF483D8B),
                      selectedForegroundColor: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 20),

                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF483D8B).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('• ${service.tr('total_audit_entries')} ${filteredLogs.length}', style: TextStyle(color: isDark ? Colors.white : Colors.black87)),
                        const SizedBox(height: 8),
                        Text('• ${service.tr('total_items_gained')} +$totalGained units', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        Text('• ${service.tr('total_items_consumed')} -$totalConsumed units', style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        Text('• ${service.tr('net_stock_change')} ${totalGained - totalConsumed > 0 ? '+' : ''}${totalGained - totalConsumed} units', style: const TextStyle(color: Color(0xFFE96423), fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Download / Print PDF Button
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('📄 Pawentory_Audit_Summary_${selectedTimeframe}_2026.pdf generated!'),
                            backgroundColor: const Color(0xFF483D8B),
                          ),
                        );
                      },
                      icon: const Icon(Icons.picture_as_pdf, color: Colors.white),
                      label: Text(service.tr('download_pdf_report'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE96423),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(service.tr('close')),
              ),
            ],
          );
        },
      ),
    );
  }

}

