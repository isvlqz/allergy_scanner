import 'package:flutter/material.dart';
import '../services/product_comparator.dart';

class AlternativesScreen extends StatefulWidget {
  final String productName;
  final String barcode;
  final List<String> allergensToAvoid;
  
  const AlternativesScreen({
    super.key,
    required this.productName,
    required this.barcode,
    required this.allergensToAvoid,
  });

  @override
  State<AlternativesScreen> createState() => _AlternativesScreenState();
}

class _AlternativesScreenState extends State<AlternativesScreen> {
  List<AlternativeProduct> _alternatives = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAlternatives();
  }

  Future<void> _loadAlternatives() async {
    final results = await ProductComparator.findAlternatives(
      widget.productName,
      widget.barcode,
      widget.allergensToAvoid,
    );
    
    setState(() {
      _alternatives = results;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Productos Alternativos'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _alternatives.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: _alternatives.length,
                  itemBuilder: (context, index) {
                    final alt = _alternatives[index];
                    return _buildAlternativeCard(alt);
                  },
                ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'No se encontraron alternativas',
            style: TextStyle(fontSize: 18, color: Colors.grey[600]),
          ),
          const SizedBox(height: 8),
          Text(
            'Prueba con otro producto',
            style: TextStyle(color: Colors.grey[500]),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Volver'),
          ),
        ],
      ),
    );
  }

  Widget _buildAlternativeCard(AlternativeProduct alt) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      elevation: 2,
      child: ListTile(
        contentPadding: const EdgeInsets.all(8),
        leading: alt.imageUrl != null
            ? Image.network(
                alt.imageUrl!,
                width: 50,
                height: 50,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  width: 50,
                  height: 50,
                  color: Colors.grey[300],
                  child: const Icon(Icons.image_not_supported),
                ),
              )
            : Container(
                width: 50,
                height: 50,
                color: Colors.grey[300],
                child: const Icon(Icons.image_not_supported),
              ),
        title: Text(
          alt.name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(alt.brand),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: alt.isSafe ? Colors.green : Colors.red,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                alt.isSafe ? '✅ SEGURO' : '⚠️ VERIFICAR',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () {
          // Mostrar detalles del producto alternativo
          _showAlternativeDetails(context, alt);
        },
      ),
    );
  }

  void _showAlternativeDetails(BuildContext context, AlternativeProduct alt) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(alt.name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Marca: ${alt.brand}'),
            Text('Código: ${alt.barcode}'),
            const Divider(),
            Text(
              alt.isSafe ? '✅ Producto SEGURO' : '⚠️ Verificar ingredientes',
              style: TextStyle(
                color: alt.isSafe ? Colors.green : Colors.orange,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cerrar'),
          ),
          if (!alt.isSafe)
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                // Escanear este producto
              },
              child: const Text('Escanear'),
            ),
        ],
      ),
    );
  }
}