import 'package:flutter/material.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:agroapp/theme/app_theme.dart';

class UploadReceiptModal extends StatefulWidget {
  const UploadReceiptModal({super.key});

  @override
  State<UploadReceiptModal> createState() => _UploadReceiptModalState();
}

class _UploadReceiptModalState extends State<UploadReceiptModal> {
  static const Color greenColor = AppTheme.primaryColor;

  File? selectedFile;
  String? selectedMethod;
  final List<String> paymentMethods = ['Transferencia Bancaria', 'Efectivo', 'Paypal'];

  bool showFileError = false;
  bool showMethodError = false;
  String fileErrorMessage = '';
  String methodErrorMessage = '';

  void _validateAndSubmit() {
    setState(() {
      showFileError = selectedFile == null;
      fileErrorMessage = showFileError ? 'Este campo es requerido' : '';

      showMethodError = selectedMethod == null;
      methodErrorMessage = showMethodError ? 'Este campo es requerido' : '';
    });

    if (!showFileError && !showMethodError) {
      Navigator.pop(context, {
        'file': selectedFile,
        'method': selectedMethod,
      });
    }
  }

  void _clearFileError() {
    if (showFileError) {
      setState(() {
        showFileError = false;
        fileErrorMessage = '';
      });
    }
  }

  void _clearMethodError() {
    if (showMethodError) {
      setState(() {
        showMethodError = false;
        methodErrorMessage = '';
      });
    }
  }

  @override
  Widget build(BuildContext context) {

    final errorColor = Colors.red.shade400;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: const BoxDecoration(
        color: Color(0xFF1E1E1E),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Añadir comprobante',
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 20),

          GestureDetector(
            onTap: () async {
              final picker = ImagePicker();
              final picked = await picker.pickImage(source: ImageSource.gallery);
              if (picked != null) {
                setState(() {
                  selectedFile = File(picked.path);
                });
                _clearFileError();
              }
            },
            child: Container(
              height: 50,
              decoration: BoxDecoration(
                color: const Color(0xFF2E2E2E),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: showFileError ? errorColor : Colors.transparent,
                  width: 1.5,
                ),
              ),
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  const Icon(Icons.attach_file, color: Colors.white54, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      selectedFile != null
                          ? selectedFile!.path.split('/').last
                          : 'Comprobante',
                      style: TextStyle(
                        color: selectedFile != null ? Colors.white : Colors.white54,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (showFileError)
            const SizedBox(height: 4),
          if (showFileError)
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                fileErrorMessage,
                style: TextStyle(color: errorColor, fontSize: 12),
              ),
            ),

          const SizedBox(height: 20),

          DropdownButtonFormField<String>(
            isDense: true,
            dropdownColor: const Color(0xFF2E2E2E),
            decoration: InputDecoration(
              hint: DropdownMenuItem(
                enabled: false,
                child: Text(
                  'Método de Pago',
                  style: const TextStyle(color: Colors.white54),
                ),
              ),
              filled: true,
              fillColor: const Color(0xFF2E2E2E),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: showMethodError
                    ? BorderSide(color: errorColor, width: 1.5)
                    : BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: showMethodError
                    ? BorderSide(color: errorColor, width: 1.5)
                    : BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(
                  color: showMethodError ? errorColor : greenColor,
                  width: 1.5,
                ),
              ),
            ),
            value: selectedMethod,
            style: const TextStyle(color: Colors.white),
            icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white54),
            onChanged: (value) {
              setState(() => selectedMethod = value);
              _clearMethodError();
            },
            items: paymentMethods.map((method) {
              return DropdownMenuItem(
                value: method,
                child: Text(method),
              );
            }).toList(),
          ),
          if (showMethodError)
            const SizedBox(height: 4),
          if (showMethodError)
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                methodErrorMessage,
                style: TextStyle(color: errorColor, fontSize: 12),
              ),
            ),

          const SizedBox(height: 30),

          Row(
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
                  onPressed: _validateAndSubmit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: greenColor,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('Enviar', style: TextStyle(color: Colors.white)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
