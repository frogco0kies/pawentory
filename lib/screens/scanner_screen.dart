import 'dart:async';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../services/firebase_service.dart';
import '../services/inventory_service.dart';

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  final MobileScannerController _scannerController = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );

  bool _isScanned = false;
  bool _isLoading = false;
  bool _isMirrored = false; // Mirror/invert camera toggle for front/desktop webcams
  String _scannedBarcode = '';
  String _lastDetectedBarcode = '';
  Timer? _detectTimer;
  String? _productImageUrl;
  int _scannedQty = 1;
  bool _isExisting = false;
  String _selectedTypeLabel = 'Donation'; // 'Donation' or 'Self'

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _categoryController = TextEditingController(text: 'General');
  final TextEditingController _priceController = TextEditingController(text: '10.00');
  final TextEditingController _unitController = TextEditingController(text: 'units');

  @override
  void dispose() {
    _detectTimer?.cancel();
    _scannerController.dispose();
    _nameController.dispose();
    _categoryController.dispose();
    _priceController.dispose();
    _unitController.dispose();
    super.dispose();
  }

  void _onBarcodeDetected(String rawValue) {
    final clean = rawValue.trim();
    if (clean.isEmpty) return;

    _detectTimer?.cancel();
    setState(() {
      _lastDetectedBarcode = clean;
    });

    // Auto-clear detected barcode if item is removed from frame for 2.5s
    _detectTimer = Timer(const Duration(milliseconds: 2500), () {
      if (mounted) {
        setState(() {
          _lastDetectedBarcode = '';
        });
      }
    });
  }

  void _clearDetectedBarcode() {
    _detectTimer?.cancel();
    setState(() {
      _lastDetectedBarcode = '';
    });
  }

  Future<void> _processBarcode(String barcode) async {
    final cleanBarcode = barcode.trim();
    if (cleanBarcode.isEmpty || _isLoading || _isScanned) return;

    _detectTimer?.cancel();
    setState(() {
      _isLoading = true;
      _scannedBarcode = cleanBarcode;
      _productImageUrl = null;
    });

    try {
      // 1. First check Firestore Database
      final existingItem = await FirebaseService().fetchItemByBarcode(cleanBarcode) ??
          InventoryService().getItemByBarcode(cleanBarcode);

      if (existingItem != null) {
        setState(() {
          _isExisting = true;
          _nameController.text = existingItem.name;
          _categoryController.text = existingItem.category;
          _unitController.text = existingItem.unit;
          _priceController.text = existingItem.priceRM.toStringAsFixed(2);
          _productImageUrl = existingItem.imageUrl;
          _isScanned = true;
          _isLoading = false;
        });
        return;
      }

      // 2. If not found in DB, fetch automatically from Open Food Facts API
      final apiResult = await FirebaseService().fetchProductFromOpenFoodFacts(cleanBarcode);

      setState(() {
        _isExisting = false;
        if (apiResult != null && apiResult['name'] != null) {
          _nameController.text = apiResult['name']!;
          if (apiResult['category'] != null) {
            _categoryController.text = apiResult['category']!;
          }
          if (apiResult['imageUrl'] != null) {
            _productImageUrl = apiResult['imageUrl'];
          }
        } else {
          _nameController.text = ''; // Allow manual entry if barcode not in web API
        }
        _isScanned = true;
        _isLoading = false;
      });
    } catch (_) {
      setState(() {
        _isExisting = false;
        _nameController.text = '';
        _isScanned = true;
        _isLoading = false;
      });
    }
  }

  void _showManualBarcodeInputDialog(BuildContext context, InventoryService service) {
    final controller = TextEditingController(text: '9555123456789');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Enter or Test Barcode'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Enter a barcode number to simulate camera scan:'),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: 'e.g. 9555123456789 or 3182550702157',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _processBarcode(controller.text);
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF483D8B)),
            child: const Text('Process Barcode', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _addToSpace(String spaceName) {
    final service = InventoryService();
    final name = _nameController.text.trim();
    final category = _categoryController.text.trim().isEmpty ? 'General' : _categoryController.text.trim();
    final price = double.tryParse(_priceController.text.trim()) ?? 10.0;
    final unit = _unitController.text.trim().isEmpty ? 'units' : _unitController.text.trim();

    final existingItems = service.getItemsForSpace(spaceName);
    final matchIndex = existingItems.indexWhere(
      (i) => (_scannedBarcode.isNotEmpty && i.barcode == _scannedBarcode) || i.name.toLowerCase() == name.toLowerCase(),
    );

    if (matchIndex != -1) {
      service.updateQuantity(existingItems[matchIndex].id, _scannedQty, typeLabel: _selectedTypeLabel);
    } else {
      service.addItem(
        name: name,
        barcode: _scannedBarcode,
        category: category,
        spaceName: spaceName,
        quantity: _scannedQty,
        unit: unit,
        priceRM: price,
        typeLabel: _selectedTypeLabel,
        imageUrl: _productImageUrl,
      );
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Saved $_scannedQty x $name ($_selectedTypeLabel) to $spaceName!')),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: InventoryService(),
      builder: (context, _) {
        final service = InventoryService();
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
            title: Text(
              service.tr('scan_item'),
              style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
            ),
            actions: [
              IconButton(
                icon: Icon(
                  _isMirrored ? Icons.flip : Icons.cameraswitch_outlined,
                  color: const Color(0xFF483D8B),
                ),
                tooltip: 'Flip / Invert Camera Mirror',
                onPressed: () {
                  setState(() {
                    _isMirrored = !_isMirrored;
                  });
                  _scannerController.switchCamera();
                },
              ),
              IconButton(
                icon: const Icon(Icons.keyboard, color: Color(0xFF483D8B)),
                tooltip: 'Manual Barcode Entry',
                onPressed: () => _showManualBarcodeInputDialog(context, service),
              ),
            ],
          ),
          body: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 480),
              padding: const EdgeInsets.all(24.0),
              child: _isLoading
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const CircularProgressIndicator(color: Color(0xFF483D8B)),
                        const SizedBox(height: 16),
                        Text(
                          'Looking up product info from API & DB...',
                          style: TextStyle(color: textColor, fontSize: 16),
                        ),
                      ],
                    )
                  : !_isScanned
                      ? _buildViewfinder(service, textColor, isDark)
                      : _buildScannedResult(service, textColor, isDark),
            ),
          ),
        );
      },
    );
  }

  Widget _buildViewfinder(InventoryService service, Color textColor, bool isDark) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          service.tr('point_camera'),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: textColor,
          ),
        ),
        const SizedBox(height: 16),

        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Container(
            width: 280,
            height: 320,
            decoration: BoxDecoration(
              border: Border.all(color: isDark ? Colors.white70 : Colors.black87, width: 1.5),
            ),
            child: Stack(
              children: [
                Transform.scale(
                  scaleX: _isMirrored ? -1.0 : 1.0,
                  child: MobileScanner(
                    controller: _scannerController,
                    onDetect: (barcodeCapture) {
                      final barcodes = barcodeCapture.barcodes;
                      for (final barcode in barcodes) {
                        final rawValue = barcode.rawValue;
                        if (rawValue != null && rawValue.trim().isNotEmpty) {
                          _onBarcodeDetected(rawValue);
                          break;
                        }
                      }
                    },
                  ),
                ),
                Positioned(
                  bottom: 20,
                  right: 20,
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: isDark ? Colors.white : Colors.black, width: 4),
                        right: BorderSide(color: isDark ? Colors.white : Colors.black, width: 4),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 20,
                  left: 20,
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(color: isDark ? Colors.white : Colors.black, width: 4),
                        left: BorderSide(color: isDark ? Colors.white : Colors.black, width: 4),
                      ),
                    ),
                  ),
                ),
                // Live Barcode Detection Banner inside camera frame with Clear Option
                if (_lastDetectedBarcode.isNotEmpty)
                  Positioned(
                    bottom: 12,
                    left: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.green.withValues(alpha: 0.95),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Detected: $_lastDetectedBarcode\nTap shutter button below to process',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11),
                            ),
                          ),
                          GestureDetector(
                            onTap: _clearDetectedBarcode,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(color: Colors.black26, shape: BoxShape.circle),
                              child: const Icon(Icons.close, color: Colors.white, size: 14),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                // Camera Mirror Invert Badge
                if (_isMirrored)
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text('Mirrored Camera', style: TextStyle(color: Colors.white, fontSize: 10)),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),

        // Camera Shutter Button
        GestureDetector(
          onTap: () {
            if (_lastDetectedBarcode.isNotEmpty) {
              _processBarcode(_lastDetectedBarcode);
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Point camera at a barcode, or tap keyboard icon at top right to enter manually.'),
                ),
              );
            }
          },
          child: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: const Color(0xFFFFC107),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.amber.withValues(alpha: 0.4),
                  blurRadius: 10,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: const Icon(Icons.camera_alt, size: 36, color: Color(0xFF483D8B)),
          ),
        ),
        const SizedBox(height: 12),
        Text('Tap shutter button to capture barcode', style: TextStyle(fontSize: 12, color: isDark ? Colors.grey[400] : Colors.grey[600])),

        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () => _showManualBarcodeInputDialog(context, service),
          icon: const Icon(Icons.edit, color: Color(0xFF483D8B)),
          label: const Text('Enter Barcode Manually / Test Scan', style: TextStyle(color: Color(0xFF483D8B))),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          ),
        ),
      ],
    );
  }

  Widget _buildScannedResult(InventoryService service, Color textColor, bool isDark) {
    final hasAutoName = _nameController.text.trim().isNotEmpty;

    return SingleChildScrollView(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: _isExisting ? Colors.amber[700] : const Color(0xFFE96423),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _isExisting ? Icons.check_circle_outline : Icons.add_circle_outline,
                  color: Colors.white,
                  size: 16,
                ),
                const SizedBox(width: 6),
                Text(
                  _isExisting
                      ? 'EXISTING ITEM (FOUND IN SHELTER DB)'
                      : (hasAutoName ? 'NEW ITEM (AUTO-FETCHED FROM WEB)' : 'NEW ITEM (MANUAL ENTRY)'),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'UPC Barcode: $_scannedBarcode',
            style: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[600], fontSize: 13),
          ),
          const SizedBox(height: 16),

          // Product Photo Frame Preview
          Container(
            width: 220,
            height: 160,
            decoration: BoxDecoration(
              border: Border.all(color: isDark ? Colors.grey[700]! : Colors.black87, width: 1.5),
              color: isDark ? const Color(0xFF242424) : Colors.grey[100],
              borderRadius: BorderRadius.circular(12),
            ),
            child: Stack(
              children: [
                Center(
                  child: _productImageUrl != null && _productImageUrl!.isNotEmpty
                      ? Image.network(
                          _productImageUrl!,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) => Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.inventory_2_outlined, size: 48, color: Colors.grey[400]),
                              const SizedBox(height: 6),
                              const Text('[photo]', style: TextStyle(color: Colors.grey, fontSize: 14)),
                            ],
                          ),
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.inventory_2_outlined, size: 48, color: Colors.grey[400]),
                            const SizedBox(height: 6),
                            const Text('[photo]', style: TextStyle(color: Colors.grey, fontSize: 14)),
                          ],
                        ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: _selectedTypeLabel == 'Donation' ? Colors.amber[700] : const Color(0xFF483D8B),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _selectedTypeLabel,
                      style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Product Name Input
          TextField(
            controller: _nameController,
            style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 18),
            decoration: InputDecoration(
              labelText: hasAutoName ? 'Product Name (Auto-fetched)' : 'Product Name',
              hintText: 'Enter product name...',
              labelStyle: TextStyle(color: isDark ? Colors.grey[400] : Colors.grey[600]),
              border: const OutlineInputBorder(),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
          ),
          const SizedBox(height: 14),

          // Category & Unit Row
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _categoryController,
                  style: TextStyle(color: textColor),
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _unitController,
                  style: TextStyle(color: textColor),
                  decoration: const InputDecoration(
                    labelText: 'Unit (e.g. cans)',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Price RM Input
          TextField(
            controller: _priceController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: TextStyle(color: textColor),
            decoration: const InputDecoration(
              labelText: 'Price (RM)',
              border: OutlineInputBorder(),
              contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
          ),
          const SizedBox(height: 20),

          // Stock Input Type (Donation vs Self/Purchase)
          Text('Stock Source / Input Type:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: textColor)),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(
                value: 'Donation',
                label: Text('Donation'),
                icon: Icon(Icons.volunteer_activism_outlined, size: 16),
              ),
              ButtonSegment(
                value: 'Self',
                label: Text('Self / Purchase'),
                icon: Icon(Icons.shopping_bag_outlined, size: 16),
              ),
            ],
            selected: {_selectedTypeLabel},
            onSelectionChanged: (val) {
              setState(() {
                _selectedTypeLabel = val.first;
              });
            },
            style: SegmentedButton.styleFrom(
              selectedBackgroundColor: _selectedTypeLabel == 'Donation' ? Colors.amber[700] : const Color(0xFF483D8B),
              selectedForegroundColor: Colors.white,
            ),
          ),
          const SizedBox(height: 20),

          // Quantity Adjuster
          Text(service.tr('quantity'), style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor)),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton.outlined(
                icon: Icon(Icons.remove, color: textColor),
                onPressed: () {
                  if (_scannedQty > 1) {
                    setState(() {
                      _scannedQty--;
                    });
                  }
                },
              ),
              Container(
                width: 60,
                height: 48,
                alignment: Alignment.center,
                margin: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey[400]!),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text('$_scannedQty', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor)),
              ),
              IconButton.outlined(
                icon: Icon(Icons.add, color: textColor),
                onPressed: () {
                  setState(() {
                    _scannedQty++;
                  });
                },
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Add to Space Button
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: () => _showSelectSpaceSheet(context, service),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF483D8B),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
              child: Text(
                service.tr('add_to_space'),
                style: const TextStyle(
                  fontSize: 16,
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          TextButton(
            onPressed: () {
              setState(() {
                _isScanned = false;
                _scannedBarcode = '';
                _lastDetectedBarcode = '';
                _productImageUrl = null;
              });
            },
            child: const Text('Scan Another Barcode', style: TextStyle(color: Color(0xFF483D8B))),
          ),
        ],
      ),
    );
  }

  void _showSelectSpaceSheet(BuildContext context, InventoryService service) {
    final spaces = service.spaces;
    final isDark = service.isDarkMode;

    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? const Color(0xFF242424) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              service.tr('select_a_space'),
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87),
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 16,
              runSpacing: 16,
              children: spaces.map((space) {
                return ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    _addToSpace(space);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF483D8B),
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(space, style: const TextStyle(color: Colors.white, fontSize: 16)),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
