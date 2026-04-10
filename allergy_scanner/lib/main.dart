import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

// Importaciones del proyecto
import 'services/storage_service.dart';
import 'services/notification_service.dart';
import 'screens/profile_screen.dart';
import 'screens/history_screen.dart';
import 'screens/statistics_screen.dart';
import 'screens/alternatives_screen.dart';
import 'models/user_allergies.dart';
import 'services/allergy_detector.dart';
import 'scanner/scanner_stub.dart'; // ← Import condicional móvil/web

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await StorageService.init();
  await NotificationService.init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Allergy Scanner',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSwatch(
          primarySwatch: Colors.blue,
        ).copyWith(secondary: Colors.blue),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          elevation: 0,
          centerTitle: true,
        ),
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => const ScannerScreen(),
        '/profile': (context) => const ProfileScreen(),
        '/history': (context) => const HistoryScreen(),
        '/statistics': (context) => const StatisticsScreen(),
      },
    );
  }
}

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  bool _isScanning = true;
  bool _isLoading = false;

  final Map<String, dynamic> _cache = {};

  @override
  void initState() {
    super.initState();
    NotificationService.checkProductChanges();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Alergia Scanner'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.analytics),
            onPressed: () => Navigator.pushNamed(context, '/statistics'),
          ),
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: () => Navigator.pushNamed(context, '/history'),
          ),
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () => Navigator.pushNamed(context, '/profile'),
          ),
        ],
      ),
      body: Stack(
        children: [
          // PlatformScanner maneja permisos internamente en móvil y web
          _buildScanner(),

          // Overlay de carga mientras consulta la API
          if (_isLoading)
            Container(
              color: Colors.black54,
              child: const Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildScanner() {
    return PlatformScanner(
      onDetect: (barcode) {
        if (_isScanning && !_isLoading) {
          _isScanning = false;
          _buscarProducto(context, barcode);
        }
      },
    );
  }

  // ─────────────────────────────────────────────
  // Lógica de consulta a Open Food Facts API
  // ─────────────────────────────────────────────

  Future<void> _buscarProducto(BuildContext context, String barcode) async {
    setState(() => _isLoading = true);

    try {
      // Revisar cache antes de llamar a la API
      if (_cache.containsKey(barcode)) {
        if (!mounted) return;
        _mostrarResultado(_cache[barcode]);
        setState(() => _isLoading = false);
        return;
      }

      final response = await http.get(
        Uri.parse(
            'https://world.openfoodfacts.org/api/v2/product/$barcode.json'),
      ).timeout(const Duration(seconds: 10));

      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 1) {
          final product = data['product'];
          _cache[barcode] = product;
          _mostrarResultado(product);
        } else {
          _mostrarNoEncontrado(barcode);
        }
      } else {
        _mostrarError(barcode);
      }
    } catch (e) {
      if (!mounted) return;
      if (e.toString().contains('timeout')) {
        _mostrarError(barcode, mensaje: 'Tiempo de espera agotado');
      } else {
        _mostrarError(barcode);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ─────────────────────────────────────────────
  // Mostrar resultado del escaneo
  // ─────────────────────────────────────────────

  void _mostrarResultado(Map<String, dynamic> product) {
    final barcode = product['code'] ?? '';
    final nombre = product['product_name'] ?? 'Producto sin nombre';
    final marcas = product['brands'] ?? 'Marca no especificada';

    // Extraer alérgenos declarados
    final alergenos = <String>[];
    if (product['allergens'] != null) {
      alergenos.addAll(
          product['allergens'].toString().split(',').map((e) => e.trim()));
    }

    // Usar perfil familiar activo si existe, si no el perfil personal
    AllergySettings settings;
    final currentProfile = StorageService.getCurrentProfile();
    if (currentProfile != null) {
      settings = AllergySettings(
        selectedAllergies: currentProfile.selectedAllergies,
        enableStrictMode: currentProfile.enableStrictMode,
        enableTraceWarnings: currentProfile.enableTraceWarnings,
      );
    } else {
      settings = StorageService.getAllergies();
    }

    // Detectar alérgenos con las 3 capas
    final detector = AllergyDetector(settings: settings);
    final result = detector.checkProduct(product, alergenos);

    // Guardar en historial
    StorageService.saveScan({
      'barcode': barcode,
      'productName': nombre,
      'brands': marcas,
      'isSafe': result.isSafe,
      'allergens': result.foundAllergens,
      'warnings': result.warnings,
      'timestamp': DateTime.now().toIso8601String(),
    });

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Column(
          children: [
            Icon(
              result.isSafe ? Icons.check_circle : Icons.warning,
              color: result.isSafe ? Colors.green : Colors.red,
              size: 50,
            ),
            const SizedBox(height: 8),
            Text(nombre, textAlign: TextAlign.center),
            if (currentProfile != null)
              Text(
                'Perfil: ${currentProfile.name}',
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Código: $barcode'),
              Text('Marca: $marcas'),
              const Divider(),

              // Alérgenos encontrados
              if (result.foundAllergens.isNotEmpty) ...[
                const Text(
                  '🚨 ALÉRGENOS:',
                  style: TextStyle(
                      fontWeight: FontWeight.bold, color: Colors.red),
                ),
                ...result.foundAllergens.map((a) => Padding(
                      padding: const EdgeInsets.only(left: 8, top: 4),
                      child: Text('• $a'),
                    )),
              ],

              // Advertencias de trazas / modo estricto
              if (result.warnings.isNotEmpty) ...[
                const SizedBox(height: 8),
                const Text(
                  '⚠️ ADVERTENCIAS:',
                  style: TextStyle(
                      fontWeight: FontWeight.bold, color: Colors.orange),
                ),
                ...result.warnings.map((w) => Padding(
                      padding: const EdgeInsets.only(left: 8, top: 4),
                      child: Text('• $w'),
                    )),
              ],

              // Producto seguro
              if (result.foundAllergens.isEmpty &&
                  result.warnings.isEmpty) ...[
                const Center(
                  child: Text(
                    '✅ Producto seguro',
                    style: TextStyle(color: Colors.green, fontSize: 16),
                  ),
                ),
              ],

              const SizedBox(height: 16),
              Text(
                'Confianza: ${result.confidence}',
                style: const TextStyle(fontStyle: FontStyle.italic),
              ),
            ],
          ),
        ),
        actions: [
          // Escanear otro producto
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              setState(() => _isScanning = true);
            },
            child: const Text('Escanear otro'),
          ),

          // Ver alternativas sin alérgenos
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              if (!mounted) return;
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AlternativesScreen(
                    productName: nombre,
                    barcode: barcode,
                    allergensToAvoid: settings.selectedAllergies,
                  ),
                ),
              ).then((_) {
                if (mounted) setState(() => _isScanning = true);
              });
            },
            child: const Text('Ver alternativas'),
          ),

          // Guardar en favoritos (solo si es seguro)
          if (result.isSafe)
            TextButton(
              onPressed: () async {
                await StorageService.saveFavorite({
                  'barcode': barcode,
                  'productName': nombre,
                  'brands': marcas,
                  'isSafe': true,
                  'ingredients': product['ingredients_text'],
                });
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Producto guardado en favoritos')),
                  );
                  setState(() => _isScanning = true);
                }
              },
              child: const Text('Guardar'),
            ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Diálogos de error
  // ─────────────────────────────────────────────

  void _mostrarNoEncontrado(String barcode) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title:
            const Icon(Icons.error_outline, color: Colors.orange, size: 50),
        content: Text(
            'Producto no encontrado\n\nCódigo: $barcode\n\nEste producto no está en la base de datos.'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              setState(() => _isScanning = true);
            },
            child: const Text('Reintentar'),
          ),
        ],
      ),
    );
  }

  void _mostrarError(String barcode,
      {String mensaje = 'Error de conexión'}) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Icon(Icons.wifi_off, color: Colors.red, size: 50),
        content: Text(
            '$mensaje\n\nCódigo: $barcode\n\nVerifica tu conexión a internet.'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              setState(() => _isScanning = true);
            },
            child: const Text('Reintentar'),
          ),
        ],
      ),
    );
  }
}