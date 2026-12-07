import 'package:flutter/material.dart';
import '../services/inventory_service.dart';
import 'inventory_detail_screen.dart';

class SpacesScreen extends StatelessWidget {
  const SpacesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: InventoryService(),
      builder: (context, _) {
        final service = InventoryService();
        final spaces = service.spaces;
        final isDark = service.isDarkMode;
        final bg = isDark ? const Color(0xFF171717) : Colors.white;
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
            actions: [
              IconButton(
                icon: const Icon(Icons.add_box_outlined, color: Color(0xFF483D8B)),
                tooltip: 'Add Storage Space',
                onPressed: () {
                  _showAddSpaceDialog(context);
                },
              ),
            ],
          ),
          body: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 480),
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    service.tr('spaces'),
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 20),

                  if (spaces.isEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      margin: const EdgeInsets.only(bottom: 20),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF262626) : const Color(0xFFF0EDFF),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: const Color(0xFF483D8B).withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.info_outline, color: Color(0xFF483D8B)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'No storage spaces created yet. Tap the (+) card below to add your shelter\'s first space (e.g. Pantry, Ward A, Storage Room)!',
                              style: TextStyle(
                                fontSize: 13,
                                color: textColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  // Grid of Storage Zones (includes (+) Add Space Box for all users)
                  Expanded(
                    child: GridView.builder(
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 20,
                        mainAxisSpacing: 20,
                      ),
                      itemCount: spaces.length + 1,
                      itemBuilder: (context, index) {
                        if (index < spaces.length) {
                          final spaceName = spaces[index];
                          final itemCount = service.getItemsForSpace(spaceName).length;

                          return _buildSpaceCard(
                            context,
                            title: spaceName,
                            subtitle: '$itemCount items',
                            isAdd: false,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => InventoryDetailScreen(spaceName: spaceName),
                                ),
                              );
                            },
                          );
                        } else {
                          return _buildSpaceCard(
                            context,
                            title: 'Add Space',
                            subtitle: '',
                            isAdd: true,
                            onTap: () => _showAddSpaceDialog(context),
                          );
                        }
                      },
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

  Widget _buildSpaceCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required bool isAdd,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF483D8B),
          borderRadius: BorderRadius.circular(20),
        ),
        padding: const EdgeInsets.all(16),
        child: Center(
          child: isAdd
              ? const Icon(Icons.add, size: 48, color: Colors.white)
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        height: 1.2,
                      ),
                    ),
                    if (subtitle.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ],
                ),
        ),
      ),
    );
  }

  void _showAddSpaceDialog(BuildContext context) {
    final controller = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Storage Space'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'Space Name (e.g. Pantry, Ward A, Medicine Cabinet)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                InventoryService().addSpace(controller.text.trim());
                Navigator.pop(context);
              }
            },
            child: const Text('Add Space'),
          ),
        ],
      ),
    );
  }
}
