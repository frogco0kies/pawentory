
import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;

import 'inventory_service.dart';

class FirebaseService {
  static final FirebaseService _instance =
  FirebaseService._internal();

  factory FirebaseService() => _instance;

  FirebaseService._internal();

  FirebaseFirestore? _db;

  FirebaseFirestore get db {
    _db ??= FirebaseFirestore.instance;
    return _db!;
  }

  // ==========================================
  // SHELTER ID HELPER
  // ==========================================

  String _resolveShelterId(
      Map<String, dynamic> data, {
        String fallback = 'default_shelter',
      }) {
    final snake = data['shelter_id']?.toString().trim();

    if (snake != null && snake.isNotEmpty) return snake;

    final camel = data['shelterId']?.toString().trim();

    if (camel != null && camel.isNotEmpty) return camel;

    return fallback;
  }

  // ==========================================
  // VOLUNTEER STREAM
  // ==========================================

  Stream<List<String>> getVolunteersStream(String? shelterId) {
    Query query = db.collection('volunteers');

    if (shelterId != null && shelterId.isNotEmpty) {
      query = query.where(
        'shelter_id',
        isEqualTo: shelterId,
      );
    }

    return query.snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return (data['name'] ?? '').toString();
      })
          .where((name) => name.isNotEmpty)
          .toList();
    });
  }

  // ==========================================
  // SPACE STREAM
  // ==========================================

  Stream<List<String>> getSpacesStream(String? shelterId) {
    Query query = db.collection('spaces');

    if (shelterId != null && shelterId.isNotEmpty) {
      query = query.where(
        'shelter_id',
        isEqualTo: shelterId,
      );
    }

    return query.snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return (data['name'] ?? '').toString();
      })
          .where((name) => name.isNotEmpty)
          .toList();
    });
  }

  // ==========================================
  // INVENTORY STREAM
  // ==========================================

  Stream<List<InventoryItem>> getItemsStream(String? shelterId) {
    Query query = db.collection('inventory');

    if (shelterId != null && shelterId.isNotEmpty) {
      query = query.where(
        'shelter_id',
        isEqualTo: shelterId,
      );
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

  // ==========================================
  // AUDIT HISTORY STREAM
  // ==========================================

  Stream<List<HistoryLog>> getHistoryLogsStream(String? shelterId) {
    Query query = db.collection('audit_logs');

    if (shelterId != null && shelterId.isNotEmpty) {
      query = query.where(
        'shelter_id',
        isEqualTo: shelterId,
      );
    }

    return query
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;

        final ts =
            (data['timestamp'] as Timestamp?)?.toDate() ??
                DateTime.now();

        final rawRole = (
            data['user_role'] ?? data['userRole'] ?? ''
        ).toString().toLowerCase();

        return HistoryLog(
          id: doc.id,
          timestamp: ts,
          action: data['action'] == 'gained'
              ? ActionType.gained
              : ActionType.consumed,
          typeLabel: data['typeLabel'] ?? 'Self',
          itemName: data['itemName'] ?? '',
          quantity: (data['quantity'] as num?)?.toInt() ?? 1,
          userName: data['user_name'] ?? data['userName'] ?? 'User',
          userRole: rawRole == 'staff'
              ? UserRole.staff
              : UserRole.volunteer,
          spaceName: data['space_name'] ?? data['spaceName'] ?? '',
        );
      }).toList();
    });
  }

// ==========================================
// BARCODE PRODUCT LOOKUP
// ==========================================

Future<Map<String, dynamic>?> fetchProductFromOpenFoodFacts(
String barcode,
) async {
final cleanCode = barcode.trim();

if (cleanCode.isEmpty) return null;

final testCatalog = {
'9555123456789': {
'name': 'Royal Canin Adult Cat Food 2kg',
'category': 'Food',
'imageUrl':
'https://images.openfoodfacts.org/images/products/318/255/070/2157/front_en.13.400.jpg',
},
'123456789': {
'name': "Cindy's Recipe Tuna 100g",
'category': 'Canned Food',
'imageUrl':
'https://images.openfoodfacts.org/images/products/318/255/070/2157/front_en.13.400.jpg',
},
'3182550702157': {
'name': 'Royal Canin Fit 32 Cat Food',
'category': 'Food',
'imageUrl':
'https://images.openfoodfacts.org/images/products/318/255/070/2157/front_en.13.400.jpg',
},
'5449000000996': {
'name': 'Coca-Cola Original 330ml',
'category': 'Beverage',
'imageUrl':
'https://images.openfoodfacts.org/images/products/544/900/000/0996/front_en.582.400.jpg',
},
};

if (testCatalog.containsKey(cleanCode)) {
return testCatalog[cleanCode];
}

// Open Pet Food Facts
try {
final petUrl = Uri.parse(
'https://world.openpetfoodfacts.org/api/v2/product/$cleanCode.json',
);

final petResponse = await http
.get(petUrl)
.timeout(const Duration(seconds: 3));

if (petResponse.statusCode == 200) {
final data = jsonDecode(petResponse.body);

if (data['status'] == 1 && data['product'] != null) {
final product = data['product'];

final name = product['product_name'] ??
product['product_name_en'] ??
product['brands'];

final img = product['image_front_url'] ??
product['image_url'] ??
product['image_small_url'] ??
'';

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

// Open Food Facts
try {
final url = Uri.parse(
'https://world.openfoodfacts.org/api/v2/product/$cleanCode.json',
);

final response = await http
.get(url)
.timeout(const Duration(seconds: 3));

if (response.statusCode == 200) {
final data = jsonDecode(response.body);

if (data['status'] == 1 && data['product'] != null) {
final product = data['product'];

final name = product['product_name'] ??
product['product_name_en'] ??
product['abbreviated_product_name'] ??
product['brands'];

final img = product['image_front_url'] ??
product['image_url'] ??
product['image_small_url'] ??
'';

final categories = product['categories_tags'] as List?;

String category = 'General';

if (categories != null && categories.isNotEmpty) {
category = categories.first
.toString()
.replaceAll('en:', '')
.replaceAll('-', ' ');

if (category.isNotEmpty) {
category = category[0].toUpperCase() +
category.substring(1);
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

// ==========================================
// FIND INVENTORY ITEM BY BARCODE
// ==========================================

Future<InventoryItem?> fetchItemByBarcode(String barcode) async {
final cleanCode = barcode.trim();

if (cleanCode.isEmpty) return null;

try {
final snapshot = await db
.collection('inventory')
.where('barcode', isEqualTo: cleanCode)
.limit(1)
.get();

if (snapshot.docs.isNotEmpty) {
final doc = snapshot.docs.first;
final data = doc.data();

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
}
} catch (_) {}

return null;
}

// ==========================================
// USER AUTHENTICATION
// ==========================================

  Future<UserProfile?> authenticateUser({
    required String nameOrEmail,
    required String password,
    required UserRole role,
  }) async {
    final cleanInput = nameOrEmail.trim().toLowerCase();

    if (cleanInput.isEmpty) return null;

    try {
      final roles = role == UserRole.staff
          ? ['staff', 'admin']
          : ['volunteer'];

      var snapshot = await db
          .collection('users')
          .where('role', whereIn: roles)
          .get();

      if (snapshot.docs.isEmpty) {
        await ensureInitialSeedData();

        snapshot = await db
            .collection('users')
            .where('role', whereIn: roles)
            .get();
      }

      for (final doc in snapshot.docs) {
        final data = doc.data();

        final name = (data['name'] ?? '').toString().trim();
        final email = (data['email'] ?? '').toString().trim();
        final pwd = (data['password'] ?? '').toString();

        final sName = (
            data['shelter_name'] ??
                data['shelterName'] ??
                'Pawentory Shelter'
        ).toString();

        final sId = _resolveShelterId(data);

        final storedRole = (data['role'] ?? '').toString().toLowerCase();

        final isAdmin = storedRole == 'admin' ||
            data['isCreator'] == true;

        if (role == UserRole.staff) {
          if ((email.toLowerCase() == cleanInput ||
              name.toLowerCase() == cleanInput) &&
              pwd == password) {
            return UserProfile(
              id: doc.id,
              name: name,
              role: UserRole.staff,
              email: email,
              shelterId: sId,
              shelterName: sName,
              isAdmin: isAdmin,
            );
          }
        } else {
          if (name.toLowerCase() == cleanInput &&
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
    } catch (e) {
      print('Authentication error: $e');
    }

    return null;
  }


// ==========================================
// INITIAL SEED DATA
// ==========================================

Future<void> ensureInitialSeedData() async {
try {
final userSnap = await db
.collection('users')
.limit(1)
.get();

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
} catch (_) {}
}

// ==========================================
// REGISTER USER
// ==========================================

  Future<void> registerUser({
    required String name,
    required UserRole role,
    String? email,
    String? password,
    String? shelterName,
    bool isAdmin = false,
  }) async {
    final cleanedName = name.trim();

    if (cleanedName.isEmpty) {
      throw Exception('Please enter a name.');
    }

    final sName = (shelterName != null &&
        shelterName.trim().isNotEmpty)
        ? shelterName.trim()
        : 'Pawentory Shelter';

    final sId = sName
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]'), '_');

    // Check whether the email is already registered.
    if (email != null && email.trim().isNotEmpty) {
      final existing = await db
          .collection('users')
          .where('email', isEqualTo: email.trim().toLowerCase())
          .limit(1)
          .get();

      if (existing.docs.isNotEmpty) {
        throw Exception('This email is already registered.');
      }
    }

    // Create shelter.
    await db.collection('shelters').doc(sId).set({
      'id': sId,
      'name': sName,
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    // Create user.
    await db.collection('users').add({
      'name': cleanedName,
      'role': isAdmin
          ? 'admin'
          : role == UserRole.staff
          ? 'staff'
          : 'volunteer',
      'isAdmin': isAdmin,
      'isCreator': isAdmin,
      'email': email?.trim().toLowerCase(),
      'password': password,
      'shelter_id': sId,
      'shelter_name': sName,
      'createdAt': FieldValue.serverTimestamp(),
    });

    if (role == UserRole.volunteer) {
      await addVolunteer(cleanedName, shelterId: sId);
    }
  }

// ==========================================
// CREATE SHELTER WITH ADMIN
// ==========================================

Future<String> createShelterWithAdmin({
required String shelterName,
required String adminName,
required String adminEmail,
required String uid,
}) async {
final shelterDoc = db.collection('shelters').doc();

final shelterId = shelterDoc.id;
final cleanShelterName = shelterName.trim();

await shelterDoc.set({
'id': shelterId,
'name': cleanShelterName,
'createdByUid': uid,
'createdAt': FieldValue.serverTimestamp(),
});

await db.collection('users').doc(uid).set({
'uid': uid,
'name': adminName.trim(),
'email': adminEmail.trim().toLowerCase(),
'role': 'admin',
'isCreator': true,
'shelter_id': shelterId,
'shelter_name': cleanShelterName,
'createdAt': FieldValue.serverTimestamp(),
});

return shelterId;
}

// ==========================================
// ADD STAFF TO SHELTER
// ==========================================


  Future<void> addShelterStaff({
    required String shelterId,
    required String shelterName,
    required String staffName,
    required String staffEmail,
    String password = '123',
  }) async {
    final cleanName = staffName.trim();
    final cleanEmail = staffEmail.trim().toLowerCase();
    final cleanPassword =
    password.trim().isEmpty ? '123' : password.trim();

    if (cleanName.isEmpty || cleanEmail.isEmpty) {
      throw Exception(
        'Please enter both staff name and email.',
      );
    }

    final existing = await db
        .collection('users')
        .where('shelter_id', isEqualTo: shelterId)
        .where('email', isEqualTo: cleanEmail)
        .limit(1)
        .get();

    if (existing.docs.isNotEmpty) {
      throw Exception(
        'This email is already registered under this shelter.',
      );
    }

    await db.collection('users').add({
      'name': cleanName,
      'email': cleanEmail,
      'password': cleanPassword,
      'role': 'staff',
      'isCreator': false,
      'shelter_id': shelterId,
      'shelter_name': shelterName.trim(),
      'status': 'active',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }


  // ==========================================
  // ADD VOLUNTEER
  // ==========================================

  Future<void> addVolunteer(
      String name, {
        String? shelterId,
      }) async {
    final cleaned = name.trim();

    if (cleaned.isNotEmpty) {
      final sId = shelterId ?? 'default_shelter';

      await db
          .collection('volunteers')
          .doc('${sId}_${cleaned.toLowerCase()}')
          .set({
        'name': cleaned,
        'shelter_id': sId,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  // ==========================================
  // REMOVE VOLUNTEER
  // ==========================================

  Future<void> removeVolunteer(
      String name, {
        String? shelterId,
      }) async {
    final sId = shelterId ?? 'default_shelter';

    await db
        .collection('volunteers')
        .doc('${sId}_${name.trim().toLowerCase()}')
        .delete();
  }

  // ==========================================
  // ADD SPACE
  // ==========================================

  Future<void> addSpace(
      String name, {
        String? shelterId,
      }) async {
    final cleaned = name.trim();

    if (cleaned.isNotEmpty) {
      final sId = shelterId ?? 'default_shelter';

      await db
          .collection('spaces')
          .doc('${sId}_${cleaned.toLowerCase()}')
          .set({
        'name': cleaned,
        'shelter_id': sId,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  // ==========================================
  // UPDATE INVENTORY QUANTITY
  // ==========================================

  Future<void> updateItemQuantity(
      String itemId,
      int newQuantity,
      ) async {
    await db.collection('inventory').doc(itemId).update({
      'quantity': newQuantity,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // ==========================================
  // UPDATE INVENTORY DETAILS
  // ==========================================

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

  // ==========================================
  // DELETE INVENTORY ITEM
  // ==========================================

  Future<void> deleteItem(String id) async {
    await db.collection('inventory').doc(id).delete();
  }

  // ==========================================
  // ADD INVENTORY ITEM
  // ==========================================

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

  // ==========================================
  // RECORD AUDIT LOG
  // ==========================================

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
      'action': action == ActionType.gained
          ? 'gained'
          : 'consumed',
      'typeLabel': typeLabel,
      'itemName': itemName,
      'quantity': quantity,
      'user_name': userName,
      'user_role': userRole == UserRole.staff
          ? 'staff'
          : 'volunteer',
      'space_name': spaceName,
      'shelter_id': shelterId ?? 'default_shelter',
      'timestamp': FieldValue.serverTimestamp(),
    });
  }
}

