import 'package:flutter/material.dart';
import '../services/inventory_service.dart';
import 'scanner_screen.dart';

class InventoryDetailScreen extends StatefulWidget {
  final String spaceName;

  const InventoryDetailScreen({super.key, required this.spaceName});

  @override
  State<InventoryDetailScreen> createState() => _InventoryDetailScreenState();
}

class _InventoryDetailScreenState extends State<InventoryDetailScreen> {
  bool _isTableView = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: InventoryService(),
      builder: (context, _) {
        final service = InventoryService();
        final items = service.getItemsForSpace(widget.spaceName);
        final totalUnits = service.getTotalUnitsForSpace(widget.spaceName);
        final totalRM = service.getTotalValueForSpace(widget.spaceName);
        final isDark = service.isDarkMode;
        final bg = isDark ? const Color(0xFF171717) : Colors.white;
        final cardBg = isDark ? const Color(0xFF242424) : Colors.white;
        final textColor = isDark ? Colors.white : Colors.black87;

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
              '${service.tr('spaces')} > ${widget.spaceName}',
              style: TextStyle(
                color: textColor,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            actions: [
              // View Toggle Button (Card vs Table)
              IconButton(
                icon: Icon(
                  _isTableView ? Icons.grid_view_outlined : Icons.table_chart_outlined,
                  color: const Color(0xFF483D8B),
                ),
                tooltip: _isTableView ? 'Switch to Card View' : 'Switch to Table View',
                onPressed: () {
                  setState(() {
                    _isTableView = !_isTableView;
                  });
                },
              ),
            ],
          ),
          body: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 480),
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
              child: Column(
                children: [
                  // Top Summary Dashboard Banner
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF483D8B).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFF483D8B).withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Column(
                          children: [
                            Text(
                              service.tr('total_items'),
                              style: TextStyle(fontSize: 12, color: isDark ? Colors.grey[400] : Colors.grey[600]),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '$totalUnits units',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF483D8B),
                              ),
                            ),
                          ],
                        ),
                        Container(height: 30, width: 1, color: Colors.grey[400]),
                        Column(
                          children: [
                            Text(
                              service.tr('total_value'),
                              style: TextStyle(fontSize: 12, color: isDark ? Colors.grey[400] : Colors.grey[600]),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'RM ${totalRM.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFFE96423),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Main Content: Card View or Table View
                  Expanded(
                    child: items.isEmpty
                        ? Center(
                            child: Text(
                              'No items in this space yet.\nTap + below to add an item.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey),
                            ),
                          )
                        : _isTableView
                            ? _buildTableView(service, items, isDark)
                            : _buildCardView(service, items, cardBg, textColor),
                  ),

                  // Bottom Quick Actions Bar
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.qr_code_scanner, size: 36, color: Color(0xFF483D8B)),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const ScannerScreen()),
                          );
                        },
                      ),
                      FloatingActionButton.extended(
                        onPressed: () => _showAddItemDialog(context, service),
                        backgroundColor: const Color(0xFF483D8B),
                        icon: const Icon(Icons.add, color: Colors.white),
                        label: Text(service.tr('add_item'), style: const TextStyle(color: Colors.white)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // Card View with Edit / Delete actions & Batch Quantity adjustment
  Widget _buildCardView(InventoryService service, List<InventoryItem> items, Color cardBg, Color textColor) {
    return ListView.builder(
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];

        return Card(
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: const Color(0xFF483D8B).withValues(alpha: 0.3),
              width: 1.0,
            ),
          ),
          color: cardBg,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Product Photo Thumbnail
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: service.isDarkMode ? const Color(0xFF1E1E1E) : Colors.grey[100],
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.grey.withValues(alpha: 0.3)),
                      ),
                      child: item.imageUrl != null && item.imageUrl!.isNotEmpty
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.network(
                                item.imageUrl!,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    const Icon(Icons.inventory_2_outlined, color: Color(0xFF483D8B), size: 26),
                              ),
                            )
                          : const Icon(Icons.inventory_2_outlined, color: Color(0xFF483D8B), size: 26),
                    ),
                    const SizedBox(width: 12),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.name,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: textColor,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.category,
                            style: TextStyle(fontSize: 12, color: service.isDarkMode ? Colors.grey[400] : Colors.grey[600]),
                          ),
                        ],
                      ),
                    ),
                    Row(
                      children: [
                        Text(
                          'RM ${item.priceRM.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFE96423),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.edit_outlined, size: 18, color: Color(0xFF483D8B)),
                          tooltip: 'Edit Item',
                          onPressed: () => _showEditItemSheet(context, service, item),
                        ),
                      ],
                    ),
                  ],
                ),
                if (item.note != null) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded, size: 14, color: Colors.orange),
                      const SizedBox(width: 4),
                      Text(
                        item.note!,
                        style: const TextStyle(fontSize: 12, color: Colors.orange, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${service.tr('left')} ${item.quantity} ${item.unit}',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF483D8B),
                      ),
                    ),
                    // Quantity Adjustment Controls (Opens dialog to prevent repetitive -1 logs)
                    Row(
                      children: [
                        IconButton.filledTonal(
                          icon: const Icon(Icons.remove, size: 18),
                          tooltip: 'Consume Stock',
                          onPressed: () => _showStockAdjustmentDialog(context, service, item, isGained: false),
                        ),
                        GestureDetector(
                          onTap: () => _showStockAdjustmentDialog(context, service, item, isGained: false),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8.0),
                            child: Text(
                              '${item.quantity}',
                              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textColor),
                            ),
                          ),
                        ),
                        IconButton.filledTonal(
                          icon: const Icon(Icons.add, size: 18),
                          tooltip: 'Add Stock (Donation/Purchase)',
                          onPressed: () => _showStockAdjustmentDialog(context, service, item, isGained: true),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Table View
  Widget _buildTableView(InventoryService service, List<InventoryItem> items, bool isDark) {
    final textColor = isDark ? Colors.white : Colors.black87;

    return SingleChildScrollView(
      child: Column(
        children: [
          Table(
            columnWidths: const {
              0: FlexColumnWidth(2.0),
              1: FlexColumnWidth(0.9),
              2: FlexColumnWidth(1.1),
              3: FlexColumnWidth(0.8),
            },
            border: TableBorder.all(color: isDark ? Colors.grey[700]! : Colors.grey[300]!, width: 1),
            children: [
              TableRow(
                decoration: const BoxDecoration(color: Color(0xFF483D8B)),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(10.0),
                    child: Text(service.tr('item'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(10.0),
                    child: Text(service.tr('quan'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(10.0),
                    child: Text(service.tr('price_rm'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                  const Padding(
                    padding: EdgeInsets.all(10.0),
                    child: Text('Edit', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              ...items.map(
                (item) => TableRow(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(10.0),
                      child: Text(item.name, style: TextStyle(fontSize: 13, color: textColor)),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(10.0),
                      child: Text('${item.quantity}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: textColor)),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(10.0),
                      child: Text(item.priceRM.toStringAsFixed(2), style: TextStyle(fontSize: 13, color: textColor)),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit, size: 16, color: Color(0xFF483D8B)),
                      onPressed: () => _showEditItemSheet(context, service, item),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () => _showSummariseModal(context, service, items),
            icon: const Icon(Icons.analytics_outlined, color: Colors.white),
            label: Text(service.tr('summarise'), style: const TextStyle(color: Colors.white)),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF483D8B),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  // Stock Adjustment Dialog (Allows entering exact delta like -5 or +10 to prevent repetitive -1 logs)
  void _showStockAdjustmentDialog(BuildContext context, InventoryService service, InventoryItem item, {required bool isGained}) {
    int qtyDelta = 1;
    String typeLabel = isGained ? 'Donation' : 'Self';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDlgState) => AlertDialog(
          title: Text(isGained ? 'Add Stock to ${item.name}' : 'Consume Stock of ${item.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Current Quantity: ${item.quantity} ${item.unit}'),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton.outlined(
                    icon: const Icon(Icons.remove),
                    onPressed: () {
                      if (qtyDelta > 1) {
                        setDlgState(() => qtyDelta--);
                      }
                    },
                  ),
                  Container(
                    width: 70,
                    height: 48,
                    alignment: Alignment.center,
                    margin: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(border: Border.all(color: Colors.grey[400]!)),
                    child: Text('$qtyDelta', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  ),
                  IconButton.outlined(
                    icon: const Icon(Icons.add),
                    onPressed: () => setDlgState(() => qtyDelta++),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (isGained) ...[
                const Text('Stock Source Type:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'Donation', label: Text('Donation')),
                    ButtonSegment(value: 'Self', label: Text('Purchase')),
                  ],
                  selected: {typeLabel},
                  onSelectionChanged: (val) => setDlgState(() => typeLabel = val.first),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () {
                final delta = isGained ? qtyDelta : -qtyDelta;
                service.updateQuantity(item.id, delta, typeLabel: typeLabel);
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Logged ${isGained ? "+" : ""}$delta ${item.name} ($typeLabel)')),
                );
              },
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF483D8B)),
              child: const Text('Confirm Log', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  // Edit Item Bottom Sheet Modal
  void _showEditItemSheet(BuildContext context, InventoryService service, InventoryItem item) {
    final nameCtrl = TextEditingController(text: item.name);
    final catCtrl = TextEditingController(text: item.category);
    final unitCtrl = TextEditingController(text: item.unit);
    final priceCtrl = TextEditingController(text: item.priceRM.toStringAsFixed(2));
    final noteCtrl = TextEditingController(text: item.note ?? '');
    String selectedSpace = item.spaceName;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: service.isDarkMode ? const Color(0xFF242424) : Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 24,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Edit Item Details', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF483D8B))),
                  IconButton(
                    icon: const Icon(Icons.delete_forever, color: Colors.red),
                    tooltip: 'Delete Item',
                    onPressed: () => _confirmDeleteItem(context, service, item),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Item Name', border: OutlineInputBorder())),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: TextField(controller: catCtrl, decoration: const InputDecoration(labelText: 'Category', border: OutlineInputBorder()))),
                  const SizedBox(width: 12),
                  Expanded(child: TextField(controller: unitCtrl, decoration: const InputDecoration(labelText: 'Unit', border: OutlineInputBorder()))),
                ],
              ),
              const SizedBox(height: 12),
              TextField(controller: priceCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Price (RM)', border: OutlineInputBorder())),
              const SizedBox(height: 12),
              TextField(controller: noteCtrl, decoration: const InputDecoration(labelText: 'Notes / Expiration (Optional)', border: OutlineInputBorder())),
              const SizedBox(height: 16),
              const Text('Space Location:', style: TextStyle(fontWeight: FontWeight.bold)),
              DropdownButton<String>(
                value: selectedSpace,
                isExpanded: true,
                items: service.spaces.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                onChanged: (val) {
                  if (val != null) {
                    selectedSpace = val;
                  }
                },
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () {
                    service.updateItemDetails(
                      id: item.id,
                      name: nameCtrl.text.trim(),
                      category: catCtrl.text.trim(),
                      spaceName: selectedSpace,
                      unit: unitCtrl.text.trim(),
                      priceRM: double.tryParse(priceCtrl.text) ?? item.priceRM,
                      note: noteCtrl.text.trim().isEmpty ? null : noteCtrl.text.trim(),
                    );
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Item updated successfully!')));
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF483D8B)),
                  child: const Text('Save Changes', style: TextStyle(color: Colors.white, fontSize: 16)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmDeleteItem(BuildContext context, InventoryService service, InventoryItem item) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Item'),
        content: Text('Are you sure you want to permanently delete "${item.name}" from ${item.spaceName}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Close edit sheet
              service.deleteItem(item.id);
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Deleted "${item.name}"')));
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showAddItemDialog(BuildContext context, InventoryService service) {
    final nameCtrl = TextEditingController();
    final catCtrl = TextEditingController(text: 'Food');
    final qtyCtrl = TextEditingController(text: '10');
    final unitCtrl = TextEditingController(text: 'bags');
    final priceCtrl = TextEditingController(text: '25.00');
    String typeLabel = 'Donation';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDlgState) => AlertDialog(
          title: Text(service.tr('add_item')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Item Name')),
                TextField(controller: catCtrl, decoration: const InputDecoration(labelText: 'Category')),
                TextField(controller: qtyCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Quantity')),
                TextField(controller: unitCtrl, decoration: const InputDecoration(labelText: 'Unit (e.g. bags/cans)')),
                TextField(controller: priceCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Price (RM)')),
                const SizedBox(height: 12),
                const Align(alignment: Alignment.centerLeft, child: Text('Input Type:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold))),
                const SizedBox(height: 6),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'Donation', label: Text('Donation')),
                    ButtonSegment(value: 'Self', label: Text('Purchase')),
                  ],
                  selected: {typeLabel},
                  onSelectionChanged: (val) => setDlgState(() => typeLabel = val.first),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: Text(service.tr('cancel'))),
            ElevatedButton(
              onPressed: () {
                if (nameCtrl.text.trim().isNotEmpty) {
                  service.addItem(
                    name: nameCtrl.text.trim(),
                    category: catCtrl.text.trim(),
                    spaceName: widget.spaceName,
                    quantity: int.tryParse(qtyCtrl.text) ?? 1,
                    unit: unitCtrl.text.trim(),
                    priceRM: double.tryParse(priceCtrl.text) ?? 0.0,
                    typeLabel: typeLabel,
                  );
                  Navigator.pop(context);
                }
              },
              child: Text(service.tr('add_item')),
            ),
          ],
        ),
      ),
    );
  }

  void _showSummariseModal(BuildContext context, InventoryService service, List<InventoryItem> items) {
    final isDark = service.isDarkMode;

    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? const Color(0xFF242424) : Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${widget.spaceName} ${service.tr('inventory_summary')}',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF483D8B)),
            ),
            const SizedBox(height: 16),
            Text('• ${service.tr('total_unique_items')} ${items.length}', style: TextStyle(color: isDark ? Colors.white : Colors.black87)),
            const SizedBox(height: 8),
            Text('• ${service.tr('total_stock_volume')} ${service.getTotalUnitsForSpace(widget.spaceName)} units', style: TextStyle(color: isDark ? Colors.white : Colors.black87)),
            const SizedBox(height: 8),
            Text('• ${service.tr('estimated_monetary_value')} RM ${service.getTotalValueForSpace(widget.spaceName).toStringAsFixed(2)}', style: TextStyle(color: isDark ? Colors.white : Colors.black87)),
            const SizedBox(height: 20),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: Text(service.tr('close')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
