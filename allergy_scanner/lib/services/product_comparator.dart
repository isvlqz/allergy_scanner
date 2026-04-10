import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../models/user_allergies.dart';
import 'allergy_detector.dart';

class ProductComparator {
  static Future<List<AlternativeProduct>> findAlternatives(
    String productName,
    String barcode,
    List<String> allergensToAvoid,
  ) async {
    final alternatives = <AlternativeProduct>[];

    try {
      final keywords = _extractKeywords(productName);

      for (final keyword in keywords) {
        final response = await http.get(
          Uri.parse(
              'https://world.openfoodfacts.org/cgi/search.pl?search_terms=$keyword&json=1&page_size=5'),
        );

        if (response.statusCode == 200) {
          final data = json.decode(response.body);
          final products = data['products'] as List? ?? [];

          for (final product in products) {
            if (product['code'] == barcode) continue;

            final isSafe = await _isProductSafe(product, allergensToAvoid);

            alternatives.add(AlternativeProduct(
              barcode: product['code'] ?? '',
              name: product['product_name'] ?? 'Producto sin nombre',
              brand: product['brands'] ?? 'Marca desconocida',
              imageUrl: product['image_url'],
              isSafe: isSafe,
              score: _calculateScore(product, isSafe),
              nutriscore: product['nutriscore_grade'],
              novaGroup: product['nova_group'],
            ));
          }
        }
      }

      final unique = _removeDuplicates(alternatives);
      unique.sort((a, b) => b.score.compareTo(a.score));

      return unique.take(10).toList();
    } catch (e) {
      debugPrint('Error buscando alternativas: $e');
      return [];
    }
  }

  static List<String> _extractKeywords(String productName) {
    final words = productName.toLowerCase().split(' ');
    return words.where((w) => w.length > 3).toList();
  }

  static Future<bool> _isProductSafe(
      Map<String, dynamic> product, List<String> allergensToAvoid) async {
    final productAllergens = <String>[];
    if (product['allergens'] != null) {
      productAllergens.addAll(
          product['allergens'].toString().split(',').map((e) => e.trim()));
    }

    final settings = AllergySettings(selectedAllergies: allergensToAvoid);
    final detector = AllergyDetector(settings: settings);
    final result = detector.checkProduct(product, productAllergens);

    return result.isSafe;
  }

  static double _calculateScore(
      Map<String, dynamic> product, bool isSafe) {
    double score = 0;

    if (isSafe) score += 100;
    if (product['image_url'] != null) score += 10;

    if (product['nutriscore_grade'] != null) {
      switch (product['nutriscore_grade']) {
        case 'a':
          score += 20;
          break;
        case 'b':
          score += 15;
          break;
        case 'c':
          score += 10;
          break;
        case 'd':
          score += 5;
          break;
      }
    }

    if (product['nova_group'] != null) {
      final nova = int.tryParse(product['nova_group'].toString()) ?? 0;
      if (nova <= 2) score += 15;
    }

    return score;
  }

  static List<AlternativeProduct> _removeDuplicates(
      List<AlternativeProduct> products) {
    final seen = <String>{};
    return products.where((p) => seen.add(p.barcode)).toList();
  }
}

class AlternativeProduct {
  final String barcode;
  final String name;
  final String brand;
  final String? imageUrl;
  final bool isSafe;
  final double score;
  final String? nutriscore;
  final int? novaGroup;

  AlternativeProduct({
    required this.barcode,
    required this.name,
    required this.brand,
    this.imageUrl,
    required this.isSafe,
    required this.score,
    this.nutriscore,
    this.novaGroup,
  });

  Color getNutriscoreColor() {
    switch (nutriscore?.toLowerCase()) {
      case 'a':
        return Colors.green;
      case 'b':
        return Colors.lightGreen;
      case 'c':
        return Colors.yellow;
      case 'd':
        return Colors.orange;
      case 'e':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String getNovaLabel() {
    switch (novaGroup) {
      case 1:
        return 'Natural';
      case 2:
        return 'Procesado';
      case 3:
      case 4:
        return 'Ultra-procesado';
      default:
        return 'Desconocido';
    }
  }
}