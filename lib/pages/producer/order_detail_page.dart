import 'package:agroapp/models/client/client_order.dart';
import 'package:agroapp/models/client/payment.dart';
import 'package:agroapp/services/firebase_storage_service.dart';
import 'package:flutter/material.dart';
import 'package:agroapp/theme/app_theme.dart';

class OrderDetailPage extends StatefulWidget {
  final ClientOrder order;

  const OrderDetailPage({super.key, required this.order});

  @override
  State<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<OrderDetailPage> {
  static const Color greenColor = AppTheme.primaryColor;
  Payment? _payment;
  bool _loading = true;
  bool _updating = false;

  @override
  void initState() {
    super.initState();
    _loadPayment();
  }

  Future<void> _loadPayment() async {
    final payment = await FirebaseStorageService.fetchPaymentByOrderId(widget.order.id);
    setState(() {
      _payment = payment;
      _loading = false;
    });
  }

  Future<void> _confirmUpdate(String newStatus) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.grey[850],
        title: Text(
          newStatus == 'Aceptado' ? 'Aceptar Pedido' : 'Rechazar Pedido',
          style: const TextStyle(color: Colors.white),
        ),
        content: Text(
          '¿Estás seguro de ${newStatus == 'Aceptado' ? 'aceptar' : 'rechazar'} este pedido?',
          style: const TextStyle(color: Colors.white),
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(context, false),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Colors.white),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            ),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: newStatus == 'Aceptado'
                  ? greenColor
                  : Colors.redAccent,
            ),
            child: const Text('Confirmar', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      _updateProducerStatus(newStatus);
    }
  }

  Future<void> _updateProducerStatus(String newStatus) async {
    setState(() => _updating = true);

    final updated = await FirebaseStorageService.updateOrder(
      widget.order.copyWith(producerStatus: newStatus),
    );

    if (updated && mounted) {
      setState(() => _updating = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Pedido actualizado a "$newStatus"', style: const TextStyle(color: Colors.white)),
          backgroundColor: greenColor,
          duration: Duration(seconds: 2),
        ),
      );
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {

    const redColor = Colors.redAccent;

    final unitFinal = widget.order.quantity > 1
        ? '${widget.order.unit}s'
        : widget.order.unit;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Detalle del Pedido', style: TextStyle(color: Colors.white)),
        backgroundColor: greenColor,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: greenColor))
          : SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.order.productName,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),

            _buildRichText('Cantidad: ', '${widget.order.quantity}'),
            _buildRichText('Unidad: ', unitFinal),
            _buildRichText('Total: ', 'L ${widget.order.total.toStringAsFixed(2)}'),

            const Divider(color: Colors.white24, height: 32),

            _buildRichText('Estado pago: ', widget.order.status),
            _buildRichText('Estado productor: ', widget.order.producerStatus ?? 'Sin estado'),

            const SizedBox(height: 20),
            const Text('Comprobante de pago:', style: TextStyle(color: Colors.white, fontSize: 18)),
            const SizedBox(height: 8),

            if (_payment != null && _payment!.receiptPath.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  _payment!.receiptPath,
                  width: double.infinity,
                  height: 200,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => const Text(
                    'No se pudo cargar la imagen',
                    style: TextStyle(color: Colors.white70),
                  ),
                ),
              )
            else
              const Text('No hay comprobante disponible', style: TextStyle(color: Colors.white70)),

            const SizedBox(height: 20),

            _buildRichText('Cliente: ', widget.order.clientEmail),
            _buildRichText('Teléfono: ', widget.order.clientPhone),
            _buildRichText('Método de pago: ', _payment?.method ?? 'Desconocido'),

            const SizedBox(height: 30),

            if (!_updating)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  ElevatedButton.icon(
                    onPressed: () => _confirmUpdate('Aceptado'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: greenColor,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    ),
                    icon: const Icon(Icons.check, color: Colors.white),
                    label: const Text('Aceptar Pedido', style: TextStyle(color: Colors.white)),
                  ),
                  ElevatedButton.icon(
                    onPressed: () => _confirmUpdate('Denegado'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: redColor,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    ),
                    icon: const Icon(Icons.close, color: Colors.white),
                    label: const Text('Rechazar Pedido', style: TextStyle(color: Colors.white)),
                  ),
                ],
              )
            else
              const Center(child: CircularProgressIndicator()),
          ],
        ),
      ),
    );
  }

  Widget _buildRichText(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(color: Colors.white70, fontSize: 16),
          children: [
            TextSpan(text: label, style: const TextStyle(fontWeight: FontWeight.w600)),
            TextSpan(text: value),
          ],
        ),
      ),
    );
  }
}
