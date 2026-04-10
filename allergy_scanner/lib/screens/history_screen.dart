import 'package:flutter/material.dart';
import '../services/storage_service.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<Map<String, dynamic>> _history = [];
  String _filter = 'todos'; // todos, seguros, alergenos

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  void _loadHistory() {
    setState(() {
      _history = StorageService.getHistory();
    });
  }

  List<Map<String, dynamic>> get _filteredHistory {
    switch (_filter) {
      case 'seguros':
        return _history.where((h) => h['isSafe'] == true).toList();
      case 'alergenos':
        return _history.where((h) => h['isSafe'] == false).toList();
      default:
        return _history;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Historial'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: _showFilterDialog,
          ),
          IconButton(
            icon: const Icon(Icons.delete_sweep),
            onPressed: _clearHistory,
          ),
        ],
      ),
      body: _filteredHistory.isEmpty
          ? _buildEmptyState()
          : ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: _filteredHistory.length,
              itemBuilder: (context, index) {
                final scan = _filteredHistory[index];
                return _buildHistoryCard(scan);
              },
            ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.history,
            size: 100,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No hay productos escaneados',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Escanea productos para ver tu historial',
            style: TextStyle(color: Colors.grey[500]),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pushReplacementNamed(context, '/');
            },
            icon: const Icon(Icons.qr_code_scanner),
            label: const Text('Escanear ahora'),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryCard(Map<String, dynamic> scan) {
    final isSafe = scan['isSafe'] ?? true;
    final date = DateTime.parse(scan['timestamp']);
    final allergens = scan['allergens'] as List? ?? [];
    
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      elevation: 2,
      child: ListTile(
        onTap: () => _showDetails(scan),
        leading: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: isSafe ? Colors.green : Colors.red,
            shape: BoxShape.circle,
          ),
          child: Icon(
            isSafe ? Icons.check : Icons.warning,
            color: Colors.white,
          ),
        ),
        title: Text(
          scan['productName'] ?? 'Producto desconocido',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Código: ${scan['barcode']}'),
            Text(
              '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}',
              style: TextStyle(color: Colors.grey[600], fontSize: 12),
            ),
            if (allergens.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Wrap(
                  spacing: 4,
                  children: allergens.take(3).map((a) => Chip(
                    label: Text(a),
                    backgroundColor: Colors.red.shade100,
                    labelStyle: const TextStyle(fontSize: 10),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  )).toList(),
                ),
              ),
          ],
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      ),
    );
  }

  void _showDetails(Map<String, dynamic> scan) {
    final allergens = scan['allergens'] as List? ?? [];
    final warnings = scan['warnings'] as List? ?? [];
    
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(scan['productName'] ?? 'Detalles'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDetailRow('Código', scan['barcode']),
              _buildDetailRow('Marca', scan['brands'] ?? 'No especificada'),
              const Divider(),
              if (allergens.isNotEmpty) ...[
                const Text(
                  '🚨 ALÉRGENOS DETECTADOS:',
                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red),
                ),
                ...allergens.map((a) => Padding(
                  padding: const EdgeInsets.only(left: 8, top: 2),
                  child: Text('• $a'),
                )),
              ],
              if (warnings.isNotEmpty) ...[
                const SizedBox(height: 8),
                const Text(
                  '⚠️ ADVERTENCIAS:',
                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.orange),
                ),
                ...warnings.map((w) => Padding(
                  padding: const EdgeInsets.only(left: 8, top: 2),
                  child: Text('• $w'),
                )),
              ],
              if (allergens.isEmpty && warnings.isEmpty) ...[
                const Text(
                  '✅ Producto seguro',
                  style: TextStyle(color: Colors.green),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 60,
            child: Text('$label:', style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Filtrar historial'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('Todos'),
              leading: Radio(
                value: 'todos',
                groupValue: _filter,
                onChanged: (value) {
                  setState(() => _filter = value.toString());
                  Navigator.pop(ctx);
                },
              ),
            ),
            ListTile(
              title: const Text('Solo seguros'),
              leading: Radio(
                value: 'seguros',
                groupValue: _filter,
                onChanged: (value) {
                  setState(() => _filter = value.toString());
                  Navigator.pop(ctx);
                },
              ),
            ),
            ListTile(
              title: const Text('Con alérgenos'),
              leading: Radio(
                value: 'alergenos',
                groupValue: _filter,
                onChanged: (value) {
                  setState(() => _filter = value.toString());
                  Navigator.pop(ctx);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _clearHistory() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Limpiar historial?'),
        content: const Text('Esta acción no se puede deshacer.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Limpiar', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await StorageService.clearHistory();
      _loadHistory();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Historial limpiado')),
        );
      }
    }
  }
}