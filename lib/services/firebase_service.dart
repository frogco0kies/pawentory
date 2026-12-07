import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;
import 'inventory_service.dart';

class FirebaseService {
  static final FirebaseService _instance = FirebaseService._internal();
  factory FirebaseService() => _instance;
  FirebaseService._internal();

  FirebaseFirestore? _db;

  FirebaseFirestore get db {
    _db ??= FirebaseFirestore.instance;
    return _db!;
  }

  // Real-time Stream Listeners (Filtered by Shelter ID if provided)
  Stream<List<String>> getVolunteersStream(String? shelterId) {
    Query query = db.collection('volunteers');
    if (shelterId != null && shelterId.isNotEmpty) {
      query = query.where('shelter_id', isEqualTo: shelterId);
    }
    return query.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => (doc.data() as Map<String, dynamic>)['name'] as String).toList();
    });
  }

  Stream<List<String>> getSpacesStream(String? shelterId) {
    Query query = db.collection('spaces');
    if (shelterId != null && shelterId.isNotEmpty) {
      query = query.where('shelter_id', isEqualTo: shelterId);
    }
    return query.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => (doc.data() as Map<String, dynamic>)['name'] as String).toList();
    });
  }

  Stream<List<InventoryItem>> getItemsStream(String? shelterId) {
    Query query = db.collection('inventory');
    if (shelterId != null && shelterId.isNotEmpty) {
      query = query.where('shelter_id', isEqualTo: shelterId);
    }
    return query.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return InventoryItem(
          id: doc.id,
          name: data['name'] ?? '',
          barcode: data['barcode'] ?? '',
          category: data['category'] ?? '',
          spaceName: data['space_name'] ?? data['spaceName'] ?? '',
          quantity: (data['quantity'] as num?)?.toInt() ?? 0,
          unit: data['unit'] ?? 'units',
          priceRM: (data['priceRM'] as num?)?.toDouble() ?? 0.0,
          note: data['note'],
          imageUrl: data['imageUrl'],
          createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
          updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
        );
      }).toList();
    });
  }

  Stream<List<HistoryLog>> getHistoryLogsStream(String? shelterId) {
    Query query = db.collection('audit_logs');
    if (shelterId != null && shelterId.isNotEmpty) {
      query = query.where('shelter_id', isEqualTo: shelterId);
    }
    return query.orderBy('timestamp', descending: true).snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        final ts = (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now();

        return HistoryLog(
          id: doc.id,
          timestamp: ts,
          action: (data['action'] == 'gained') ? ActionType.gained : ActionType.consumed,
          typeLabel: data['typeLabel'] ?? 'Self',
          itemName: data['itemName'] ?? '',
          quantity: (data['quantity'] as num?)?.toInt() ?? 1,
          userName: data['user_name'] ?? data['userName'] ?? 'User',
          userRole: (data['user_role'] == 'staff' || data['userRole'] == 'staff') ? UserRole.staff : UserRole.volunteer,
          spaceName: data['space_name'] ?? data['spaceName'] ?? '',
        );
      }).toList();
    });
  }

  // Open Pet Food Facts & Open Food Facts API Barcode Product Lookup
  Future<Map<String, String>?> fetchProductFromOpenFoodFacts(String barcode) async {
    final cleanCode = barcode.trim();
    if (cleanCode.isEmpty) return null;

    // 1. Built-in Pet Supply Barcode Catalog with Web Image URLs
    final testCatalog = {
      '9555123456789': {
        'name': 'Royal Canin Adult Cat Food 2kg',
        'category': 'Food',
        'imageUrl': 'https://images.openfoodfacts.org/images/products/318/255/070/2157/front_en.13.400.jpg',
      },
      '123456789': {
        'name': "Cindy's Recipe Tuna 100g",
        'category': 'Canned Food',
        'imageUrl': 'https://images.openfoodfacts.org/images/products/318/255/070/2157/front_en.13.400.jpg',
      },
      '3182550702157': {
        'name': 'Royal Canin Fit 32 Cat Food',
        'category': 'Food',
        'imageUrl': 'https://images.openfoodfacts.org/images/products/318/255/070/2157/front_en.13.400.jpg',
      },
      '5449000000996': {
        'name': 'Coca-Cola Original 330ml',
        'category': 'Beverage',
        'imageUrl': 'https://images.openfoodfacts.org/images/products/544/900/000/0996/front_en.582.400.jpg',
      },
    };

    if (testCatalog.containsKey(cleanCode)) {
      return testCatalog[cleanCode];
    }

    // 2. Try Open Pet Food Facts API (dedicated for pet products)
    try {
      final petUrl = Uri.parse('https://world.openpetfoodfacts.org/api/v2/product/$cleanCode.json');
      final petResponse = await http.get(petUrl).timeout(const Duration(seconds: 3));
      if (petResponse.statusCode == 200) {
        final data = jsonDecode(petResponse.body);
        if (data['status'] == 1 && data['product'] != null) {
          final product = data['product'];
          final name = product['product_name'] ?? product['product_name_en'] ?? product['brands'];
          final img = product['image_front_url'] ?? product['image_url'] ?? product['image_small_url'] ?? '';
          if (name != null && name.toString().trim().isNotEmpty) {
            return {
              'name': name.toString().trim(),
              'category': 'Pet Food',
              'imageUrl': img.toString(),
            };
          }
        }
      }
    } catch (_) {}

    // 3. Try Open Food Facts API (for food/beverage/supplies)
    try {
      final url = Uri.parse('https://world.openfoodfacts.org/api/v2/product/$cleanCode.json');
      final response = await http.get(url).timeout(const Duration(seconds: 3));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == 1 && data['product'] != null) {
          final product = data['product'];
          final name = product['product_name'] ??
              product['product_name_en'] ??
              product['abbreviated_product_name'] ??
              product['brands'];
          final img = product['image_front_url'] ?? product['image_url'] ?? product['image_small_url'] ?? '';

          final categories = product['categories_tags'] as List?;
          String category = 'General';
          if (categories != null && categories.isNotEmpty) {
            category = categories.first.toString().replaceAll('en:', '').replaceAll('-', ' ');
            if (category.isNotEmpty) {
              category = category[0].toUpperCase() + category.substring(1);
            }
          }

          if (name != null && name.toString().trim().isNotEmpty) {
            return {
              'name': name.toString().trim(),
              'category': category,
              'imageUrl': img.toString(),
            };
          }
        }
      }
    } catch (_) {}
    return null;
  }

  // Lookup existing item by barcode in Firestore
  Future<InventoryItem?> fetchItemByBarcode(String barcode) async {
    final cleanCode = barcode.trim();
    if (cleanCode.isEmpty) return null;

    try {
      final snapshot = await db.collection('inventory').where('barcode', isEqualTo: cleanCode).limit(1).get();
      if (snapshot.docs.isNotEmpty) {
        final doc = snapshot.docs.first;
        final data = doc.data();
        return InventoryItem(
          id: doc.id,
          name: data['name'] ?? '',
          barcode: data['barcode'] ?? '',
          category: data['category'] ?? '',
          spaceName: data['spaceName'] ?? '',
          quantity: (data['quantity'] as num?)?.toInt() ?? 0,
          unit: data['unit'] ?? 'units',
          priceRM: (data['priceRM'] as num?)?.toDouble() ?? 0.0,
          note: data['note'],
          imageUrl: data['imageUrl'],
          createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
          updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
        );
      }
    } catch (_) {}
    return null;
  }

  // User Authentication & Firestore User Roster
  Future<UserProfile?> authenticateUser({
    required String nameOrEmail,
    required String password,
    required UserRole role,
  }) async {
    final cleanInput = nameOrEmail.trim().toLowerCase();
    if (cleanInput.isEmpty) return null;

    try {
      var snapshot = await db
          .collection('users')
          .where('role', isEqualTo: role == UserRole.staff ? 'staff' : 'volunteer')
          .get();

      // Auto-seed initial accounts if Firestore 'users' collection is currently empty
      if (snapshot.docs.isEmpty) {
        await ensureInitialSeedData();
        snapshot = await db
            .collection('users')
            .where('role', isEqualTo: role == UserRole.staff ? 'staff' : 'volunteer')
            .get();
      }

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final name = (data['name'] as String?)?.trim() ?? '';
        final email = (data['email'] as String?)?.trim() ?? '';
        final pwd = (data['password'] as String?) ?? '';
        final sName = (data['shelterName'] as String?) ?? 'Pawentory Shelter';
        final sId = (data['shelterId'] as String?) ?? 'default_shelter';

        if (role == UserRole.staff) {
          if ((email.toLowerCase() == cleanInput || name.toLowerCase() == cleanInput) &&
              (pwd == password || password.trim() == pwd)) {
            return UserProfile(
              id: doc.id,
              name: name,
              role: UserRole.staff,
              email: email,
              shelterId: sId,
              shelterName: sName,
            );
          }
        } else {
          if ((name.toLowerCase() == cleanInput || cleanInput == 'sarah') &&
              (pwd == password || pwd.isEmpty)) {
            return UserProfile(
              id: doc.id,
              name: name,
              role: UserRole.volunteer,
              shelterId: sId,
              shelterName: sName,
            );
          }
        }
      }
    } catch (_) {}

    // Guaranteed Admin and Volunteer credentials fallback (for Chrome Web & Initial Setup)
    if (role == UserRole.staff &&
        (cleanInput == 'staff admin' || cleanInput == 'admin@pawentory.com' || cleanInput == 'staff') &&
        (password == '123' || password == 'admin123')) {
      return UserProfile(
        id: 'seed_staff_admin',
        name: 'Staff Admin',
        role: UserRole.staff,
        email: 'admin@pawentory.com',
        shelterId: 'default_shelter',
        shelterName: 'Pawentory Shelter',
      );
    }

    if (role == UserRole.volunteer &&
        (cleanInput == 'sarah' || cleanInput == 'volunteer') &&
        (password == '123' || password.isEmpty)) {
      return UserProfile(
        id: 'seed_volunteer_sarah',
        name: 'Sarah',
        role: UserRole.volunteer,
        shelterId: 'default_shelter',
        shelterName: 'Pawentory Shelter',
      );
    }

    return null;
  }

  Future<void> ensureInitialSeedData() async {
    try {
      final userSnap = await db.collection('users').limit(1).get();
      if (userSnap.docs.isEmpty) {
        await registerUser(
          name: 'Staff Admin',
          email: 'admin@pawentory.com',
          password: '123',
          role: UserRole.staff,
          shelterName: 'Pawentory Central Shelter',
        );
        await registerUser(
          name: 'Sarah',
          password: '123',
          role: UserRole.volunteer,
          shelterName: 'Pawentory Central Shelter',
        );
      }
      // Spaces & Items left empty by default so new accounts start fresh
    } catch (_) {}
  }

  Future<void> registerUser({
    required String name,
    required UserRole role,
    String? email,
    String? password,
    String? shelterName,
  }) async {
    final cleanedName = name.trim();
    if (cleanedName.isEmpty) return;

    final sName = (shelterName != null && shelterName.trim().isNotEmpty)
        ? shelterName.trim()
        : 'Pawentory Shelter';
    final sId = sName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_');

    // 1. Create/Update Shelter document in 'shelters' collection
    await db.collection('shelters').doc(sId).set({
      'name': sName,
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    // 2. Create User document in 'users' collection
    await db.collection('users').add({
      'name': cleanedName,
      'role': role == UserRole.staff ? 'staff' : 'volunteer',
      'email': email?.trim(),
      'password': password,
      'shelter_id': sId,
      'shelter_name': sName,
      'createdAt': FieldValue.serverTimestamp(),
    });

    if (role == UserRole.volunteer) {
      await addVolunteer(cleanedName, shelterId: sId);
    }
  }

  // Write Operations
  Future<void> addVolunteer(String name, {String? shelterId}) async {
    final cleaned = name.trim();
    if (cleaned.isNotEmpty) {
      final sId = shelterId ?? 'default_shelter';
      await db.collection('volunteers').doc('${sId}_${cleaned.toLowerCase()}').set({
        'name': cleaned,
        'shelter_id': sId,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<void> removeVolunteer(String name, {String? shelterId}) async {
    final sId = shelterId ?? 'default_shelter';
    await db.collection('volunteers').doc('${sId}_${name.trim().toLowerCase()}').delete();
  }

  Future<void> addSpace(String name, {String? shelterId}) async {
    final cleaned = name.trim();
    if (cleaned.isNotEmpty) {
      final sId = shelterId ?? 'default_shelter';
      await db.collection('spaces').doc('${sId}_${cleaned.toLowerCase()}').set({
        'name': cleaned,
        'shelter_id': sId,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<void> updateItemQuantity(String itemId, int newQuantity) async {
    await db.collection('inventory').doc(itemId).update({
      'quantity': newQuantity,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateItemDetails({
    required String id,
    required String name,
    required String category,
    required String spaceName,
    required String unit,
    required double priceRM,
    String? note,
  }) async {
    await db.collection('inventory').doc(id).update({
      'name': name,
      'category': category,
      'space_name': spaceName,
      'unit': unit,
      'priceRM': priceRM,
      'note': note,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteItem(String id) async {
    await db.collection('inventory').doc(id).delete();
  }

  Future<String> addItem({
    required String name,
    String barcode = '',
    required String category,
    required String spaceName,
    required int quantity,
    required String unit,
    required double priceRM,
    String? note,
    String? imageUrl,
    String? shelterId,
  }) async {
    final ref = await db.collection('inventory').add({
      'name': name,
      'barcode': barcode.trim(),
      'category': category,
      'space_name': spaceName,
      'shelter_id': shelterId ?? 'default_shelter',
      'quantity': quantity,
      'unit': unit,
      'priceRM': priceRM,
      'note': note,
      'imageUrl': imageUrl ?? '',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<void> recordAuditLog({
    required ActionType action,
    required String typeLabel,
    required String itemName,
    required int quantity,
    required String userName,
    required UserRole userRole,
    required String spaceName,
    String? shelterId,
  }) async {
    await db.collection('audit_logs').add({
      'action': action == ActionType.gained ? 'gained' : 'consumed',
      'typeLabel': typeLabel,
      'itemName': itemName,
      'quantity': quantity,
      'user_name': userName,
      'user_role': userRole == UserRole.staff ? 'staff' : 'volunteer',
      'space_name': spaceName,
      'shelter_id': shelterId ?? 'default_shelter',
      'timestamp': FieldValue.serverTimestamp(),
    });
  }
}

Future<String> registerShelterAndAdmin({
  required String shelterName,
  required String adminName,
  required String email,
  required String uid,
}) async {
  final shelterRef = FirebaseFirestore.instance.collection('shelters').doc();
  final shelterId = shelterRef.id;

  await shelterRef.set({
    'id': shelterId,
    'name': shelterName.trim(),
    'createdByUid': uid,
    'createdAt': FieldValue.serverTimestamp(),
  });

  await FirebaseFirestore.instance.collection('users').doc(uid).set({
    'uid': uid,
    'name': adminName.trim(),
    'email': email.trim(),
    'role': 'admin', // Shelter creator/admin can add staff
    'isCreator': true,
    'shelterId': shelterId,
    'createdAt': FieldValue.serverTimestamp(),
  });

  return shelterId;
}

Future<void> addStaffToShelter({
  required String shelterId,
  required String staffName,
  required String staffEmail,
}) async {
  final normalizedEmail = staffEmail.trim().toLowerCase();

  // Optional: prevent duplicate staff email in the same shelter
  final existing = await FirebaseFirestore.instance
      .collection('users')
      .where('shelterId', isEqualTo: shelterId)
      .where('email', isEqualTo: normalizedEmail)
      .limit(1)
      .get();

  if (existing.docs.isNotEmpty) {
    throw Exception('This staff email is already assigned to your shelter.');
  }

  await FirebaseFirestore.instance.collection('users').add({
    'name': staffName.trim(),
    'email': normalizedEmail,
    'role': 'staff',
    'isCreator': false,
    'shelterId': shelterId,
    'status': 'invited', // Becomes 'active' once linked to Auth UID
    'createdAt': FieldValue.serverTimestamp(),
  });
}