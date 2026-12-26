/// Presto models — restaurants, menus and generated invoices.
/// Rewritten clean: same business ideas, fresh code.

/// تصنيف صنف في قائمة المطعم.
enum ItemCategory { burger, sandwich, meal, side, drink }

extension ItemCategoryLabel on ItemCategory {
  String get label {
    switch (this) {
      case ItemCategory.burger:
        return 'برجر';
      case ItemCategory.sandwich:
        return 'سندوتشات';
      case ItemCategory.meal:
        return 'وجبات';
      case ItemCategory.side:
        return 'إضافات وبطاطا';
      case ItemCategory.drink:
        return 'مشروبات';
    }
  }
}

/// صنف واحد في قائمة مطعم (قابل للتعديل من الشاشة).
class MenuItem {
  String name;
  double price;
  ItemCategory category;
  bool enabledForDistribution;

  MenuItem({
    required this.name,
    required this.price,
    this.category = ItemCategory.sandwich,
    this.enabledForDistribution = true,
  });

  MenuItem copy() => MenuItem(
    name: name,
    price: price,
    category: category,
    enabledForDistribution: enabledForDistribution,
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'price': price,
    'category': category.name,
    'enabled': enabledForDistribution,
  };

  factory MenuItem.fromJson(Map<String, dynamic> json) {
    ItemCategory category = ItemCategory.sandwich;
    for (final value in ItemCategory.values) {
      if (value.name == json['category']) category = value;
    }
    return MenuItem(
      name: (json['name'] ?? '').toString(),
      price: (json['price'] is num) ? (json['price'] as num).toDouble() : 0,
      category: category,
      enabledForDistribution: json['enabled'] != false,
    );
  }
}

/// يوحّد أرقام هواتف ليبيا على الصيغة الدولية +218:
/// +218912345678 و 0912345678 و 218912345678 و 912345678
/// و 00218912345678 كلها تصبح +218912345678.
/// الأرقام غير الليبية/غير المكتملة تُرجع بعد تنظيف المسافات والشرطات فقط.
String normalizeLibyaPhone(String raw) {
  final text = raw.trim().replaceAll(RegExp(r'[\s\-()]'), '');
  if (text.isEmpty) return '';
  final hasPlus = text.startsWith('+');
  final digits = text.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return text;
  if (hasPlus) return '+$digits';
  if (digits.startsWith('00218')) return '+218${digits.substring(5)}';
  if (digits.startsWith('218') && digits.length >= 12) return '+$digits';
  if (digits.startsWith('0')) return '+218${digits.substring(1)}';
  if (digits.length == 9 && digits.startsWith('9')) return '+218$digits';
  return digits;
}

/// هل الرقم هاتف ليبي متنقل صالح بعد التوحيد؟ (+218 ثم 9 أرقام تبدأ بـ 9)
bool isValidLibyaPhone(String raw) =>
    RegExp(r'^\+2189\d{8}$').hasMatch(normalizeLibyaPhone(raw));

/// كل المطاعم التي لها قائمة (قابلة للمشاركة في التوليد).
List<RestaurantProfile> restaurantsWithMenus(
  List<RestaurantProfile> restaurants,
) => restaurants.where((r) => r.menu.isNotEmpty).toList();

/// معرّفات كل المطاعم المشمولة (الكل) بترتيب القائمة.
List<String> includedIdsForAllRestaurants(
  List<RestaurantProfile> restaurants,
) => [for (final r in restaurantsWithMenus(restaurants)) r.id];

/// تنظيف الاختيار المحفوظ: إسقاط المعرفات المحذوفة/المكررة/بلا قائمة.
List<String> pruneIncludedIds(
  List<RestaurantProfile> restaurants,
  List<String> includedIds,
) {
  final valid = {for (final r in restaurantsWithMenus(restaurants)) r.id};
  final seen = <String>{};
  return [
    for (final id in includedIds)
      if (valid.contains(id) && seen.add(id)) id,
  ];
}

/// المطاعم المشمولة فعلياً في التوليد من الاختيار المحفوظ.
/// الاختيار الفارغ (أول تشغيل/بيانات قديمة) يعني الكل، وإذا لم يطابق
/// الاختيار أي مطعم حالي (حُذف مثلاً) نرجع للكل بدل توليد صفر فواتير.
List<RestaurantProfile> resolveIncludedRestaurants(
  List<RestaurantProfile> restaurants,
  List<String> includedIds,
) {
  final all = restaurantsWithMenus(restaurants);
  if (includedIds.isEmpty) return all;
  final saved = includedIds.toSet();
  final picked = all.where((r) => saved.contains(r.id)).toList();
  return picked.isEmpty ? all : picked;
}

/// تبديل مطعم واحد في الاختيار (منطق التشك بوكس)، ويُرجع الاختيار الجديد.
/// يبدأ من المشمول فعلياً الآن (الكل إن كان الاختيار فارغاً)، ويمنع
/// إلغاء آخر مطعم حتى لا يتحول الاختيار فجأة إلى الكل.
List<String> toggleIncludedRestaurantId(
  List<RestaurantProfile> restaurants,
  List<String> includedIds,
  String restaurantId,
) {
  final all = restaurantsWithMenus(restaurants);
  if (all.isEmpty || !all.any((r) => r.id == restaurantId)) {
    return pruneIncludedIds(restaurants, includedIds);
  }
  final effectiveIds = [
    for (final r in resolveIncludedRestaurants(restaurants, includedIds)) r.id,
  ];
  if (effectiveIds.contains(restaurantId)) {
    if (effectiveIds.length <= 1) return effectiveIds;
    return [
      for (final r in all)
        if (r.id != restaurantId && effectiveIds.contains(r.id)) r.id,
    ];
  }
  return [
    for (final r in all)
      if (r.id == restaurantId || effectiveIds.contains(r.id)) r.id,
  ];
}

/// بيانات مطعم تظهر على رأس الفاتورة مع قائمته.
class RestaurantProfile {
  final String receiptTitle;

  /// معرّف ثابت لا يتغير بتغير الاسم، حتى تبقى المجموعات والاختيارات
  /// مرتبطة بالمطعم نفسه حتى بعد إعادة تسميته.
  String id;
  String name;
  String address;
  final List<MenuItem> menu;

  RestaurantProfile({
    required this.receiptTitle,
    required this.name,
    required this.address,
    required this.menu,
    String? id,
  }) : id = id ?? _makeId(name);

  static String _makeId(String seedText) {
    var hash = 5381;
    for (final unit in seedText.codeUnits) {
      hash = ((hash * 33) ^ unit) & 0x7fffffff;
    }
    return 'r_$hash';
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'receiptTitle': receiptTitle,
    'name': name,
    'address': address,
    'menu': menu.map((item) => item.toJson()).toList(),
  };

  factory RestaurantProfile.fromJson(Map<String, dynamic> json) {
    final rawMenu = json['menu'];
    final items = <MenuItem>[];
    if (rawMenu is List) {
      for (final entry in rawMenu) {
        if (entry is Map) {
          items.add(MenuItem.fromJson(Map<String, dynamic>.from(entry)));
        }
      }
    }
    final name = (json['name'] ?? '').toString();
    return RestaurantProfile(
      id: (json['id'] ?? '').toString().isEmpty
          ? null
          : (json['id'] ?? '').toString(),
      receiptTitle: (json['receiptTitle'] ?? 'إيصال طلب بريستو').toString(),
      name: name,
      address: (json['address'] ?? '').toString(),
      menu: items,
    );
  }
}

/// مجموعة مطاعم محفوظة باسم يختاره المستخدم (مثل «مطاعم السراج»):
/// يدخلها مرة واحدة، وبعدها يطبقها على توليد الشهر/الفترة بضغطة واحدة.
/// تُحفظ بمعرّفات المطاعم الثابتة فلا تنكسر عند إعادة تسمية مطعم.
class RestaurantGroup {
  String name;
  final List<String> restaurantIds;

  RestaurantGroup({required this.name, required this.restaurantIds});

  Map<String, dynamic> toJson() => {
    'name': name,
    'restaurantIds': restaurantIds,
  };

  factory RestaurantGroup.fromJson(Map<String, dynamic> json) {
    final raw = json['restaurantIds'];
    return RestaurantGroup(
      name: (json['name'] ?? 'مجموعة').toString(),
      restaurantIds: raw is List
          ? [for (final e in raw) e.toString()]
          : <String>[],
    );
  }
}

/// سطر صنف واحد داخل فاتورة مُولّدة.
class InvoiceLine {
  final String name;
  final double price;
  final int quantity;

  const InvoiceLine({
    required this.name,
    required this.price,
    required this.quantity,
  });

  double get subtotal => price * quantity;
}

/// فاتورة وردية واحدة ليوم عمل (ليل غالباً، أو استثنائية).
class GeneratedShiftInvoice {
  final DateTime date;
  final String orderNumber;

  /// وقت الطلب كنص (محفوظ للتوافق؛ الفاتورة تعرض التاريخ فقط).
  final String timeText;
  final double deliveryFee;
  final List<InvoiceLine> lines;
  final RestaurantProfile? restaurant;
  final bool isExtra;
  final String? note;

  GeneratedShiftInvoice({
    required this.date,
    required this.orderNumber,
    required this.timeText,
    required this.deliveryFee,
    required this.lines,
    this.restaurant,
    this.isExtra = false,
    this.note,
  });

  double get subtotal => lines.fold(0.0, (sum, line) => sum + line.subtotal);
  double get total => subtotal + deliveryFee;
}

/// إعدادات فريق: نقطة مرجعية لحساب الروتيشن 2/2/2.
class TeamConfig {
  String name;
  DateTime anchorDate;
  int anchorSlot;

  TeamConfig({
    required this.name,
    required this.anchorDate,
    required this.anchorSlot,
  });

  Map<String, dynamic> toJson() => {
    'name': name,
    'anchorDate': DateTime(
      anchorDate.year,
      anchorDate.month,
      anchorDate.day,
    ).toIso8601String(),
    'anchorSlot': anchorSlot,
  };

  factory TeamConfig.fromJson(Map<String, dynamic> json) {
    final date = DateTime.tryParse((json['anchorDate'] ?? '').toString());
    final slot = json['anchorSlot'];
    return TeamConfig(
      name: (json['name'] ?? 'فريق').toString(),
      anchorDate: date ?? DateTime(2026, 12, 1),
      anchorSlot: slot is num ? slot.toInt() : 0,
    );
  }
}

/// الفرق الثلاثة في الروتيشن: لكل فريق اسم يكتبه المستخدم ومرجعية
/// خاصة (تاريخ + خانة: أول صبح/ثاني صبح/أول ليل/ثاني ليل/راحة...).
/// الفريق المختار حالياً هو الذي تُحسب أيامه وتُوزع ميزانيته.
class TeamsConfig {
  final List<TeamConfig> teams;
  int selectedIndex;

  TeamsConfig({required this.teams, this.selectedIndex = 0});

  TeamConfig get selected => teams[selectedIndex.clamp(0, teams.length - 1)];

  factory TeamsConfig.defaults() => TeamsConfig(
    teams: [
      TeamConfig(
        name: 'الفريق الأول',
        anchorDate: DateTime(2026, 12, 1),
        anchorSlot: 0,
      ),
      TeamConfig(
        name: 'الفريق الثاني',
        anchorDate: DateTime(2026, 12, 1),
        anchorSlot: 2,
      ),
      TeamConfig(
        name: 'الفريق الثالث',
        anchorDate: DateTime(2026, 12, 1),
        anchorSlot: 4,
      ),
    ],
  );

  Map<String, dynamic> toJson() => {
    'teams': teams.map((t) => t.toJson()).toList(),
    'selectedIndex': selectedIndex,
  };

  factory TeamsConfig.fromJson(Map<String, dynamic> json) {
    final raw = json['teams'];
    final teams = <TeamConfig>[];
    if (raw is List) {
      for (final entry in raw) {
        if (entry is Map) {
          teams.add(TeamConfig.fromJson(Map<String, dynamic>.from(entry)));
        }
      }
    }
    if (teams.isEmpty) return TeamsConfig.defaults();
    final sel = json['selectedIndex'];
    return TeamsConfig(
      teams: teams,
      selectedIndex: sel is num ? sel.toInt().clamp(0, teams.length - 1) : 0,
    );
  }
}

/// أسماء الشهور العربية لعرض التاريخ في الواجهة والفاتورة.
const List<String> arabicMonthNames = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

/// مطعم افتراضي لفاتورة يدوية لم تُختر لها قائمة مطعم.
RestaurantProfile fallbackRestaurant() => RestaurantProfile(
  receiptTitle: 'فاتورة طلب',
  name: 'مطعم بريستو',
  address: 'طرابلس، ليبيا — شارع الجمهورية',
  menu: const [],
);

/// نسخة عميقة قابلة للتعديل من المطاعم الافتراضية.
List<RestaurantProfile> freshDefaultRestaurants() => [
  for (final r in defaultRestaurants)
    RestaurantProfile(
      receiptTitle: r.receiptTitle,
      name: r.name,
      address: r.address,
      menu: [for (final m in r.menu) m.copy()],
    ),
];

final List<RestaurantProfile> defaultRestaurants = [
  RestaurantProfile(
    receiptTitle: 'إيصال طلب بريستو',
    name: 'سبارو - السراج',
    address: 'السراج - طريق المواشي',
    menu: [
      MenuItem(
        name: 'ساندوتش تويستر هالبينو',
        price: 17.0,
        category: ItemCategory.sandwich,
      ),
      MenuItem(
        name: 'اكسترا فاير تشكن',
        price: 18.0,
        category: ItemCategory.sandwich,
      ),
      MenuItem(
        name: 'تويستر ساندوتش - تورتيلا',
        price: 15.0,
        category: ItemCategory.sandwich,
      ),
      MenuItem(
        name: 'ساندوتش اسكالوب - خبزة',
        price: 18.0,
        category: ItemCategory.sandwich,
      ),
      MenuItem(
        name: 'فاهيتا دجاج - خبزة',
        price: 17.0,
        category: ItemCategory.sandwich,
      ),
      MenuItem(
        name: 'ساندوتش اكسترا فاير مشوي',
        price: 19.0,
        category: ItemCategory.sandwich,
      ),
      MenuItem(
        name: 'فاهيتا دجاج - تورتيلا',
        price: 17.0,
        category: ItemCategory.sandwich,
      ),
      MenuItem(
        name: 'برجر دجاج مشوي - دبل',
        price: 18.0,
        category: ItemCategory.burger,
      ),
      MenuItem(name: 'برجر ماشروم', price: 17.0, category: ItemCategory.burger),
      MenuItem(name: 'دبل زنجر', price: 18.0, category: ItemCategory.burger),
      MenuItem(name: 'كلاسيك برجر', price: 16.0, category: ItemCategory.burger),
      MenuItem(name: 'برجر عربي', price: 17.0, category: ItemCategory.burger),
      MenuItem(
        name: 'هاليبينو برجر',
        price: 16.0,
        category: ItemCategory.burger,
      ),
    ],
  ),
  RestaurantProfile(
    receiptTitle: 'إيصال طلب بريستو',
    name: 'العاصمة - السراج',
    address: 'السراج - طرابلس',
    menu: [
      MenuItem(
        name: 'ساندوتش اسكالوب مقلي - فطيرة',
        price: 20.0,
        category: ItemCategory.sandwich,
      ),
      MenuItem(
        name: 'اسكالوب مقلي بالجبنة - فطيرة',
        price: 21.0,
        category: ItemCategory.sandwich,
      ),
      MenuItem(
        name: 'اسكالوب جامبو - فطيرة',
        price: 25.0,
        category: ItemCategory.sandwich,
      ),
      MenuItem(
        name: 'تشكن بانيه - دبل',
        price: 20.0,
        category: ItemCategory.sandwich,
      ),
      MenuItem(
        name: 'ساندوتش تويستر',
        price: 22.0,
        category: ItemCategory.sandwich,
      ),
      MenuItem(
        name: 'ساندوتش مايتي زنجر',
        price: 24.0,
        category: ItemCategory.sandwich,
      ),
      MenuItem(
        name: 'ساندوتش لافينو',
        price: 23.0,
        category: ItemCategory.sandwich,
      ),
      MenuItem(
        name: 'ساندوتش تويستر - بوكس',
        price: 25.0,
        category: ItemCategory.sandwich,
      ),
      MenuItem(
        name: 'ساندوتش فاهيتا دجاج وطني',
        price: 18.0,
        category: ItemCategory.sandwich,
      ),
      MenuItem(name: 'بيتزا دجاج', price: 27.0, category: ItemCategory.meal),
      MenuItem(name: 'بيتزا تن', price: 22.0, category: ItemCategory.meal),
      MenuItem(
        name: 'بيتزا فقاع و تن',
        price: 23.0,
        category: ItemCategory.meal,
      ),
      MenuItem(name: 'بيتزا خضروات', price: 22.0, category: ItemCategory.meal),
      MenuItem(
        name: 'برجر فرن لحم - دبل',
        price: 31.0,
        category: ItemCategory.burger,
      ),
      MenuItem(
        name: 'برجر فرن دجاج - دبل',
        price: 26.0,
        category: ItemCategory.burger,
      ),
      MenuItem(
        name: 'ليباني اسكالوب',
        price: 29.0,
        category: ItemCategory.meal,
      ),
      MenuItem(name: 'ليباني دجاج', price: 29.0, category: ItemCategory.meal),
      MenuItem(name: 'كالزوني دجاج', price: 27.0, category: ItemCategory.meal),
      MenuItem(
        name: 'باقيت كبدة',
        price: 32.0,
        category: ItemCategory.sandwich,
      ),
      MenuItem(name: 'مقلوبة كبدة', price: 29.0, category: ItemCategory.meal),
    ],
  ),
  RestaurantProfile(
    receiptTitle: 'إيصال طلب بريستو',
    name: 'لوس اندلس - السراج',
    address: 'السراج - طرابلس',
    menu: [
      MenuItem(
        name: 'كاليفورنيا برجر',
        price: 20.0,
        category: ItemCategory.burger,
      ),
      MenuItem(
        name: 'برجر سلوبي جو مفروم لحم بالجبنة',
        price: 19.0,
        category: ItemCategory.burger,
      ),
      MenuItem(
        name: 'برجر تشكن اريبيا',
        price: 15.0,
        category: ItemCategory.burger,
      ),
      MenuItem(
        name: 'برجر تشكن اريبيا بالجبنة',
        price: 16.0,
        category: ItemCategory.burger,
      ),
      MenuItem(
        name: 'برجر تشيزي نقي',
        price: 20.0,
        category: ItemCategory.burger,
      ),
      MenuItem(
        name: 'تريبوليتانيا برجر - دبل',
        price: 32.0,
        category: ItemCategory.burger,
      ),
      MenuItem(
        name: 'برجر سلوبي جو مفروم لحم بالبيض والجبنة',
        price: 20.0,
        category: ItemCategory.burger,
      ),
      MenuItem(
        name: 'برجر اورجينال تشيز',
        price: 20.0,
        category: ItemCategory.burger,
      ),
      MenuItem(
        name: 'برجر اورجينال تشيز - دبل',
        price: 30.0,
        category: ItemCategory.burger,
      ),
    ],
  ),
  RestaurantProfile(
    receiptTitle: 'إيصال طلب بريستو',
    name: 'مطبخ بريمو - السراج',
    address: 'السراج - طرابلس',
    menu: [
      MenuItem(
        name: 'وجبة كسكسي مسقي لحم قعود',
        price: 40.0,
        category: ItemCategory.meal,
      ),
      MenuItem(
        name: 'وجبة رشدة مسقية دجاج',
        price: 30.0,
        category: ItemCategory.meal,
      ),
      MenuItem(
        name: 'وجبة ارز بالخلطه دجاج',
        price: 35.0,
        category: ItemCategory.meal,
      ),
      MenuItem(
        name: 'وجبة فتات دجاج',
        price: 30.0,
        category: ItemCategory.meal,
      ),
      MenuItem(
        name: 'وجبة فتات لحم قعود',
        price: 40.0,
        category: ItemCategory.meal,
      ),
      MenuItem(
        name: 'وجبة رشدة مسقية لحم قعود',
        price: 40.0,
        category: ItemCategory.meal,
      ),
      MenuItem(
        name: 'وجبة ارز مسقي لحم قعود',
        price: 40.0,
        category: ItemCategory.meal,
      ),
      MenuItem(
        name: 'وجبة ارز مسقي دجاج',
        price: 30.0,
        category: ItemCategory.meal,
      ),
      MenuItem(
        name: 'وجبة كسكسي مسقي دجاج',
        price: 30.0,
        category: ItemCategory.meal,
      ),
      MenuItem(
        name: 'قعد كسكسي مسقي',
        price: 60.0,
        category: ItemCategory.meal,
      ),
      MenuItem(name: 'قعد فتات', price: 60.0, category: ItemCategory.meal),
      MenuItem(name: 'قعد ارز مسقي', price: 60.0, category: ItemCategory.meal),
      MenuItem(
        name: 'وجبة ارز بالخلطة',
        price: 21.0,
        category: ItemCategory.meal,
      ),
      MenuItem(
        name: 'وجبة رشدة مسقية لحم خروف',
        price: 50.0,
        category: ItemCategory.meal,
      ),
    ],
  ),
  RestaurantProfile(
    receiptTitle: 'إيصال طلب بريستو',
    name: 'فروج الزين - جنزور',
    address: 'جنزور - طرابلس',
    menu: [
      MenuItem(
        name: 'بوكس شاورما عربي دجاج حجم صغير',
        price: 21.0,
        category: ItemCategory.meal,
      ),
      MenuItem(
        name: 'صحن شاورما دجاج جوسي',
        price: 24.0,
        category: ItemCategory.meal,
      ),
      MenuItem(
        name: 'شاورما دجاج - فطيرة',
        price: 14.0,
        category: ItemCategory.sandwich,
      ),
      MenuItem(
        name: 'وجبة فتة شاورما دجاج',
        price: 23.0,
        category: ItemCategory.meal,
      ),
      MenuItem(
        name: 'ساندوتش تشكن تويستر',
        price: 20.0,
        category: ItemCategory.sandwich,
      ),
      MenuItem(
        name: 'تاكوس دجاج مقلي',
        price: 25.0,
        category: ItemCategory.sandwich,
      ),
      MenuItem(
        name: 'ساندوتش تشكن اسكالوب',
        price: 21.0,
        category: ItemCategory.sandwich,
      ),
      MenuItem(
        name: 'ساندوتش تشكن كرسبي',
        price: 19.0,
        category: ItemCategory.sandwich,
      ),
      MenuItem(
        name: 'وجبة دجاجة محمرة كاملة',
        price: 65.0,
        category: ItemCategory.meal,
      ),
      MenuItem(
        name: 'وجبة ربع دجاجة محمرة',
        price: 23.0,
        category: ItemCategory.meal,
      ),
      MenuItem(
        name: 'وجبة نصف دجاجة محمرة',
        price: 36.0,
        category: ItemCategory.meal,
      ),
      MenuItem(
        name: 'وجبة ستربس - 5 قطع',
        price: 45.0,
        category: ItemCategory.meal,
      ),
      MenuItem(
        name: 'وجبة اسكالوب مقلي - شريحتين',
        price: 25.0,
        category: ItemCategory.meal,
      ),
      MenuItem(
        name: 'وجبة بروستد - 5 قطع',
        price: 65.0,
        category: ItemCategory.meal,
      ),
      MenuItem(
        name: 'وجبة بروستد - 3 قطع',
        price: 40.0,
        category: ItemCategory.meal,
      ),
    ],
  ),
  RestaurantProfile(
    receiptTitle: 'إيصال طلب بريستو',
    name: 'بيتزا المختار - جنزور',
    address: 'جنزور - طرابلس',
    menu: [
      MenuItem(
        name: 'بيتزا المختار تن',
        price: 10.0,
        category: ItemCategory.meal,
      ),
    ],
  ),
  RestaurantProfile(
    receiptTitle: 'إيصال طلب بريستو',
    name: 'سراج للمأكولات الشعبية',
    address: 'طريق المواشي - السراج',
    menu: [
      MenuItem(name: 'كسكسي دجاج', price: 28.0, category: ItemCategory.meal),
      MenuItem(
        name: 'رز دجاج بورديم',
        price: 28.0,
        category: ItemCategory.meal,
      ),
      MenuItem(name: 'رشته بدجاج', price: 28.0, category: ItemCategory.meal),
      MenuItem(
        name: 'مكرونه صالصة دجاج',
        price: 28.0,
        category: ItemCategory.meal,
      ),
      MenuItem(
        name: 'رز كبسة بدجاج بورديم',
        price: 28.0,
        category: ItemCategory.meal,
      ),
      MenuItem(
        name: 'مكرونه جاريه بدجاج',
        price: 28.0,
        category: ItemCategory.meal,
      ),
      MenuItem(
        name: 'وجبات دجاج محمر',
        price: 28.0,
        category: ItemCategory.meal,
      ),
      MenuItem(
        name: 'وجبات بورديم دجاج',
        price: 28.0,
        category: ItemCategory.meal,
      ),
      MenuItem(
        name: 'وجبات دجاج مشوي',
        price: 28.0,
        category: ItemCategory.meal,
      ),
      MenuItem(
        name: 'كسكسي لحم خروف وطني',
        price: 35.0,
        category: ItemCategory.meal,
      ),
      MenuItem(
        name: 'رز بلحم الخروف',
        price: 35.0,
        category: ItemCategory.meal,
      ),
      MenuItem(
        name: 'رشته باللحم الخروف',
        price: 35.0,
        category: ItemCategory.meal,
      ),
      MenuItem(
        name: 'مكرونه صالصة لحم',
        price: 35.0,
        category: ItemCategory.meal,
      ),
      MenuItem(
        name: 'رز بلاو كبدة ومكسرات',
        price: 35.0,
        category: ItemCategory.meal,
      ),
      MenuItem(name: 'رز برياني', price: 35.0, category: ItemCategory.meal),
      MenuItem(
        name: 'رز كبسة بلحم الخروف',
        price: 35.0,
        category: ItemCategory.meal,
      ),
      MenuItem(
        name: 'مكرونه جاريه بالحم',
        price: 35.0,
        category: ItemCategory.meal,
      ),
      MenuItem(
        name: 'وجبات لحم مغموم',
        price: 35.0,
        category: ItemCategory.meal,
      ),
      MenuItem(
        name: 'وجبات حمام محشي',
        price: 35.0,
        category: ItemCategory.meal,
      ),
      MenuItem(name: 'كسكسي بالحوت', price: 45.0, category: ItemCategory.meal),
      MenuItem(
        name: 'وجبات سمك حوت مشوي',
        price: 45.0,
        category: ItemCategory.meal,
      ),
      MenuItem(
        name: 'وجبات سمك مقلي',
        price: 45.0,
        category: ItemCategory.meal,
      ),
      MenuItem(
        name: 'طبيخة فواكه البحر',
        price: 45.0,
        category: ItemCategory.meal,
      ),
      MenuItem(
        name: 'كسكسي بالعصبان الوطني',
        price: 65.0,
        category: ItemCategory.meal,
      ),
      MenuItem(name: 'رز بالعصبان', price: 65.0, category: ItemCategory.meal),
      MenuItem(name: 'رشته بالعصبان', price: 65.0, category: ItemCategory.meal),
      MenuItem(name: 'رز بالخضره', price: 30.0, category: ItemCategory.meal),
      MenuItem(name: 'كسكسي بالخضرا', price: 30.0, category: ItemCategory.meal),
      MenuItem(name: 'رشته بالخضرا', price: 30.0, category: ItemCategory.meal),
      MenuItem(
        name: 'مكرونه صالصة بلاجبان',
        price: 30.0,
        category: ItemCategory.meal,
      ),
    ],
  ),
];
