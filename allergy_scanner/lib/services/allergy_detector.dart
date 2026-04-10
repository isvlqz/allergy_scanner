import '../models/user_allergies.dart';

class AllergyDetector {
  final AllergySettings settings;

  AllergyDetector({required this.settings});

  DetectionResult checkProduct(
      Map<String, dynamic> product, List<String> productAllergens) {
    final foundAllergens = <String>[];
    final warnings = <String>[];

    // 1. Revisar alérgenos declarados
    for (final allergen in productAllergens) {
      for (final userAllergy in settings.selectedAllergies) {
        if (_matchesAllergen(allergen, userAllergy)) {
          foundAllergens.add(userAllergy);
        }
      }
    }

    // 2. Modo estricto: revisar ingredientes completos
    if (settings.enableStrictMode) {
      final ingredients =
          product['ingredients_text']?.toString().toLowerCase() ?? '';
      for (final userAllergy in settings.selectedAllergies) {
        final keywords =
            UserAllergies.allergenKeywords[userAllergy] ?? [userAllergy.toLowerCase()];

        for (final keyword in keywords) {
          if (ingredients.contains(keyword) &&
              !foundAllergens.contains(userAllergy)) {
            warnings.add('⚠️ Ingrediente sospechoso de $userAllergy');
          }
        }
      }
    }

    // 3. Advertencias de trazas
    if (settings.enableTraceWarnings) {
      final traces = product['traces']?.toString().toLowerCase() ?? '';
      for (final userAllergy in settings.selectedAllergies) {
        if (traces.contains(userAllergy.toLowerCase()) &&
            !foundAllergens.contains(userAllergy)) {
          warnings.add('⚠️ Puede contener trazas de $userAllergy');
        }
      }
    }

    return DetectionResult(
      isSafe: foundAllergens.isEmpty,
      foundAllergens: foundAllergens,
      warnings: warnings,
      confidence: _calculateConfidence(foundAllergens, warnings),
    );
  }

  String _calculateConfidence(List<String> found, List<String> warnings) {
    if (found.isNotEmpty) return 'ALTO - Contiene alérgenos';
    if (warnings.isNotEmpty) return 'MEDIO - Posibles trazas';
    return 'ALTO - Producto seguro';
  }

  bool _matchesAllergen(String productAllergen, String userAllergy) {
    final productLower = productAllergen.toLowerCase();
    final userLower = userAllergy.toLowerCase();

    if (productLower.contains(userLower)) return true;

    final keywords = UserAllergies.allergenKeywords[userAllergy] ?? [];
    for (final keyword in keywords) {
      if (productLower.contains(keyword)) return true;
    }

    return false;
  }
}

class DetectionResult {
  final bool isSafe;
  final List<String> foundAllergens;
  final List<String> warnings;
  final String confidence;

  DetectionResult({
    required this.isSafe,
    required this.foundAllergens,
    required this.warnings,
    required this.confidence,
  });
}