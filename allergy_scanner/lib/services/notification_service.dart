import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'storage_service.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    tz_data.initializeTimeZones();

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings();
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notifications.initialize(initSettings);

    if (StorageService.getNotificationSettings()) {
      _scheduleWeeklyCheck();
    }
  }

  static Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'allergy_scanner_channel',
      'Alertas de Alérgenos',
      channelDescription: 'Notificaciones sobre cambios en productos',
      importance: Importance.high,
      priority: Priority.high,
      ticker: 'ticker',
    );

    const iosDetails = DarwinNotificationDetails();

    const notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notifications.show(id, title, body, notificationDetails,
        payload: payload);
  }

  static void _scheduleWeeklyCheck() {
    _notifications.periodicallyShow(
      999,
      'Recordatorio de verificación',
      'Revisa si tus productos favoritos han cambiado de fórmula',
      RepeatInterval.weekly,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'allergy_scanner_channel',
          'Alertas de Alérgenos',
          channelDescription: 'Notificaciones sobre cambios en productos',
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }

  static Future<void> checkProductChanges() async {
    final favorites = StorageService.getFavorites();
    final lastCheck = StorageService.getLastCheck();

    if (lastCheck == null ||
        DateTime.now().difference(lastCheck).inHours > 24) {
      int changesFound = 0;

      for (final product in favorites) {
        final hasChanged = await _checkProductChanged(product);
        if (hasChanged) {
          changesFound++;
          await _notifyProductChange(product);
        }
      }

      if (changesFound > 0) {
        await showNotification(
          id: DateTime.now().millisecond,
          title: '¡Productos actualizados!',
          body: 'Se detectaron cambios en $changesFound productos favoritos',
        );
      }

      await StorageService.saveLastCheck(DateTime.now());
    }
  }

  static Future<bool> _checkProductChanged(
      Map<String, dynamic> oldProduct) async {
    try {
      final barcode = oldProduct['barcode'];
      final response = await http.get(
        Uri.parse(
            'https://world.openfoodfacts.org/api/v2/product/$barcode.json'),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 1) {
          final newProduct = data['product'];

          final oldIngredients =
              oldProduct['ingredients']?.toString() ?? '';
          final newIngredients =
              newProduct['ingredients_text']?.toString() ?? '';

          final oldAllergens = oldProduct['allergens']?.toString() ?? '';
          final newAllergens = newProduct['allergens']?.toString() ?? '';

          return oldIngredients != newIngredients ||
              oldAllergens != newAllergens;
        }
      }
      return false;
    } catch (e) {
      // Usar debugPrint en lugar de print
      debugPrint('Error checking product: $e');
      return false;
    }
  }

  static Future<void> _notifyProductChange(
      Map<String, dynamic> product) async {
    await showNotification(
      id: product['barcode'].hashCode,
      title: 'Producto modificado',
      body: '${product['productName']} ha cambiado su fórmula',
      payload: product['barcode'],
    );
  }

  static Future<void> scheduleProductCheck(
      String barcode, String productName) async {
    final id = barcode.hashCode;
    await _notifications.periodicallyShow(
      id,
      'Recordatorio: $productName',
      '¿Ya verificaste si este producto sigue siendo seguro?',
      RepeatInterval.weekly,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'allergy_scanner_channel',
          'Alertas de Alérgenos',
          channelDescription: 'Notificaciones sobre cambios en productos',
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }

  static Future<void> cancelProductNotification(String barcode) async {
    await _notifications.cancel(barcode.hashCode);
  }

  static Future<void> showWelcomeNotification() async {
    await showNotification(
      id: 1,
      title: '¡Bienvenido a Alergia Scanner!',
      body: 'Configura tus alergias en el perfil para comenzar',
    );
  }

  static Future<void> showTipNotification() async {
    await showNotification(
      id: 2,
      title: 'Consejo del día',
      body: 'Agrega productos a favoritos para recibir alertas de cambios',
    );
  }
}