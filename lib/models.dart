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

class MenuItem {
  final String name;
  double price;
  ItemCategory category;
  bool enabledForDistribution;

  MenuItem({
    required this.name,
    required this.price,
    this.category = ItemCategory.sandwich,
    this.enabledForDistribution = true,
  });
}

class RestaurantProfile {
  final String receiptTitle;
  String name;
  String address;
  final List<MenuItem> menu;

  RestaurantProfile({
    required this.receiptTitle,
    required this.name,
    required this.address,
    required this.menu,
  });
}

class InvoiceLine {
  final String name;
  final double price;
  final int quantity;

  InvoiceLine({
    required this.name,
    required this.price,
    required this.quantity,
  });

  double get subtotal => price * quantity;
}

class GeneratedShiftInvoice {
  final DateTime date;
  final String orderNumber;
  final String timeText;
  final double deliveryFee;
  final List<InvoiceLine> lines;
  final bool isExtra;
  final String? note;

  GeneratedShiftInvoice({
    required this.date,
    required this.orderNumber,
    required this.timeText,
    required this.deliveryFee,
    required this.lines,
    this.isExtra = false,
    this.note,
  });

  double get subtotal => lines.fold(0, (s, l) => s + l.subtotal);
  double get total => subtotal + deliveryFee;
}

List<MenuItem> presetBurgersAndSandwiches() => [
      MenuItem(name: 'برجر عربي + جبنة شيدر', price: 18.0, category: ItemCategory.burger),
      MenuItem(name: 'دبل زنجر برجر', price: 18.0, category: ItemCategory.burger),
      MenuItem(name: 'كلاسيك برجر', price: 16.0, category: ItemCategory.burger),
      MenuItem(name: 'برجر عربي', price: 17.0, category: ItemCategory.burger),
      MenuItem(name: 'هاليبينو برجر', price: 16.0, category: ItemCategory.burger),
      MenuItem(name: 'سماش برجر دبل', price: 21.0, category: ItemCategory.burger),
      MenuItem(name: 'تويستر ساندوتش - تورتيلا', price: 15.0, category: ItemCategory.sandwich),
      MenuItem(name: 'فاهيتا دجاج - خبزة', price: 17.0, category: ItemCategory.sandwich),
      MenuItem(name: 'ساندوتش اكسترا فاير مشوي', price: 19.0, category: ItemCategory.sandwich),
      MenuItem(name: 'فاهيتا دجاج - تورتيلا', price: 17.0, category: ItemCategory.sandwich),
      MenuItem(name: 'ساندوتش تويستر هالبينو', price: 17.0, category: ItemCategory.sandwich),
      MenuItem(name: 'اكسترا فاير تشكن', price: 18.0, category: ItemCategory.sandwich),
      MenuItem(name: 'ساندوتش اسكالوب - خبزة', price: 18.0, category: ItemCategory.sandwich),
      MenuItem(name: 'صاروخ شاورما دجاج', price: 16.0, category: ItemCategory.sandwich),
      MenuItem(name: 'ساندوتش كرسبي حار', price: 17.0, category: ItemCategory.sandwich),
      MenuItem(name: 'ساندوتش فيلي ستيك', price: 23.0, category: ItemCategory.sandwich),
      MenuItem(name: 'بطاطا ثومية كبيرة', price: 10.0, category: ItemCategory.side),
      MenuItem(name: 'حلقات بصل مقرمشة', price: 11.0, category: ItemCategory.side),
      MenuItem(name: 'ناجتس دجاج (6 قطع)', price: 14.0, category: ItemCategory.side),
      MenuItem(name: 'مشروب غازي بارد', price: 4.0, category: ItemCategory.drink),
    ];

final List<RestaurantProfile> defaultRestaurants = [
  RestaurantProfile(
    receiptTitle: 'إيصال طلب بريستو',
    name: 'سبارو - السراج',
    address: 'السراج - طريق المواشي',
    menu: presetBurgersAndSandwiches(),
  ),
  RestaurantProfile(
    receiptTitle: 'إيصال طلب بريستو',
    name: 'شاورما السلطان - طرابلس',
    address: 'قرقارش - طرابلس',
    menu: [
      MenuItem(name: 'صاروخ شاورما دجاج', price: 16.0, category: ItemCategory.sandwich),
      MenuItem(name: 'وجبة عربي دجاج', price: 24.0, category: ItemCategory.meal),
      MenuItem(name: 'ساندوتش كرسبي', price: 17.0, category: ItemCategory.sandwich),
      MenuItem(name: 'بطاطا ثومية كبيرة', price: 10.0, category: ItemCategory.side),
      MenuItem(name: 'عصير طبيعي', price: 7.0, category: ItemCategory.drink),
    ],
  ),
  RestaurantProfile(
    receiptTitle: 'إيصال طلب بريستو',
    name: 'بيتزا وباستا السراج',
    address: 'السراج - شارع الخدمات',
    menu: [
      MenuItem(name: 'بيتزا مارجريتا وسط', price: 22.0, category: ItemCategory.meal),
      MenuItem(name: 'بيتزا دجاج باربكيو', price: 26.0, category: ItemCategory.meal),
      MenuItem(name: 'باستا ألفريدو', price: 21.0, category: ItemCategory.meal),
      MenuItem(name: 'ساندوتش فيلي ستيك', price: 23.0, category: ItemCategory.sandwich),
      MenuItem(name: 'خبز بالثوم', price: 9.0, category: ItemCategory.side),
    ],
  ),
];
