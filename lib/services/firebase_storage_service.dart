import 'package:agroapp/models/admin/category.dart';
import 'package:agroapp/models/auth/app_user.dart';
import 'package:agroapp/models/client/client_order.dart';
import 'package:agroapp/models/client/payment.dart';
import 'package:agroapp/models/producer/Product.dart';
import 'package:agroapp/services/cloudinary_services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirebaseStorageService{

  static final _firestore = FirebaseFirestore.instance;
  static final _categoryRef = _firestore.collection('categories');
  static final _productRef = _firestore.collection('products');
  static final _userRef = _firestore.collection('users');
  static final _orderRef = FirebaseFirestore.instance.collection('orders');
  static final _paymentRef = FirebaseFirestore.instance.collection('payments');

  static String getNewId() {
    return _userRef.doc().id;
  }
  // Add new Email-Password
  static Future<UserCredential> registerUserWithEmail(String email, String password) async {
    final auth = FirebaseAuth.instance;
    final existingMethods = await auth.fetchSignInMethodsForEmail(email);

    if (existingMethods.isEmpty) {
      return await auth.createUserWithEmailAndPassword(email: email, password: password);
    } else {
      throw Exception('El correo ya está registrado en Auth.');
    }
  }

  // List User
  static Future<List<AppUser>> fetchUsers() async {
    final snapshot = await _userRef.get();
    return snapshot.docs.map((doc) => AppUser.fromMap(doc.data())).toList();
  }

  // Location
  static Future<Map<String, double>?> getProducerLocationByEmail(String email, {String role = 'Productor'}) async {

    if(role != 'Productor') {
      return null;
    }
    try {
      final snapshot = await _userRef
          .where('email', isEqualTo: email)
          .where('role', isEqualTo: role)
          .get();

      if (snapshot.docs.isEmpty) {
        return null;
      }

      final userData = snapshot.docs.first.data();
      final user = AppUser.fromMap(userData);

      if (user.hasLocation) {
        return {
          'latitude': user.latitude!,
          'longitude': user.longitude!,
        };
      }
      return null;

    } catch (e) {
      return null;
    }
  }

  static Future<void> addRegisterUser(AppUser user) async {
    final docRef = _userRef.doc(user.id);
    await docRef.set(user.toMap());
  }

  // Update User
  static Future<void> updateUser(AppUser user) async {
    final docRef = _userRef.doc(user.id);
    await docRef.update(user.toMap());
  }

  // Delete User
  static Future<void> deleteUser(String userId) async {
    await _userRef.doc(userId).delete();
  }

  // Get user by role
  static Future<int> getProducerCount() async {
    final query = await _userRef.where('role', isEqualTo: 'Productor').get();
    return query.docs.length;
  }

  static Future<List<AppUser>> getAllProducers() async {
    final query = await _userRef.where('role', isEqualTo: 'Productor').get();
    return query.docs
        .map((doc) => AppUser.fromMap(doc.data()))
        .toList();
  }

  // Count users
  static Future<int> getTotalUserCount() async {
    final query = await _userRef.get();
    return query.docs.length;
  }

  /* - - - - - - - - - - - - - - - - - - - - - - - - - - - */

  // Category - List
  static Future<List<Category>> fetchCategories() async {
    final snapshot = await _categoryRef.get();
    return snapshot.docs
        .map((doc) => Category.fromMap(doc.data()..['id'] = doc.id))
        .toList();
  }

  // Add
  static Future<void> addCategory(String name, String imageUrl) async {
    final docRef = _categoryRef.doc();
    await docRef.set({
      'id': docRef.id,
      'name': name,
      'imageUrl': imageUrl,
    });
  }
  // Update
  static Future<void> updateCategory(String id, String name, String imageUrl) async {
    await _categoryRef.doc(id).update({
      'name': name,
      'imageUrl': imageUrl,
    });
  }

  // Delete
  static Future<void> deleteCategory(String id) async {
    await _categoryRef.doc(id).delete();
  }

  // - -- - --- - - -----
  // Product
  static Future<List<Product>> fetchProductsByProducer(String producerEmail) async {
    final snapshot = await _productRef
        .where('producerEmail', isEqualTo: producerEmail)
        .get();
    return snapshot.docs.map((doc) {
      final data = doc.data();
      data['id'] = doc.id;
      return Product.fromMap(data);
    }).toList();
  }
  // To select in the modal
  static Future<List<String>> fetchCategoryNames() async {
    final snapshot = await _categoryRef.get();
    return snapshot.docs
        .map((doc) => doc.data()['name']?.toString() ?? '')
        .where((name) => name.isNotEmpty)
        .toList();
  }
 // Load for the client
  static Future<List<Product>> fetchProducts() async {
    final snapshot = await _productRef.get();
    return snapshot.docs.map((doc) {
      final data = doc.data();
      data['id'] = doc.id;
      return Product.fromMap(data);
    }).toList();
  }

  static Future<void> addProduct(Product product) async {
    await _productRef.doc(product.id).set(product.toMap());
  }

  static Future<void> updateProduct(Product product) async {
    await _productRef.doc(product.id).update(product.toMap());
  }

  static Future<void> deleteProduct(Product product) async {
    try {
      await _productRef.doc(product.id).delete();

      final publicId = CloudinaryService.extractPublicId(product.imageUrl);
      if (publicId != null && publicId.isNotEmpty) {
        await CloudinaryService.deleteImage(publicId);
      }
    } catch (e) {
      rethrow;
    }
  }

  // --- - -- --- -- - -- -- --- -- --- --- --
  // Oder
  static Future<void> saveOrder(ClientOrder order) async {
    await _orderRef.doc(order.id).set(order.toMap());
  }

  static Future<List<ClientOrder>> fetchOrdersByClient(String clientEmail) async {
    final snapshot = await _orderRef.where('clientEmail', isEqualTo: clientEmail).get();
    return snapshot.docs.map((doc) => ClientOrder.fromMap(doc.data())).toList();
  }

  static Future<void> updateOrderStatus(String orderId, String newStatus) async {
    await _orderRef.doc(orderId).update({'status': newStatus});
  }

  static Future<List<ClientOrder>> fetchOrdersByClientEmailAndStatus(String clientEmail, String status) async {
    final snapshot = await _orderRef
        .where('clientEmail', isEqualTo: clientEmail)
        .where('status', isEqualTo: status)
        .get();

    return snapshot.docs.map((doc) {
      final data = doc.data();
      data['id'] = doc.id;
      return ClientOrder.fromMap(data);
    }).toList();
  }
 // Client Home
  static Future<List<ClientOrder>> fetchOrdersByClientEmail(String clientEmail) async {
    final snapshot = await _orderRef
        .where('clientEmail', isEqualTo: clientEmail)
        .get();

    return snapshot.docs.map((doc) => ClientOrder.fromMap(doc.data())).toList();
  }

  // Client Home ´Mis Pedidos´
  static Future<List<Map<String, dynamic>>> getPurchasesSummaryByClient(String clientEmail) async {
    final orders = await fetchOrdersByClientEmail(clientEmail);

    final Map<String, Map<String, dynamic>> summaryMap = {};

    for (var order in orders) {
      if (!summaryMap.containsKey(order.productId)) {
        summaryMap[order.productId] = {
          'productId': order.productId,
          'productName': order.productName,
          'imageUrl': order.imageUrl,
          'quantity': 0,
          'unit': order.unit,
          'total': 0.0,
        };
      }

      summaryMap[order.productId]!['quantity'] += order.quantity;
      summaryMap[order.productId]!['total'] += order.total;
    }

    return summaryMap.values.toList();
  }

  // * - - - -- -  - - -- - - - - - -- *
  // Payment
  static Future<void> addPayment(Payment payment) async {
    await _paymentRef.doc(payment.id).set(payment.toMap());
  }

  static Future<List<Payment>> fetchPaymentsByOrderId(String orderId) async {
    final snapshot = await _paymentRef.where('orderId', isEqualTo: orderId).get();
    return snapshot.docs.map((doc) => Payment.fromMap(doc.data())).toList();
  }

  static Future<List<Payment>> fetchAllPayments() async {
    final snapshot = await _paymentRef.get();
    return snapshot.docs.map((doc) => Payment.fromMap(doc.data())).toList();
  }

  static Future<bool> updateOrder(ClientOrder order) async {
    try {
      await _orderRef.doc(order.id).update(order.toMap());
      return true;
    } catch (e) {
      return false;
    }
  }

  // Producer analytics screen
  static Future<List<Map<String, dynamic>>> getTopSellingProducts(int limit,
      {required String producerEmail}) async {
    final snapshot = await _orderRef.where('producerEmail', isEqualTo: producerEmail).get();
    final orders = snapshot.docs.map((doc) => ClientOrder.fromMap(doc.data())).toList();

    final Map<String, int> productCounts = {};
    final Map<String, String> productImages = {};

    for (var order in orders) {
      if (order.status == 'Pagado') {
        final productName = order.productName;
        productCounts[productName] = (productCounts[productName] ?? 0) + order.quantity;

        // Guarda la primera imagen encontrada de ese producto
        if (!productImages.containsKey(productName)) {
          productImages[productName] = order.imageUrl ?? '';
        }
      }
    }

    final sorted = productCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return sorted.take(limit).map((entry) {
      return {
        'productName': entry.key,
        'quantity': entry.value,
        'imageUrl': productImages[entry.key] ?? '',
      };
    }).toList();
  }


  // * -- - - - -- -- - -- - - -- - - -- - - - - - - -- - - - *
  static Future<List<ClientOrder>> fetchOrdersByStatusAndProducerEmail({
    required String status,
    required String producerEmail,
  }) async {
    final querySnapshot = await _orderRef
        .where('status', isEqualTo: status)
        .where('producerEmail', isEqualTo: producerEmail)
        .get();

    return querySnapshot.docs.map((doc) => ClientOrder.fromMap(doc.data())).toList();
  }

  static Future<Payment?> fetchPaymentByOrderId(String orderId) async {
    final snapshot = await _paymentRef.where('orderId', isEqualTo: orderId).limit(1).get();
    if (snapshot.docs.isNotEmpty) {
      return Payment.fromMap(snapshot.docs.first.data());
    }
    return null;
  }

}
