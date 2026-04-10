import 'dart:js_interop';
import 'package:web/web.dart' as web;
import 'package:flutter/material.dart';
import 'dart:ui_web' as ui;
import 'scanner_interface.dart';

class PlatformScanner extends StatefulWidget {
  final BarcodeDetectedCallback onDetect;

  const PlatformScanner({super.key, required this.onDetect});

  @override
  State<PlatformScanner> createState() => _PlatformScannerWebState();
}

class _PlatformScannerWebState extends State<PlatformScanner>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  // ── Estado de cámara ──
  web.HTMLVideoElement? _video;
  bool _cameraPermissionChecked = false;
  bool _cameraPermissionDenied = false;
  bool _cameraStarted = false;
  final String _viewId =
      'camera-view-${DateTime.now().millisecondsSinceEpoch}';
  bool _viewRegistered = false;

  // ── Estado de búsqueda manual ──
  final _barcodeController = TextEditingController();
  String? _inputError;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);

    // Escuchar cambio de pestaña para iniciar cámara solo cuando se necesite
    _tabController.addListener(_onTabChanged);
  }

  void _onTabChanged() {
    // Al cambiar a la pestaña de cámara (índice 1), iniciarla si aún no
    if (_tabController.index == 1 && !_cameraStarted) {
      _requestCameraPermission();
    }
    // Al salir de la pestaña de cámara, apagarla para liberar recursos
    if (_tabController.index == 0 && _cameraStarted) {
      _stopVideoStream();
      setState(() {
        _cameraStarted = false;
        _cameraPermissionChecked = false;
        _cameraPermissionDenied = false;
      });
    }
  }

  // ─────────────────────────────────────────────
  // Lógica de cámara
  // ─────────────────────────────────────────────

  Future<void> _requestCameraPermission() async {
    try {
      final constraints = web.MediaStreamConstraints(
        video: true.toJS,
        audio: false.toJS,
      );

      final stream = await web.window.navigator.mediaDevices
          .getUserMedia(constraints)
          .toDart;

      _video = web.HTMLVideoElement()
        ..srcObject = stream
        ..autoplay = true;
      _video!.style.width = '100%';
      _video!.style.height = '100%';
      _video!.style.objectFit = 'cover';

      if (!_viewRegistered) {
        _viewRegistered = true;
        ui.platformViewRegistry.registerViewFactory(
          _viewId,
          (int id) => _video!,
        );
      }

      if (mounted) {
        setState(() {
          _cameraPermissionChecked = true;
          _cameraStarted = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _cameraPermissionDenied = true;
          _cameraPermissionChecked = true;
        });
      }
    }
  }

  void _stopVideoStream() {
    try {
      _video?.pause();
      _video?.srcObject = null;
    } catch (_) {}
  }

  // ─────────────────────────────────────────────
  // Lógica de búsqueda manual
  // ─────────────────────────────────────────────

  void _submitManual() {
    final value = _barcodeController.text.trim();
    if (value.isEmpty) {
      setState(() => _inputError = 'Ingresa un código de barras');
      return;
    }
    if (value.length < 8) {
      setState(() => _inputError = 'El código debe tener al menos 8 dígitos');
      return;
    }
    setState(() => _inputError = null);
    _barcodeController.clear();
    widget.onDetect(value);
  }

  // ─────────────────────────────────────────────
  // Build
  // ─────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // ── Barra de pestañas ──
        Container(
          color: Colors.blue,
          child: TabBar(
            controller: _tabController,
            indicatorColor: Colors.white,
            indicatorWeight: 3,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white60,
            tabs: const [
              Tab(
                icon: Icon(Icons.keyboard),
                text: 'Código manual',
              ),
              Tab(
                icon: Icon(Icons.camera_alt),
                text: 'Cámara',
              ),
            ],
          ),
        ),

        // ── Contenido de pestañas ──
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildManualTab(),
              _buildCameraTab(),
            ],
          ),
        ),
      ],
    );
  }

  // ── Pestaña 1: Búsqueda manual ──
  Widget _buildManualTab() {
    return Container(
      color: Colors.grey[50],
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          const SizedBox(height: 16),
          Center(
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.qr_code_2,
                size: 60,
                color: Colors.blue.shade400,
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Center(
            child: Text(
              'Buscar por código de barras',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              'Ingresa el código numérico que aparece\nbajo el código de barras del producto.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
                height: 1.5,
              ),
            ),
          ),
          const SizedBox(height: 40),

          // Campo de texto
          TextField(
            controller: _barcodeController,
            keyboardType: TextInputType.number,
            autofocus: true,
            style: const TextStyle(fontSize: 18, letterSpacing: 2),
            decoration: InputDecoration(
              labelText: 'Código EAN / UPC',
              hintText: 'Ej: 7501055300494',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              prefixIcon: const Icon(Icons.numbers, color: Colors.blue),
              suffixIcon: _barcodeController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _barcodeController.clear();
                        setState(() => _inputError = null);
                      },
                    )
                  : null,
              errorText: _inputError,
              filled: true,
              fillColor: Colors.white,
            ),
            onSubmitted: (_) => _submitManual(),
            onChanged: (_) {
              setState(() => _inputError = null);
            },
          ),
          const SizedBox(height: 20),

          // Botón buscar
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: _submitManual,
              icon: const Icon(Icons.search),
              label: const Text(
                'Buscar producto',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),

          const SizedBox(height: 32),
          const Divider(),
          const SizedBox(height: 16),

          // Tip
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.amber.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.amber.shade200),
            ),
            child: Row(
              children: [
                Icon(Icons.tips_and_updates,
                    color: Colors.amber.shade700, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'También puedes usar la pestaña "Cámara" para escanear automáticamente.',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.amber.shade900,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Pestaña 2: Cámara ──
  Widget _buildCameraTab() {
    // Cámara aún no iniciada (usuario no ha tocado la pestaña todavía)
    if (!_cameraPermissionChecked) {
      return Container(
        color: Colors.black87,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.camera_alt, size: 80, color: Colors.white54),
              const SizedBox(height: 20),
              const Text(
                'Iniciando cámara...',
                style: TextStyle(color: Colors.white70, fontSize: 16),
              ),
              const SizedBox(height: 20),
              const CircularProgressIndicator(color: Colors.white),
            ],
          ),
        ),
      );
    }

    // Permiso denegado
    if (_cameraPermissionDenied) {
      return _buildCameraDenied();
    }

    // Cámara activa
    return Stack(
      children: [
        HtmlElementView(viewType: _viewId),

        // Marco guía
        Center(
          child: Container(
            width: 260,
            height: 260,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.blue, width: 3),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Center(
              child: Text(
                'Apunta el código\nal recuadro',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  shadows: [Shadow(color: Colors.black, blurRadius: 6)],
                ),
              ),
            ),
          ),
        ),

        // Instrucción superior
        const Positioned(
          top: 24,
          left: 0,
          right: 0,
          child: Center(
            child: Text(
              'Apunta la cámara al código de barras',
              style: TextStyle(
                color: Colors.white,
                fontSize: 15,
                shadows: [Shadow(color: Colors.black, blurRadius: 6)],
              ),
            ),
          ),
        ),

        // Botón para ir a manual desde cámara
        Positioned(
          bottom: 20,
          left: 20,
          right: 20,
          child: ElevatedButton.icon(
            onPressed: () => _tabController.animateTo(0),
            icon: const Icon(Icons.keyboard),
            label: const Text('Ingresar código manualmente'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.black54,
              foregroundColor: Colors.white,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCameraDenied() {
    return Container(
      color: Colors.grey[100],
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.no_photography,
                  size: 80, color: Colors.red.shade400),
            ),
            const SizedBox(height: 32),
            const Text(
              'Cámara desactivada',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Text(
              'Debes activar la cámara en la barra de direcciones '
              'de tu navegador para usar esta función.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 15, color: Colors.grey[600], height: 1.5),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: () {
                  setState(() {
                    _cameraPermissionChecked = false;
                    _cameraPermissionDenied = false;
                    _cameraStarted = false;
                  });
                  _requestCameraPermission();
                },
                icon: const Icon(Icons.refresh),
                label:
                    const Text('Reintentar', style: TextStyle(fontSize: 16)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () => _tabController.animateTo(0),
              icon: const Icon(Icons.keyboard),
              label: const Text('Usar código manual'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    _barcodeController.dispose();
    _stopVideoStream();
    super.dispose();
  }
}