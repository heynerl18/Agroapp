
class OrderStatus {
  static const String pending = 'Pendiente';           // Orden creada, esperando pago
  static const String paymentSent = 'Pago Enviado';    // Cliente subió comprobante
  static const String accepted = 'Aceptado';           // Productor aceptó el pago
  static const String inProgress = 'En Proceso';       // Productor preparando el pedido
  static const String completed = 'Completado';        // Pedido entregado
  static const String cancelled = 'Cancelado';         // Cancelado por cliente
  static const String rejected = 'Rechazado';          // Rechazado por productor
}