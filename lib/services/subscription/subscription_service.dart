import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:agroapp/models/auth/app_user.dart';
import 'package:agroapp/services/local_storage_service.dart';
import 'package:flutter/foundation.dart';

class SubscriptionService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static StreamSubscription<DocumentSnapshot>? _subscriptionListener;

  // Timer para polling como respaldo
  static Timer? _pollingTimer;
  static String? _currentUserId;
  static bool? _lastKnownStatus;

  // Stream controller para notificar cambios de suscripción
  static StreamController<bool>? _subscriptionStatusController;

  // Stream público para escuchar cambios
  static Stream<bool> get subscriptionStatusStream {
    _subscriptionStatusController ??= StreamController<bool>.broadcast();
    return _subscriptionStatusController!.stream;
  }

  // Método para asegurar que el controller esté disponible
  static void _ensureController() {
    if (_subscriptionStatusController == null || _subscriptionStatusController!.isClosed) {
      _subscriptionStatusController = StreamController<bool>.broadcast();
    }
  }

  static Future<void> startListening(String userId) async {
    try {
      await stopListening();
      _ensureController(); // Asegurar que el controller esté disponible

      _currentUserId = userId;
      _lastKnownStatus = null;

      _subscriptionListener = _firestore
          .collection('users')
          .doc(userId)
          .snapshots()
          .listen(
            (DocumentSnapshot snapshot) async {
          await _handleSnapshotChange(snapshot);
        },
        onError: (error) {
          _ensureController();
          if (!_subscriptionStatusController!.isClosed) {
            _subscriptionStatusController!.addError(error);
          }
        },
      );

      _startPolling(userId);

    } catch (e) {}
  }

  static void _startPolling(String userId) {
    _pollingTimer?.cancel();

    _pollingTimer = Timer.periodic(const Duration(seconds: 30), (timer) async {
      try {

        final currentStatus = await _checkSubscriptionStatusDirect(userId);

        // Solo notificar si el estado cambió Y ya tenemos un estado previo conocido
        if (_lastKnownStatus != null && currentStatus != _lastKnownStatus) {
          _lastKnownStatus = currentStatus;

          await _updateLocalUser(userId);

          _ensureController();
          if (!_subscriptionStatusController!.isClosed) {
            _subscriptionStatusController!.add(currentStatus);
          }
        }
      } catch (e) {}
    });
  }

  static Future<bool> _checkSubscriptionStatusDirect(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();

      if (doc.exists) {
        final userData = doc.data() as Map<String, dynamic>;
        final user = AppUser.fromMap({
          ...userData,
          'id': doc.id,
        });
        return user.hasActiveSubscription;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  static Future<void> _updateLocalUser(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();

      if (doc.exists) {
        final userData = doc.data() as Map<String, dynamic>;
        final updatedUser = AppUser.fromMap({
          ...userData,
          'id': doc.id,
        });
        await LocalStorageService.saveLoggedUser(updatedUser);
      }
    } catch (e) {
    }
  }

  static Future<void> _handleSnapshotChange(DocumentSnapshot snapshot) async {
    try {
      if (snapshot.exists) {
        final userData = snapshot.data() as Map<String, dynamic>;
        final updatedUser = AppUser.fromMap({
          ...userData,
          'id': snapshot.id,
        });

        await LocalStorageService.saveLoggedUser(updatedUser);

        final newStatus = updatedUser.hasActiveSubscription;

        if (_lastKnownStatus == null) {
          _lastKnownStatus = newStatus;
          _ensureController();
          if (!_subscriptionStatusController!.isClosed) {
            _subscriptionStatusController!.add(newStatus);
          }
        }
        else if (newStatus != _lastKnownStatus) {
          _lastKnownStatus = newStatus;
          _ensureController();
          if (!_subscriptionStatusController!.isClosed) {
            _subscriptionStatusController!.add(newStatus);
          }
        } else {
          if(kDebugMode){
            print('No status change detected, current: $newStatus');
          }
        }
      }
    } catch (e) {
      if(kDebugMode){
        print('❌ Error handling snapshot change: $e');
      }
    }
  }

  static Future<void> stopListening() async {

    await _subscriptionListener?.cancel();
    _subscriptionListener = null;

    _pollingTimer?.cancel();
    _pollingTimer = null;

    _currentUserId = null;
    _lastKnownStatus = null;

  }

  static Future<bool> checkSubscriptionStatus(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();

      if (doc.exists) {
        final userData = doc.data() as Map<String, dynamic>;
        final user = AppUser.fromMap({
          ...userData,
          'id': doc.id,
        });

        await LocalStorageService.saveLoggedUser(user);

        final status = user.hasActiveSubscription;

        return status;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> isSubscriptionExpired(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();

      if (doc.exists) {
        final userData = doc.data() as Map<String, dynamic>;

        if (userData.containsKey('subscriptionExpiryDate')) {
          final expiryDate = (userData['subscriptionExpiryDate'] as Timestamp).toDate();
          return DateTime.now().isAfter(expiryDate);
        }
      }
      return false;
    } catch (e) {
      return true;
    }
  }

  static Future<bool> activateSubscription(String userId, {
    DateTime? expiryDate,
    String? subscriptionType,
  }) async {
    try {
      final updateData = <String, dynamic>{
        'subscription': true,
        'subscriptionActivatedAt': FieldValue.serverTimestamp(),
      };

      if (expiryDate != null) {
        updateData['subscriptionExpiryDate'] = Timestamp.fromDate(expiryDate);
      }

      if (subscriptionType != null) {
        updateData['subscriptionType'] = subscriptionType;
      }

      await _firestore.collection('users').doc(userId).update(updateData);

      await checkSubscriptionStatus(userId);

      return true;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> deactivateSubscription(String userId) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'subscription': false,
        'subscriptionDeactivatedAt': FieldValue.serverTimestamp(),
      });

      // Actualizar usuario local
      await checkSubscriptionStatus(userId);

      return true;
    } catch (e) {
      return false;
    }
  }

  static void dispose() {

    stopListening();
    if (_subscriptionStatusController != null && !_subscriptionStatusController!.isClosed) {
      _subscriptionStatusController!.close();
      _subscriptionStatusController = null;
    }
  }
}