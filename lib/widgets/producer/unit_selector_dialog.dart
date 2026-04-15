import 'package:flutter/material.dart';

class UnitSelectorDialog extends StatefulWidget {
  final String? selectedUnitType;
  final String? selectedUnit;
  final List<String> unitTypes;
  final Map<String, List<String>> unitsByType;
  final Color primaryColor;

  const UnitSelectorDialog({
    super.key,
    this.selectedUnitType,
    this.selectedUnit,
    required this.unitTypes,
    required this.unitsByType,
    required this.primaryColor,
  });

  @override
  State<UnitSelectorDialog> createState() => _UnitSelectorDialogState();

  static Future<Map<String, String>?> show({
    required BuildContext context,
    String? selectedUnitType,
    String? selectedUnit,
    required List<String> unitTypes,
    required Map<String, List<String>> unitsByType,
    required Color primaryColor,
  }) {
    return showDialog<Map<String, String>>(
      context: context,
      builder: (context) => UnitSelectorDialog(
        selectedUnitType: selectedUnitType,
        selectedUnit: selectedUnit,
        unitTypes: unitTypes,
        unitsByType: unitsByType,
        primaryColor: primaryColor,
      ),
    );
  }
}

class _UnitSelectorDialogState extends State<UnitSelectorDialog> {
  String? tempUnitType;
  String? tempUnit;

  @override
  void initState() {
    super.initState();
    tempUnitType = widget.selectedUnitType;
    tempUnit = widget.selectedUnit;
  }

  String _getIconForType(String type) {
    switch (type) {
      case 'Peso':
        return '⚖️';
      case 'Volumen':
        return '🥤';
      case 'Empaque':
        return '📦';
      default:
        return '📐';
    }
  }

  Widget _buildTypeSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
          decoration: BoxDecoration(
            color: widget.primaryColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: widget.primaryColor.withOpacity(0.3)),
          ),
          child: const Text(
            '📏 Tipo de Unidad',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ),
        const SizedBox(height: 12),

        ...widget.unitTypes.map((type) {
          final icon = _getIconForType(type);
          final isSelected = tempUnitType == type;

          return Container(
            margin: const EdgeInsets.symmetric(vertical: 2),
            decoration: BoxDecoration(
              color: isSelected ? widget.primaryColor.withOpacity(0.1) : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isSelected ? widget.primaryColor : Colors.transparent,
                width: 1,
              ),
            ),
            child: RadioListTile<String>(
              value: type,
              groupValue: tempUnitType,
              onChanged: (value) {
                setState(() {
                  tempUnitType = value;
                  tempUnit = null; // Reset unit when type changes
                });
              },
              activeColor: widget.primaryColor,
              title: Row(
                children: [
                  Text(icon, style: const TextStyle(fontSize: 18)),
                  const SizedBox(width: 8),
                  Text(
                    type,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ],
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 8),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildUnitsSelector() {
    if (tempUnitType == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          height: 1,
          color: Colors.grey[700],
        ),
        const SizedBox(height: 16),

        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
          decoration: BoxDecoration(
            color: widget.primaryColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: widget.primaryColor.withOpacity(0.3)),
          ),
          child: Text(
            '📊 Unidades de $tempUnitType',
            style: TextStyle(
              color: widget.primaryColor,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ),
        const SizedBox(height: 12),

        Container(
          constraints: const BoxConstraints(maxHeight: 200),
          child: SingleChildScrollView(
            child: Column(
              children: widget.unitsByType[tempUnitType]!.map((unit) {
                final isSelected = tempUnit == unit;

                return Container(
                  margin: const EdgeInsets.symmetric(vertical: 1),
                  decoration: BoxDecoration(
                    color: isSelected ? widget.primaryColor.withOpacity(0.1) : Colors.transparent,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: isSelected ? widget.primaryColor : Colors.transparent,
                      width: 1,
                    ),
                  ),
                  child: RadioListTile<String>(
                    value: unit,
                    groupValue: tempUnit,
                    onChanged: (value) {
                      setState(() => tempUnit = value);
                    },
                    activeColor: widget.primaryColor,
                    title: Text(
                      unit,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                    visualDensity: VisualDensity.compact,
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActions() {
    final canAccept = tempUnit != null;

    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        OutlinedButton(
          onPressed: () => Navigator.pop(context),
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: Colors.white70),
            foregroundColor: Colors.white70,
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: const Text('Cancelar'),
        ),
        const SizedBox(width: 8),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: canAccept ? widget.primaryColor : Colors.grey[600],
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            elevation: canAccept ? 2 : 0,
          ),
          onPressed: canAccept
              ? () {
            Navigator.pop(context, {
              'unitType': tempUnitType!,
              'unit': tempUnit!,
            });
          }
              : null,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (canAccept) ...[
                const Icon(Icons.check, size: 16),
                const SizedBox(width: 4),
              ],
              const Text('Aceptar'),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.grey[900],
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      title: const Text(
        'Seleccionar Unidad de Medida',
        style: TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildTypeSelector(),
            _buildUnitsSelector(),
          ],
        ),
      ),
      actions: [_buildActions()],
    );
  }
}