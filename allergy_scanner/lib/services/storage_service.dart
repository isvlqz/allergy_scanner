import 'package:hive_flutter/hive_flutter.dart';
import '../models/user_allergies.dart';

class StorageService {
  static const String _settingsBox = 'userSettings';
  static const String _historyBox = 'scanHistory';
  static const String _profilesBox = 'familyProfiles'; // NUEVO
  static const String _currentProfileId = 'currentProfile'; // NUEVO
  static const String _favoritesBox = 'favoriteProducts'; // NUEVO
  static const String _notificationsBox = 'notifications'; // NUEVO
  
  // Inicializar Hive
  static Future<void> init() async {
    await Hive.initFlutter();
    await Hive.openBox(_settingsBox);
    await Hive.openBox(_historyBox);
    await Hive.openBox(_profilesBox); // NUEVO
    await Hive.openBox(_favoritesBox); // NUEVO
    await Hive.openBox(_notificationsBox); // NUEVO
  }
  
  // ===== MÉTODOS EXISTENTES =====
  
  // Guardar alergias
  static Future<void> saveAllergies(AllergySettings settings) async {
    final box = Hive.box(_settingsBox);
    await box.put('allergySettings', settings.toJson());
  }
  
  // Obtener alergias
  static AllergySettings getAllergies() {
    final box = Hive.box(_settingsBox);
    final data = box.get('allergySettings');
    if (data != null) {
      return AllergySettings.fromJson(Map<String, dynamic>.from(data));
    }
    return AllergySettings(selectedAllergies: []);
  }
  
  // Guardar escaneo en historial
  static Future<void> saveScan(Map<String, dynamic> scan) async {
    final box = Hive.box(_historyBox);
    await box.add({
      ...scan,
      'timestamp': DateTime.now().toIso8601String(),
    });
  }
  
  // Obtener historial
  static List<Map<String, dynamic>> getHistory() {
    final box = Hive.box(_historyBox);
    return box.values.map((e) => Map<String, dynamic>.from(e)).toList();
  }
  
  // Limpiar historial
  static Future<void> clearHistory() async {
    await Hive.box(_historyBox).clear();
  }
  
  // ===== NUEVOS MÉTODOS PARA PERFILES FAMILIARES =====
  
  // Guardar perfil familiar
  static Future<void> saveFamilyProfile(FamilyProfile profile) async {
    final box = Hive.box(_profilesBox);
    await box.put(profile.id, profile.toJson());
  }
  
  // Obtener todos los perfiles
  static List<FamilyProfile> getAllProfiles() {
    final box = Hive.box(_profilesBox);
    return box.values.map((e) => 
      FamilyProfile.fromJson(Map<String, dynamic>.from(e))
    ).toList();
  }
  
  // Eliminar perfil
  static Future<void> deleteProfile(String id) async {
    final box = Hive.box(_profilesBox);
    await box.delete(id);
  }
  
  // Establecer perfil activo
  static Future<void> setCurrentProfile(String id) async {
    final box = Hive.box(_settingsBox);
    await box.put(_currentProfileId, id);
  }
  
  // Obtener perfil activo
  static FamilyProfile? getCurrentProfile() {
    final box = Hive.box(_settingsBox);
    final profileId = box.get(_currentProfileId);
    if (profileId == null) return null;
    
    final profilesBox = Hive.box(_profilesBox);
    final profileData = profilesBox.get(profileId);
    if (profileData != null) {
      return FamilyProfile.fromJson(Map<String, dynamic>.from(profileData));
    }
    return null;
  }
  
  // ===== NUEVOS MÉTODOS PARA PRODUCTOS FAVORITOS =====
  
  // Guardar producto favorito
  static Future<void> saveFavorite(Map<String, dynamic> product) async {
    final box = Hive.box(_favoritesBox);
    await box.put(product['barcode'], {
      ...product,
      'savedAt': DateTime.now().toIso8601String(),
    });
  }
  
  // Obtener productos favoritos
  static List<Map<String, dynamic>> getFavorites() {
    final box = Hive.box(_favoritesBox);
    return box.values.map((e) => Map<String, dynamic>.from(e)).toList();
  }
  
  // Eliminar favorito
  static Future<void> removeFavorite(String barcode) async {
    final box = Hive.box(_favoritesBox);
    await box.delete(barcode);
  }
  
  // ===== NUEVOS MÉTODOS PARA NOTIFICACIONES =====
  
  // Guardar configuración de notificaciones
  static Future<void> saveNotificationSettings(bool enabled) async {
    final box = Hive.box(_notificationsBox);
    await box.put('enabled', enabled);
  }
  
  // Obtener configuración de notificaciones
  static bool getNotificationSettings() {
    final box = Hive.box(_notificationsBox);
    return box.get('enabled', defaultValue: true);
  }
  
  // Guardar última verificación de cambios
  static Future<void> saveLastCheck(DateTime time) async {
    final box = Hive.box(_notificationsBox);
    await box.put('lastCheck', time.toIso8601String());
  }
  
  // Obtener última verificación
  static DateTime? getLastCheck() {
    final box = Hive.box(_notificationsBox);
    final timeStr = box.get('lastCheck');
    if (timeStr != null) {
      return DateTime.parse(timeStr);
    }
    return null;
  }
}