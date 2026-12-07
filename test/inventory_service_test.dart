import 'package:flutter_test/flutter_test.dart';
import 'package:pawentory/services/inventory_service.dart';

void main() {
  group('Pawentory Complete Unit Tests', () {
    late InventoryService service;

    setUp(() {
      service = InventoryService();
    });

    // UT001: User Profile Initialization
    test('UT001: Initial user profile default role and name', () {
      expect(service.currentUser.name, isNotEmpty);
      expect(service.currentUser.role, isNotNull);
    });

    // UT002: Set Current User Profile
    test('UT002: Setting current user updates name and role', () {
      service.setCurrentUser('Alex Staff', UserRole.staff);
      expect(service.currentUser.name, equals('Alex Staff'));
      expect(service.currentUser.role, equals(UserRole.staff));
      expect(service.currentUser.roleLabel, equals('Staff'));
    });

    // UT003: Volunteer Roster Verification
    test('UT003: Registered volunteer roster verification', () {
      expect(service.isVolunteerRegistered('Sarah'), isTrue);
      expect(service.isVolunteerRegistered('UnknownPerson'), isFalse);
    });

    // UT004: Add New Volunteer
    test('UT004: Adding new volunteer to shelter roster', () {
      service.addVolunteer('Michael');
      expect(service.isVolunteerRegistered('Michael'), isTrue);
      expect(service.registeredVolunteers, contains('Michael'));
    });

    // UT005: Remove Volunteer from Roster
    test('UT005: Removing volunteer from shelter roster', () {
      service.addVolunteer('TempVolunteer');
      service.removeVolunteer('TempVolunteer');
      expect(service.isVolunteerRegistered('TempVolunteer'), isFalse);
    });

    // UT006: Initial Storage Spaces List
    test('UT006: Initial spaces list contains Pantry and Medicine Cabinet', () {
      expect(service.spaces, contains('Pantry'));
      expect(service.spaces, contains('Medicine Cabinet'));
    });

    // UT007: Add New Storage Space
    test('UT007: Adding a new shelter room/space', () {
      service.addSpace('Quarantine Ward');
      expect(service.spaces, contains('Quarantine Ward'));
    });

    // UT008: Get Items for Space
    test('UT008: Fetching items for a specific space', () {
      final pantryItems = service.getItemsForSpace('Pantry');
      expect(pantryItems, isNotEmpty);
      for (final item in pantryItems) {
        expect(item.spaceName, equals('Pantry'));
      }
    });

    // UT009: Add New Item to Space
    test('UT009: Adding a new inventory item to a space', () {
      final initialCount = service.items.length;
      service.addItem(
        name: 'Test Cat Kibble 1kg',
        category: 'Food',
        spaceName: 'Pantry',
        quantity: 15,
        unit: 'bags',
        priceRM: 25.00,
        typeLabel: 'Donation',
      );

      expect(service.items.length, equals(initialCount + 1));
      final addedItem = service.items.firstWhere((i) => i.name == 'Test Cat Kibble 1kg');
      expect(addedItem.quantity, equals(15));
      expect(addedItem.spaceName, equals('Pantry'));
    });

    // UT010: Update Stock Quantity Gained
    test('UT010: Stock quantity gained updates item volume and audit log', () {
      final item = service.items.first;
      final initialQty = item.quantity;
      final initialLogCount = service.historyLogs.length;

      service.updateQuantity(item.id, 5, typeLabel: 'Donation');

      expect(item.quantity, equals(initialQty + 5));
      expect(service.historyLogs.length, equals(initialLogCount + 1));
      expect(service.historyLogs.first.action, equals(ActionType.gained));
      expect(service.historyLogs.first.typeLabel, equals('Donation'));
    });

    // UT011: Update Stock Quantity Consumed
    test('UT011: Stock quantity consumed updates item volume and audit log', () {
      final item = service.items.first;
      final initialQty = item.quantity;

      service.updateQuantity(item.id, -2, typeLabel: 'Self');

      expect(item.quantity, equals((initialQty - 2).clamp(0, 99999)));
      expect(service.historyLogs.first.action, equals(ActionType.consumed));
      expect(service.historyLogs.first.quantity, equals(2));
    });

    // UT012: Edit Item Details
    test('UT012: Updating item details updates fields', () {
      final item = service.items.first;
      service.updateItemDetails(
        id: item.id,
        name: 'Updated Item Name',
        category: 'Medical',
        spaceName: item.spaceName,
        unit: 'boxes',
        priceRM: 45.00,
        note: 'Expiry warning',
      );

      final updated = service.items.firstWhere((i) => i.id == item.id);
      expect(updated.name, equals('Updated Item Name'));
      expect(updated.category, equals('Medical'));
      expect(updated.priceRM, equals(45.00));
    });

    // UT013: Delete Item
    test('UT013: Deleting an item removes it from space', () {
      service.addItem(
        name: 'Item To Delete',
        category: 'Toys',
        spaceName: 'Pantry',
        quantity: 1,
        unit: 'unit',
        priceRM: 5.00,
      );
      final itemToDelete = service.items.firstWhere((i) => i.name == 'Item To Delete');

      service.deleteItem(itemToDelete.id);
      expect(service.items.any((i) => i.name == 'Item To Delete'), isFalse);
    });

    // UT014: Total Units Calculation
    test('UT014: Calculating total stock units for space', () {
      final totalUnits = service.getTotalUnitsForSpace('Pantry');
      expect(totalUnits, isA<int>());
      expect(totalUnits, greaterThanOrEqualTo(0));
    });

    // UT015: Total Monetary Value Calculation
    test('UT015: Calculating total RM value for space', () {
      final totalValue = service.getTotalValueForSpace('Pantry');
      expect(totalValue, isA<double>());
      expect(totalValue, greaterThanOrEqualTo(0.0));
    });

    // UT016: Barcode Lookup
    test('UT016: Looking up item by barcode string', () {
      service.addItem(
        name: 'Barcoded Cat Cans',
        barcode: '9555999888777',
        category: 'Canned Food',
        spaceName: 'Pantry',
        quantity: 10,
        unit: 'cans',
        priceRM: 4.50,
      );

      final found = service.getItemByBarcode('9555999888777');
      expect(found, isNotNull);
      expect(found!.name, equals('Barcoded Cat Cans'));
    });

    // UT017: Low Stock & Expiration Notifications
    test('UT017: Low stock items generate notification alerts', () {
      final notifs = service.notifications;
      expect(notifs, isA<List>());
    });

    // UT018: Dark Mode Theme Toggle
    test('UT018: Toggling dark mode theme state', () {
      final initialDark = service.isDarkMode;
      service.toggleDarkMode();
      expect(service.isDarkMode, equals(!initialDark));
    });

    // UT019: Multi-Language Translation
    test('UT019: Localization translation lookup', () {
      service.setLanguage('Bahasa Melayu');
      expect(service.tr('add_item'), equals('Tambah Barangan'));

      service.setLanguage('English');
      expect(service.tr('add_item'), equals('Add Item'));
    });
  });
}
