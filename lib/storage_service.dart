/// حفظ دائم على الجهاز: المطاعم والقوائم وبيانات العميل والفريق.
/// يُحفظ كل تعديل فوراً، ويُحمَّل عند فتح التطبيق.
/// أول مرة (لا يوجد محفوظ) يبدأ من المطاعم الافتراضية.
library;

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

class StorageService {
  StorageService._();

  static const String _restaurantsKey = 'presto_restaurants_v1';
  static const String _customerNameKey = 'presto_customer_name';
  static const String _customerPhoneKey = 'presto_customer_phone';
  static const String _teamNameKey = 'presto_team_name';
  static const String _anchorIsoKey = 'presto_anchor_iso';
  static const String _anchorSlotKey = 'presto_anchor_slot';

  /// تحميل المطاعم المحفوظة، أو الافتراضية إن لم يوجد حفظ سابق.
  static Future<List<RestaurantProfile>> loadRestaurants() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_restaurantsKey);
      if (raw == null || raw.trim().isEmpty) {
        return freshDefaultRestaurants();
      }
      final decoded = jsonDecode(raw);
      if (decoded is! List || decoded.isEmpty) {
        return freshDefaultRestaurants();
      }
      final restaurants = <RestaurantProfile>[];
      for (final entry in decoded) {
        if (entry is Map) {
          restaurants.add(
            RestaurantProfile.fromJson(Map<String, dynamic>.from(entry)),
          );
        }
      }
      return restaurants.isEmpty ? freshDefaultRestaurants() : restaurants;
    } catch (_) {
      return freshDefaultRestaurants();
    }
  }

  /// حفظ المطاعم والقوائم فوراً بعد أي تعديل.
  static Future<void> saveRestaurants(
    List<RestaurantProfile> restaurants,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = jsonEncode(restaurants.map((r) => r.toJson()).toList());
      await prefs.setString(_restaurantsKey, raw);
    } catch (_) {
      // الحفظ في الخلفية: لا نوقف التطبيق عند أي عطل تخزين.
    }
  }

  static Future<void> saveCustomer(String name, String phone) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_customerNameKey, name);
      await prefs.setString(_customerPhoneKey, phone);
    } catch (_) {}
  }

  static Future<Map<String, String>> loadCustomer() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return {
        'name': prefs.getString(_customerNameKey) ?? 'محمد شاويش',
        'phone': prefs.getString(_customerPhoneKey) ?? '0912345678',
      };
    } catch (_) {
      return {'name': 'محمد شاويش', 'phone': '0912345678'};
    }
  }

  static Future<void> saveTeam(TeamConfig team) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_teamNameKey, team.name);
      await prefs.setString(
        _anchorIsoKey,
        DateTime(
          team.anchorDate.year,
          team.anchorDate.month,
          team.anchorDate.day,
        ).toIso8601String(),
      );
      await prefs.setInt(_anchorSlotKey, team.anchorSlot);
    } catch (_) {}
  }

  static Future<TeamConfig?> loadTeam() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final iso = prefs.getString(_anchorIsoKey);
      if (iso == null) return null;
      final date = DateTime.tryParse(iso);
      if (date == null) return null;
      return TeamConfig(
        name: prefs.getString(_teamNameKey) ?? 'الفريق',
        anchorDate: date,
        anchorSlot: prefs.getInt(_anchorSlotKey) ?? 0,
      );
    } catch (_) {
      return null;
    }
  }

  /// إعادة ضبط: حذف كل المحفوظ والرجوع للافتراضي.
  static Future<void> resetAll() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_restaurantsKey);
      await prefs.remove(_customerNameKey);
      await prefs.remove(_customerPhoneKey);
      await prefs.remove(_teamNameKey);
      await prefs.remove(_anchorIsoKey);
      await prefs.remove(_anchorSlotKey);
    } catch (_) {}
  }
}
