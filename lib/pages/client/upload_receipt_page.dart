import 'dart:io';
import 'package:agroapp/constants/order_status.dart';
import 'package:agroapp/models/client/client_order.dart';
import 'package:agroapp/models/client/payment.dart';
import 'package:agroapp/services/cloudinary_services.dart';
import 'package:agroapp/services/firebase_storage_service.dart';
import 'package:agroapp/widgets/client/upload_receipt_modal.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import 'package:agroapp/theme/app_theme.dart';

class UploadReceiptPage extends StatefulWidget {
  final ClientOrder order;

  const UploadReceiptPage({super.key, required this.order});

  @override
  State<UploadReceiptPage> createState() => _UploadReceiptPageState();
}

class _UploadReceiptPageState extends State<UploadReceiptPage> {

  static const Color greenColor = AppTheme.primaryColor;
  bool _loading = false;

  Future<void> _openReceiptModal() async {
    final receiptData = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const UploadReceiptModal(),
    );

    if (receiptData != null && receiptData['file'] != null && receiptData['method'] != null) {
      final File receiptFile = receiptData['file'];
      final String paymentMethod = receiptData['method'];

      setState(() => _loading = true);

      final String? receiptUrl = await CloudinaryService.uploadImage(
        receiptFile,
        folder: 'receipts',
        publicId: widget.order.id,
      );

      if (receiptUrl == null) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error subiendo el comprobante', style: TextStyle(color: Colors.white)),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      final updatedOrder = widget.order.copyWith(
        status: OrderStatus.paymentSent,
        producerStatus: OrderStatus.inProgress,
      );
      await FirebaseStorageService.updateOrder(updatedOrder);

      final payment = Payment(
        id: const Uuid().v4(),
        orderId: widget.order.id,
        date: DateTime.now(),
        amount: widget.order.total,
        method: paymentMethod,
        receiptPath: receiptUrl,
      );
      await FirebaseStorageService.addPayment(payment);

      setState(() => _loading = false);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Comprobante subido y pedido actualizado.', style: TextStyle(color: Colors.white)),
            backgroundColor: greenColor,
          ),
        );
        Navigator.pop(context, true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Pedidos', style: TextStyle(color: Colors.white)),
        backgroundColor: greenColor,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '¿Pagar pedido?',
                  style: TextStyle(fontSize: 20, color: Colors.white, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Sube el comprobante y envía tu pedido. Este debe ser aprobado por el productor para empezar su envío.',
                  style: TextStyle(color: Colors.white70, fontSize: 16),
                ),
                const SizedBox(height: 40),
                Center(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: greenColor,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                    ),
                    onPressed: _openReceiptModal,
                    icon: const Icon(Icons.upload, color: Colors.white),
                    label: const Text('Subir comprobante', style: TextStyle(color: Colors.white)),
                  ),
                )
              ],
            ),
          ),

          // Overlay loader
          if (_loading)
            Container(
              color: Colors.black.withOpacity(0.8),
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: greenColor),
                    SizedBox(height: 16),
                    Text(
                      'Subiendo comprobante...',
                      style: TextStyle(color: Colors.white70, fontSize: 16),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
