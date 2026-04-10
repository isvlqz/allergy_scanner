// Exportación condicional:
// - En móvil (Android/iOS) → usa scanner_mobile.dart
// - En web (Chrome/navegador) → usa scanner_web.dart
export 'scanner_mobile.dart'
    if (dart.library.js_interop) 'scanner_web.dart';