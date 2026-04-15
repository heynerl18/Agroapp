import 'dart:async';
import 'package:agroapp/services/subscription/subscription_service.dart';
import 'package:flutter/material.dart';

mixin SubscriptionMixin<T extends StatefulWidget> on State<T> {
  StreamSubscription<bool>? _subscriptionStatusSubscription;
  bool _hasActiveSubscription = false;

  bool get hasActiveSubscription => _hasActiveSubscription;

  void initSubscriptionListener() {
    _subscriptionStatusSubscription =
      SubscriptionService.subscriptionStatusStream.listen((isActive) {
        if (mounted) {
          setState(() {
            _hasActiveSubscription = isActive;
          });
          onSubscriptionStatusChanged(isActive);
        }
      });
  }

  Future<void> initSubscriptionWithCheck(String userId) async {

    final currentStatus = await SubscriptionService.checkSubscriptionStatus(userId);

    if (mounted) {
      setState(() {
        _hasActiveSubscription = currentStatus;
      });
    }

    initSubscriptionListener();
    await SubscriptionService.startListening(userId);
  }

  void onSubscriptionStatusChanged(bool isActive) {
    // Se implementa en el widget hijo
  }

  @override
  void dispose() {
    _subscriptionStatusSubscription?.cancel();
    super.dispose();
  }
}