import 'package:flutter/material.dart';
import 'firebase_service.dart';

enum UserRole { staff, volunteer }

class UserProfile {
  final String id;
  final String name;
  final UserRole role;
  final String? email;
  final String shelterId;
  final String shelterName;
  final bool isAdmin;

  UserProfile({
    required this.id,
    required this.name,
    required this.role,
    this.email,
    this.shelterId = 'default_shelter',
    this.shelterName = 'Pawentory Shelter',
    this.isAdmin = false,
  });

  String get roleLabel => isAdmin
      ? 'Shelter Admin'
      : role == UserRole.staff
      ? 'Staff'
      : 'Volunteer';
}



class InventoryItem {
  final String id;
  final String name;
  final String barcode;
  final String category;
  final String spaceName;
  int quantity;
  final String unit;
  final double priceRM;
  final String? note;
  final String? imageUrl;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  InventoryItem({
    required this.id,
    required this.name,
    this.barcode = '',
    required this.category,
    required this.spaceName,
    required this.quantity,
    required this.unit,
    required this.priceRM,
    this.note,
    this.imageUrl,
    this.createdAt,
    this.updatedAt,
  });

  double get totalValue => quantity * priceRM;
}

enum ActionType { gained, consumed }

class HistoryLog {
  final String id;
  final DateTime timestamp;
  final ActionType action;
  final String typeLabel; // e.g., 'Self' or 'Donation'
  final String itemName;
  final int quantity;
  final String userName;
  final UserRole userRole;
  final String spaceName;

  HistoryLog({
    required this.id,
    required this.timestamp,
    required this.action,
    required this.typeLabel,
    required this.itemName,
    required this.quantity,
    required this.userName,
    required this.userRole,
    required this.spaceName,
  });

  String get dateFormatted {
    final d = timestamp.day.toString().padLeft(2, '0');
    final m = timestamp.month.toString().padLeft(2, '0');
    final y = timestamp.year;
    return '$d/$m/$y';
  }
}

class AppNotification {
  final String id;
  final String title;
  final String message;
  final DateTime timestamp;
  final bool isWarning;

  AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.timestamp,
    this.isWarning = false,
  });
}

class InventoryService extends ChangeNotifier {
  // Singleton pattern for easy global app state access
  static final InventoryService _instance = InventoryService._internal();
  factory InventoryService() => _instance;
  InventoryService._internal();

  // Dark Mode Theme State (#171717 background)
  bool _isDarkMode = false;
  bool get isDarkMode => _isDarkMode;

  void toggleDarkMode() {
    _isDarkMode = !_isDarkMode;
    notifyListeners();
  }

  // Language & Localization State
  String _selectedLanguage = 'English';
  String get selectedLanguage => _selectedLanguage;

  void setLanguage(String lang) {
    _selectedLanguage = lang;
    notifyListeners();
  }

  // Multi-Language Translation Dictionary (EN, BM, ZH, TA)
  final Map<String, Map<String, String>> _translations = {
    'main_menu': {
      'English': 'Main Menu',
      'Bahasa Melayu': 'Menu Utama',
      '简体中文': '主菜单',
      'தமிழ்': 'முதன்மை மெனு',
    },
    'scan_item': {
      'English': 'Scan Item',
      'Bahasa Melayu': 'Imbas Barangan',
      '简体中文': '扫描物品',
      'தமிழ்': 'பொருளை ஸ்கேன் செய்',
    },
    'spaces': {
      'English': 'Spaces',
      'Bahasa Melayu': 'Ruang Simpanan',
      '简体中文': '存储空间',
      'தமிழ்': 'சேமிப்பு பகுதிகள்',
    },
    'history': {
      'English': 'History',
      'Bahasa Melayu': 'Sejarah Rekod',
      '简体中文': '历史记录',
      'தமிழ்': 'வரலாறு',
    },
    'settings': {
      'English': 'Settings',
      'Bahasa Melayu': 'Tetapan',
      '简体中文': '设置',
      'தமிழ்': 'அமைப்புகள்',
    },
    'notifications': {
      'English': 'Notifications',
      'Bahasa Melayu': 'Pemberitahuan',
      '简体中文': '通知消息',
      'தமிழ்': 'அறிவிப்புகள்',
    },
    'log_out': {
      'English': 'Log Out',
      'Bahasa Melayu': 'Log Keluar',
      '简体中文': '退出登录',
      'தமிழ்': 'வெளியேறு',
    },
    'dark_mode': {
      'English': 'Dark Mode',
      'Bahasa Melayu': 'Mod Gelap',
      '简体中文': '暗黑模式',
      'தமிழ்': 'இருண்ட பயன்முறை',
    },
    'language': {
      'English': 'Language',
      'Bahasa Melayu': 'Bahasa',
      '简体中文': '语言',
      'தமிழ்': 'மொழி',
    },
    'close': {
      'English': 'Close',
      'Bahasa Melayu': 'Tutup',
      '简体中文': '关闭',
      'தமிழ்': 'மூடு',
    },
    'cancel': {
      'English': 'Cancel',
      'Bahasa Melayu': 'Batal',
      '简体中文': '取消',
      'தமிழ்': 'ரத்து செய்',
    },
    'add': {
      'English': 'Add',
      'Bahasa Melayu': 'Tambah',
      '简体中文': '添加',
      'தமிழ்': 'சேர்',
    },
    'enter': {
      'English': 'Enter',
      'Bahasa Melayu': 'Masuk',
      '简体中文': '确认',
      'தமிழ்': 'உள்ளிடுக',
    },
    'add_to_space': {
      'English': 'Add to Space',
      'Bahasa Melayu': 'Tambah ke Ruang',
      '简体中文': '添加到空间',
      'தமிழ்': 'இடத்தைச் சேர்',
    },
    'summarise': {
      'English': 'Summarise',
      'Bahasa Melayu': 'Ringkasan',
      '简体中文': '汇总摘要',
      'தமிழ்': 'சுருக்கம்',
    },
    'point_camera': {
      'English': "Point the camera to the item's barcode",
      'Bahasa Melayu': 'Arahkan kamera ke kod bar barangan',
      '简体中文': '将摄像头对准物品条形码',
      'தமிழ்': 'கேமராவை பார்கோடில் காட்டவும்',
    },
    'scanned_from_scanner': {
      'English': 'Scanned from scanner:',
      'Bahasa Melayu': 'Diimbas daripada pengimbas:',
      '简体中文': '扫描结果：',
      'தமிழ்': 'ஸ்கேனரிலிருந்து ஸ்கேன் செய்யப்பட்டது:',
    },
    'quantity': {
      'English': 'Quantity:',
      'Bahasa Melayu': 'Kuantiti:',
      '简体中文': '数量：',
      'தமிழ்': 'அளவு:',
    },
    'select_a_space': {
      'English': 'Select a space',
      'Bahasa Melayu': 'Pilih ruang',
      '简体中文': '选择空间',
      'தமிழ்': 'இடத்தைத் தேர்ந்தெடுக்கவும்',
    },
    'new_item': {
      'English': 'New Item',
      'Bahasa Melayu': 'Barangan Baharu',
      '简体中文': '新物品',
      'தமிழ்': 'புதிய பொருள்',
    },
    'existing_item': {
      'English': 'Existing Item',
      'Bahasa Melayu': 'Barangan Sedia Ada',
      '简体中文': '现有物品',
      'தமிழ்': 'இருக்கும் பொருள்',
    },
    'consumed': {
      'English': 'Consumed',
      'Bahasa Melayu': 'Digunakan',
      '简体中文': '已消耗',
      'தமிழ்': 'பயன்படுத்தப்பட்டது',
    },
    'gained': {
      'English': 'Gained',
      'Bahasa Melayu': 'Diterima',
      '简体中文': '已增加',
      'தமிழ்': 'பெறப்பட்டது',
    },
    'logged_by': {
      'English': 'Logged by:',
      'Bahasa Melayu': 'Direkodkan oleh:',
      '简体中文': '记录人：',
      'தமிழ்': 'பதிவு செய்தவர்:',
    },
    'total_items': {
      'English': 'Total Items',
      'Bahasa Melayu': 'Jumlah Barangan',
      '简体中文': '物品总数',
      'தமிழ்': 'மொத்த பொருட்கள்',
    },
    'total_value': {
      'English': 'Total Value',
      'Bahasa Melayu': 'Jumlah Nilai',
      '简体中文': '总价值',
      'தமிழ்': 'மொத்த மதிப்பு',
    },
    'left': {
      'English': 'Left:',
      'Bahasa Melayu': 'Baki:',
      '简体中文': '剩余：',
      'தமிழ்': 'மீதம்:',
    },
    'add_item': {
      'English': 'Add Item',
      'Bahasa Melayu': 'Tambah Barangan',
      '简体中文': '添加物品',
      'தமிழ்': 'பொருளைச் சேர்',
    },
    'item': {
      'English': 'Item',
      'Bahasa Melayu': 'Barangan',
      '简体中文': '物品',
      'தமிழ்': 'பொருள்',
    },
    'quan': {
      'English': 'Quan.',
      'Bahasa Melayu': 'Kuantiti',
      '简体中文': '数量',
      'தமிழ்': 'அளவு',
    },
    'price_rm': {
      'English': 'Price(RM)',
      'Bahasa Melayu': 'Harga(RM)',
      '简体中文': '价格(RM)',
      'தமிழ்': 'விலை(RM)',
    },
    'audit_summary_report': {
      'English': 'Audit Summary Report',
      'Bahasa Melayu': 'Laporan Ringkasan Audit',
      '简体中文': '审计汇总报告',
      'தமிழ்': 'தணிக்கை சுருக்க அறிக்கை',
    },
    'select_timeframe': {
      'English': 'Select Timeframe:',
      'Bahasa Melayu': 'Pilih Tempoh Masa:',
      '简体中文': '选择时间段：',
      'தமிழ்': 'காலகட்டத்தைத் தேர்ந்தெடுக்கவும்:',
    },
    'this_month': {
      'English': 'July 2026',
      'Bahasa Melayu': 'Juli 2026',
      '简体中文': '2026年7月',
      'தமிழ்': 'சூலை 2026',
    },
    'this_year': {
      'English': '2026',
      'Bahasa Melayu': '2026',
      '简体中文': '2026年',
      'தமிழ்': '2026',
    },
    'all_time': {
      'English': 'All Time',
      'Bahasa Melayu': 'Semua Masa',
      '简体中文': '所有时间',
      'தமிழ்': 'எல்லா நேரமும்',
    },
    'total_audit_entries': {
      'English': 'Total Audit Log Entries:',
      'Bahasa Melayu': 'Jumlah Entri Rekod Audit:',
      '简体中文': '审计日志总数：',
      'தமிழ்': 'மொத்த தணிக்கை பதிவுகள்:',
    },
    'total_items_gained': {
      'English': 'Total Items Gained / Donated:',
      'Bahasa Melayu': 'Jumlah Barangan Diterima/Diderma:',
      '简体中文': '增加/捐赠物品总数：',
      'தமிழ்': 'மொத்த பெறப்பட்ட/நன்கொடை பொருட்கள்:',
    },
    'total_items_consumed': {
      'English': 'Total Items Consumed / Used:',
      'Bahasa Melayu': 'Jumlah Barangan Digunakan:',
      '简体中文': '消耗/使用物品总数：',
      'தமிழ்': 'மொத்த பயன்படுத்தப்பட்ட பொருட்கள்:',
    },
    'net_stock_change': {
      'English': 'Net Stock Change:',
      'Bahasa Melayu': 'Perubahan Bersih Stok:',
      '简体中文': '净库存变化：',
      'தமிழ்': 'நிகர பங்கு மாற்றம்:',
    },
    'download_pdf_report': {
      'English': 'Download PDF Report',
      'Bahasa Melayu': 'Muat Turun Laporan PDF',
      '简体中文': '下载PDF报告',
      'தமிழ்': 'PDF அறிக்கையைப் பதிவிறக்கவும்',
    },
    'inventory_summary': {
      'English': 'Inventory Summary',
      'Bahasa Melayu': 'Ringkasan Stok Barangan',
      '简体中文': '库存汇总',
      'தமிழ்': 'சரக்கு சுருக்கம்',
    },
    'total_unique_items': {
      'English': 'Total unique items:',
      'Bahasa Melayu': 'Jumlah jenis barangan:',
      '简体中文': '唯一物品总数：',
      'தமிழ்': 'மொத்த தனித்துவ பொருட்கள்:',
    },
    'total_stock_volume': {
      'English': 'Total stock volume:',
      'Bahasa Melayu': 'Jumlah kuantiti stok:',
      '简体中文': '库存总数量：',
      'தமிழ்': 'மொத்த பங்கு அளவு:',
    },
    'estimated_monetary_value': {
      'English': 'Estimated monetary value:',
      'Bahasa Melayu': 'Anggaran nilai kewangan:',
      '简体中文': '预估货币价值：',
      'தமிழ்': 'மதிப்பிடப்பட்ட பண மதிப்பு:',
    },
    'volunteer_roster': {
      'English': 'Volunteer Roster',
      'Bahasa Melayu': 'Senarai Sukarelawan',
      '简体中文': '志愿者名单',
      'தமிழ்': 'தன்னார்வலர் பட்டியல்',
    },
    'account': {
      'English': 'Account',
      'Bahasa Melayu': 'Akaun',
      '简体中文': '账户',
      'தமிழ்': 'கணக்கு',
    },
    'change_email': {
      'English': 'Change email',
      'Bahasa Melayu': 'Tukar e-mel',
      '简体中文': '更改邮箱',
      'தமிழ்': 'மின்னஞ்சலை மாற்றவும்',
    },
    'change_password': {
      'English': 'Change password',
      'Bahasa Melayu': 'Tukar kata laluan',
      '简体中文': '更改密码',
      'தமிழ்': 'கடவுச்சொல்லை மாற்றவும்',
    },
    'delete_account': {
      'English': 'Delete Account',
      'Bahasa Melayu': 'Padam Akaun',
      '简体中文': '删除账户',
      'தமிழ்': 'கணக்கை நீக்கவும்',
    },
  };

  String tr(String key) {
    return _translations[key]?[_selectedLanguage] ?? _translations[key]?['English'] ?? key;
  }

  // Registered Volunteers Roster
  final List<String> _registeredVolunteers = [];
  List<String> get registeredVolunteers => List.unmodifiable(_registeredVolunteers);

  bool isVolunteerRegistered(String name) {
    if (name.trim().isEmpty) return false;
    return _registeredVolunteers.any((v) => v.toLowerCase() == name.trim().toLowerCase());
  }

  void addVolunteer(String name) {
    final cleaned = name.trim();
    if (cleaned.isNotEmpty && !_registeredVolunteers.any((v) => v.toLowerCase() == cleaned.toLowerCase())) {
      _registeredVolunteers.add(cleaned);
      try {
        FirebaseService().addVolunteer(cleaned, shelterId: _currentUser.shelterId);
      } catch (_) {}
      notifyListeners();
    }
  }

  void removeVolunteer(String name) {
    _registeredVolunteers.removeWhere((v) => v.toLowerCase() == name.trim().toLowerCase());
    try {
      FirebaseService().removeVolunteer(name, shelterId: _currentUser.shelterId);
    } catch (_) {}
    notifyListeners();
  }

  // Active User Profile
  UserProfile _currentUser = UserProfile(
    id: '1',
    name: 'Sarah',
    role: UserRole.volunteer,
  );

  UserProfile get currentUser => _currentUser;

  void setCurrentUser(
      String name,
      UserRole role, {
        String? shelterId,
        String? shelterName,
        bool isAdmin = false,
      }) {
    _currentUser = UserProfile(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name.trim().isEmpty
          ? (role == UserRole.staff ? 'Staff User' : 'Volunteer')
          : name.trim(),
      role: role,
      shelterId: shelterId ?? _currentUser.shelterId,
      shelterName: shelterName ?? _currentUser.shelterName,
      isAdmin: isAdmin,
    );

    notifyListeners();
  }
  // Clear/reset state for fresh shelter registration
  void resetToEmptyShelter() {
    _spaces.clear();
    _items.clear();
    _historyLogs.clear();
    _registeredVolunteers.clear();
    notifyListeners();
  }

  // Optional: Seed Sample Demo Data for Evaluator Testing
  void seedSampleData() {
    if (!_spaces.contains('Pantry')) addSpace('Pantry');
    if (!_spaces.contains('Medicine Cabinet')) addSpace('Medicine Cabinet');

    if (_items.isEmpty) {
      _items.addAll([
        InventoryItem(
          id: 'item_1',
          name: 'Pro Balance Sensitive 5kg',
          category: 'Food',
          spaceName: 'Pantry',
          quantity: 20,
          unit: 'bags',
          priceRM: 90.00,
          imageUrl: 'https://images.openfoodfacts.org/images/products/318/255/070/2157/front_en.13.400.jpg',
        ),
        InventoryItem(
          id: 'item_2',
          name: "Cindy's Recipe Tuna 100g",
          category: 'Canned Food',
          spaceName: 'Pantry',
          quantity: 20,
          unit: 'cans',
          priceRM: 3.29,
          imageUrl: 'https://images.openfoodfacts.org/images/products/318/255/070/2157/front_en.13.400.jpg',
        ),
        InventoryItem(
          id: 'item_5',
          name: 'Deworming Tablets',
          category: 'Medicine',
          spaceName: 'Medicine Cabinet',
          quantity: 3,
          unit: 'boxes',
          priceRM: 15.00,
          note: 'Expires in 5 days',
          imageUrl: 'https://images.openfoodfacts.org/images/products/318/255/070/2157/front_en.13.400.jpg',
        ),
      ]);
    }
    notifyListeners();
  }

  // Spaces List (Starts EMPTY for new shelter registrations)
  final List<String> _spaces = [];
  List<String> get spaces => List.unmodifiable(_spaces);

  void addSpace(String name) {
    if (name.trim().isNotEmpty && !_spaces.contains(name.trim())) {
      _spaces.add(name.trim());
      try {
        FirebaseService().addSpace(name.trim(), shelterId: _currentUser.shelterId);
      } catch (_) {}
      notifyListeners();
    }
  }

  // Inventory Items List (Starts EMPTY for new shelter registrations)
  final List<InventoryItem> _items = [];

  List<InventoryItem> get items => List.unmodifiable(_items);

  List<InventoryItem> getItemsForSpace(String spaceName) {
    return _items.where((item) => item.spaceName == spaceName).toList();
  }

  double getTotalValueForSpace(String spaceName) {
    return getItemsForSpace(spaceName).fold(0.0, (sum, item) => sum + item.totalValue);
  }

  int getTotalUnitsForSpace(String spaceName) {
    return getItemsForSpace(spaceName).fold(0, (sum, item) => sum + item.quantity);
  }

  // Dynamic Notifications Center (Low Stock & Expiration Alerts)
  List<AppNotification> get notifications {
    final list = <AppNotification>[];

    // Expiration alerts
    for (final item in _items.where((i) => i.note != null && i.note!.contains('Expires'))) {
      list.add(
        AppNotification(
          id: 'exp_${item.id}',
          title: 'Expiration Alert: ${item.name}',
          message: '${item.name} (${item.spaceName}) - ${item.note}. Please inspect stock.',
          timestamp: DateTime.now(),
          isWarning: true,
        ),
      );
    }

    // Low stock alerts (<= 5 units)
    for (final item in _items.where((i) => i.quantity <= 5)) {
      list.add(
        AppNotification(
          id: 'low_${item.id}',
          title: 'Low Stock Alert: ${item.name}',
          message: 'Only ${item.quantity} ${item.unit} remaining in ${item.spaceName}. Consider restocking.',
          timestamp: DateTime.now(),
          isWarning: true,
        ),
      );
    }

    return list;
  }

  // Audit Logs (Starts EMPTY for new shelter registrations)
  final List<HistoryLog> _historyLogs = [];

  List<HistoryLog> get historyLogs => List.unmodifiable(_historyLogs);

  // Update item quantity and record audit log entry
  void updateQuantity(String itemId, int delta, {String typeLabel = 'Self'}) {
    final index = _items.indexWhere((i) => i.id == itemId);
    if (index != -1) {
      final item = _items[index];
      item.quantity = (item.quantity + delta).clamp(0, 99999);

      // Record local audit history log
      _historyLogs.insert(
        0,
        HistoryLog(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          timestamp: DateTime.now(),
          action: delta >= 0 ? ActionType.gained : ActionType.consumed,
          typeLabel: typeLabel,
          itemName: item.name,
          quantity: delta.abs(),
          userName: _currentUser.name,
          userRole: _currentUser.role,
          spaceName: item.spaceName,
        ),
      );

      // Write to Firebase Firestore
      try {
        FirebaseService().updateItemQuantity(itemId, item.quantity);
        FirebaseService().recordAuditLog(
          action: delta >= 0 ? ActionType.gained : ActionType.consumed,
          typeLabel: typeLabel,
          itemName: item.name,
          quantity: delta.abs(),
          userName: _currentUser.name,
          userRole: _currentUser.role,
          spaceName: item.spaceName,
        );
      } catch (_) {}

      notifyListeners();
    }
  }

  InventoryItem? getItemByBarcode(String barcode) {
    if (barcode.trim().isEmpty) return null;
    final idx = _items.indexWhere((item) => item.barcode == barcode.trim());
    return idx != -1 ? _items[idx] : null;
  }

  // Add new item to space
  void addItem({
    required String name,
    String barcode = '',
    required String category,
    required String spaceName,
    required int quantity,
    required String unit,
    required double priceRM,
    String typeLabel = 'Self',
    String? imageUrl,
  }) {
    final newItem = InventoryItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      barcode: barcode,
      category: category,
      spaceName: spaceName,
      quantity: quantity,
      unit: unit,
      priceRM: priceRM,
      imageUrl: imageUrl,
    );
    _items.add(newItem);

    // Record audit history log
    _historyLogs.insert(
      0,
      HistoryLog(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        timestamp: DateTime.now(),
        action: ActionType.gained,
        typeLabel: typeLabel,
        itemName: name,
        quantity: quantity,
        userName: _currentUser.name,
        userRole: _currentUser.role,
        spaceName: spaceName,
      ),
    );

    // Write to Firebase Firestore
    try {
      FirebaseService().addItem(
        name: name,
        barcode: barcode,
        category: category,
        spaceName: spaceName,
        quantity: quantity,
        unit: unit,
        priceRM: priceRM,
        imageUrl: imageUrl,
        shelterId: _currentUser.shelterId,
      );
      FirebaseService().recordAuditLog(
        action: ActionType.gained,
        typeLabel: typeLabel,
        itemName: name,
        quantity: quantity,
        userName: _currentUser.name,
        userRole: _currentUser.role,
        spaceName: spaceName,
        shelterId: _currentUser.shelterId,
      );
    } catch (_) {}

    notifyListeners();
  }

  void updateItemDetails({
    required String id,
    required String name,
    required String category,
    required String spaceName,
    required String unit,
    required double priceRM,
    String? note,
  }) {
    final idx = _items.indexWhere((i) => i.id == id);
    if (idx != -1) {
      final old = _items[idx];
      _items[idx] = InventoryItem(
        id: id,
        name: name,
        barcode: old.barcode,
        category: category,
        spaceName: spaceName,
        quantity: old.quantity,
        unit: unit,
        priceRM: priceRM,
        note: note,
        imageUrl: old.imageUrl,
        createdAt: old.createdAt,
        updatedAt: DateTime.now(),
      );

      try {
        FirebaseService().updateItemDetails(
          id: id,
          name: name,
          category: category,
          spaceName: spaceName,
          unit: unit,
          priceRM: priceRM,
          note: note,
        );
      } catch (_) {}

      notifyListeners();
    }
  }

  void deleteItem(String id) {
    _items.removeWhere((i) => i.id == id);
    try {
      FirebaseService().deleteItem(id);
    } catch (_) {}
    notifyListeners();
  }
}
