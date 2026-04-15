import 'package:flutter/material.dart';
import 'package:agroapp/models/producer/monthly_cost.dart';

class MonthlyCostsEntryModal extends StatefulWidget {
  const MonthlyCostsEntryModal({super.key});

  @override
  State<MonthlyCostsEntryModal> createState() => _MonthlyCostsEntryModalState();
}

class _MonthlyCostsEntryModalState extends State<MonthlyCostsEntryModal> {
  final TextEditingController marketingController = TextEditingController();
  final TextEditingController engineeringController = TextEditingController();
  final TextEditingController designController = TextEditingController();
  final TextEditingController salesController = TextEditingController();

  String? selectedMonth;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      decoration: const BoxDecoration(
        color: Color(0xFF1E1E1E),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Agregar item',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Month Dropdown
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Mes',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white)),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  dropdownColor: const Color(0xFF2E2E2E),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: const Color(0xFF2E2E2E),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  style: const TextStyle(color: Colors.white),
                  hint: const Text('Selecciona un mes', style: TextStyle(color: Colors.white70)),
                  value: selectedMonth,
                  onChanged: (value) {
                    setState(() {
                      selectedMonth = value;
                    });
                  },
                  items: const [
                    'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio',
                    'Julio', 'Agosto', 'Setiembre', 'Octubre', 'Noviembre', 'Diciembre',
                  ].map((String month) {
                    return DropdownMenuItem<String>(
                      value: month,
                      child: Text(month),
                    );
                  }).toList(),
                ),
              ],
            ),

            const SizedBox(height: 14),
            _buildInputField('Costos de mercadeo', marketingController, prefix: '\$'),
            const SizedBox(height: 14),
            _buildInputField('Costos de ingeniería', engineeringController, prefix: '\$'),
            const SizedBox(height: 14),
            _buildInputField('Costos de diseño', designController, prefix: '\$'),
            const SizedBox(height: 14),
            _buildInputField('Costos de venta', salesController, prefix: '\$'),
            const SizedBox(height: 28),

            // Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.white),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Cancelar'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      if (selectedMonth == null ||
                          marketingController.text.trim().isEmpty ||
                          engineeringController.text.trim().isEmpty ||
                          designController.text.trim().isEmpty ||
                          salesController.text.trim().isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Por favor completa todos los campos')),
                        );
                        return;
                      }

                      final cost = MonthlyCost(
                        month: selectedMonth!,
                        marketing: double.tryParse(marketingController.text) ?? 0,
                        engineering: double.tryParse(engineeringController.text) ?? 0,
                        design: double.tryParse(designController.text) ?? 0,
                        sales: double.tryParse(salesController.text) ?? 0,
                      );
                      Navigator.pop(context, cost);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF8DA43D),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Enviar', style: TextStyle(color: Colors.white)),
                  ),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }

  Widget _buildInputField(String label, TextEditingController controller, {String? prefix}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            filled: true,
            fillColor: const Color(0xFF2E2E2E),
            prefixIcon: prefix != null
                ? Padding(
              padding: const EdgeInsets.only(left: 12, right: 8),
              child: Text(prefix, style: const TextStyle(color: Colors.white)),
            )
                : null,
            prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
          ),
        ),
      ],
    );
  }
}
