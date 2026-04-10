import 'dart:convert';
import 'package:http/http.dart' as http;

class OpenFoodFactsService {
  static const String _baseUrl = 'https://world.openfoodfacts.org/api/v2';
  
  Future<Map<String, dynamic>?> getProduct(String barcode) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/product/$barcode.json'),
      );
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 1) {
          return data['product'];
        }
      }
      return null;
    } catch (e) {
      print('Error: $e');
      return null;
    }
  }
  
  // Extraer alérgenos del producto
  List<String> extractAllergens(Map<String, dynamic> product) {
    final allergens = <String>[];
    
    // Buscar en diferentes campos donde pueden estar los alérgenos
    if (product['allergens'] != null) {
      final allergensStr = product['allergens'].toString();
      allergens.addAll(allergensStr.split(',').map((e) => e.trim()));
    }
    
    if (product['allergens_from_ingredients'] != null) {
      final fromIngredients = product['allergens_from_ingredients'].toString();
      allergens.addAll(fromIngredients.split(',').map((e) => e.trim()));
    }
    
    if (product['traces'] != null) {
      final traces = product['traces'].toString();
      allergens.addAll(traces.split(',').map((e) => e.trim()));
    }
    
    return allergens.where((a) => a.isNotEmpty).toList();
  }
  
  // Extraer ingredientes
  List<String> extractIngredients(Map<String, dynamic> product) {
    if (product['ingredients_text'] != null) {
      final ingredients = product['ingredients_text'].toString();
      return ingredients.split(',').map((e) => e.trim()).toList();
    }
    return [];
  }
}