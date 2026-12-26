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
  static const String _teamsKey = 'presto_teams_v1';
  static const String _groupsKey = 'presto_restaurant_groups_v1';
  static const String _includedIdsKey = 'presto_included_restaurant_ids';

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
      await prefs.setString(_customerPhoneKey, normalizeLibyaPhone(phone));
    } catch (_) {}
  }

  static Future<Map<String, String>> loadCustomer() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final storedPhone = prefs.getString(_customerPhoneKey);
      return {
        'name': prefs.getString(_customerNameKey) ?? 'محمد شاويش',
        'phone': storedPhone == null
            ? '+218912345678'
            : normalizeLibyaPhone(storedPhone),
      };
    } catch (_) {
      return {'name': 'محمد شاويش', 'phone': '+218912345678'};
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

  /// الفرق الثلاثة (أسماء + مرجعيات + الفريق المختار) كاملة في مفتاح واحد.
  static Future<TeamsConfig> loadTeams() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_teamsKey);
      if (raw != null && raw.trim().isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          return TeamsConfig.fromJson(Map<String, dynamic>.from(decoded));
        }
      }
      // ترقية تلقائية من الحفظ القديم (فريق واحد) إن وُجد.
      final legacy = await loadTeam();
      if (legacy != null) {
        final cfg = TeamsConfig.defaults();
        cfg.teams[0] = legacy;
        cfg.selectedIndex = 0;
        return cfg;
      }
      return TeamsConfig.defaults();
    } catch (_) {
      return TeamsConfig.defaults();
    }
  }

  static Future<void> saveTeams(TeamsConfig cfg) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_teamsKey, jsonEncode(cfg.toJson()));
      // إبقاء المفاتيح القديمة محدّثة لتوافق أي نسخة سابقة.
      final sel = cfg.selected;
      await prefs.setString(_teamNameKey, sel.name);
      await prefs.setString(
        _anchorIsoKey,
        DateTime(
          sel.anchorDate.year,
          sel.anchorDate.month,
          sel.anchorDate.day,
        ).toIso8601String(),
      );
      await prefs.setInt(_anchorSlotKey, sel.anchorSlot);
    } catch (_) {}
  }

  /// مجموعات المطاعم المحفوظة باسمها (قد تكون فارغة أول مرة).
  static Future<List<RestaurantGroup>> loadGroups() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_groupsKey);
      if (raw == null || raw.trim().isEmpty) return [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return [
        for (final entry in decoded)
          if (entry is Map)
            RestaurantGroup.fromJson(Map<String, dynamic>.from(entry)),
      ];
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveGroups(List<RestaurantGroup> groups) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _groupsKey,
        jsonEncode(groups.map((g) => g.toJson()).toList()),
      );
    } catch (_) {}
  }

  /// المطاعم المشمولة حالياً في التوليد (فارغة = الكل مشمول).
  static Future<List<String>> loadIncludedIds() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_includedIdsKey);
      if (raw == null || raw.trim().isEmpty) return [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return [for (final e in decoded) e.toString()];
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveIncludedIds(List<String> ids) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_includedIdsKey, jsonEncode(ids));
    } catch (_) {}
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
      await prefs.remove(_teamsKey);
      await prefs.remove(_groupsKey);
      await prefs.remove(_includedIdsKey);
    } catch (_) {}
  }
}
