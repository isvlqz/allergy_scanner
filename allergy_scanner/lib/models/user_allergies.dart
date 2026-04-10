import 'package:flutter/material.dart';

class UserAllergies {
  static const List<String> commonAllergens = [
    'Gluten',
    'Lactosa',
    'Huevo',
    'Cacahuete',
    'Soja',
    'Frutos secos',
    'Almendras',
    'Nueces',
    'Pescado',
    'Marisco',
    'Mostaza',
    'Sésamo',
    'Apio',
    'Altramuces',
    'Moluscos',
    'Sulfitos',
  ];

  static const Map<String, List<String>> allergenKeywords = {
    'Gluten': ['gluten', 'trigo', 'avena', 'cebada', 'centeno', 'malt', 'levadura', 'triticale'],
    'Lactosa': ['leche', 'lactosa', 'lácteos', 'caseína', 'suero', 'crema', 'mantequilla', 'queso', 'yogur'],
    'Huevo': ['huevo', 'ovo', 'albúmina', 'mayonesa', 'ovoproducto'],
    'Cacahuete': ['cacahuete', 'maní', 'peanut', 'cacahuate'],
    'Soja': ['soja', 'soya', 'tofu', 'miso', 'edamame'],
    'Frutos secos': ['nuez', 'avellana', 'almendra', 'pistacho', 'anacardo', 'castaña', 'macadamia'],
    'Pescado': ['pescado', 'anchoa', 'salmón', 'atún', 'bacalao'],
    'Marisco': ['camarón', 'gamba', 'langosta', 'cangrejo', 'mejillón', 'ostra'],
  };
}

class AllergySettings {
  final List<String> selectedAllergies;
  final bool enableStrictMode;
  final bool enableTraceWarnings;

  AllergySettings({
    required this.selectedAllergies,
    this.enableStrictMode = false,
    this.enableTraceWarnings = true,
  });

  Map<String, dynamic> toJson() => {
        'selectedAllergies': selectedAllergies,
        'enableStrictMode': enableStrictMode,
        'enableTraceWarnings': enableTraceWarnings,
      };

  factory AllergySettings.fromJson(Map<String, dynamic> json) =>
      AllergySettings(
        selectedAllergies:
            List<String>.from(json['selectedAllergies'] ?? []),
        enableStrictMode: json['enableStrictMode'] ?? false,
        enableTraceWarnings: json['enableTraceWarnings'] ?? true,
      );
}

class FamilyProfile {
  final String id;
  final String name;
  final List<String> selectedAllergies;
  final bool enableStrictMode;
  final bool enableTraceWarnings;
  final Color color;
  final String? avatarEmoji;

  FamilyProfile({
    required this.id,
    required this.name,
    required this.selectedAllergies,
    this.enableStrictMode = false,
    this.enableTraceWarnings = true,
    this.color = Colors.blue,
    this.avatarEmoji = '👤',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'selectedAllergies': selectedAllergies,
        'enableStrictMode': enableStrictMode,
        'enableTraceWarnings': enableTraceWarnings,
        // FIX: Color.value deprecated → usar toARGB32()
        'color': color.toARGB32(),
        'avatarEmoji': avatarEmoji,
      };

  factory FamilyProfile.fromJson(Map<String, dynamic> json) => FamilyProfile(
        id: json['id'],
        name: json['name'],
        selectedAllergies:
            List<String>.from(json['selectedAllergies'] ?? []),
        enableStrictMode: json['enableStrictMode'] ?? false,
        enableTraceWarnings: json['enableTraceWarnings'] ?? true,
        // FIX: Color.value deprecated → usar Color(int) con toARGB32 guardado
        color: Color(json['color'] ?? Colors.blue.toARGB32()),
        avatarEmoji: json['avatarEmoji'] ?? '👤',
      );
}