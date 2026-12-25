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

  double get subtotal => lines.fold(0, (s, l) => s + l.subtotal);
  double get total => subtotal + deliveryFee;
}

class TeamConfig {
  String name;
  DateTime anchorDate;
  int anchorSlot;

  TeamConfig({
    required this.name,
    required this.anchorDate,
    required this.anchorSlot,
  });
}

final List<RestaurantProfile> defaultRestaurants = [
  RestaurantProfile(
    receiptTitle: 'إيصال طلب بريستو',
    name: 'سبارو - السراج',
    address: 'السراج - طريق المواشي',
    menu: [
      MenuItem(name: 'ساندوتش تويستر هالبينو', price: 17.0, category: ItemCategory.sandwich),
      MenuItem(name: 'اكسترا فاير تشكن', price: 18.0, category: ItemCategory.sandwich),
      MenuItem(name: 'تويستر ساندوتش - تورتيلا', price: 15.0, category: ItemCategory.sandwich),
      MenuItem(name: 'ساندوتش اسكالوب - خبزة', price: 18.0, category: ItemCategory.sandwich),
      MenuItem(name: 'فاهيتا دجاج - خبزة', price: 17.0, category: ItemCategory.sandwich),
      MenuItem(name: 'ساندوتش اكسترا فاير مشوي', price: 19.0, category: ItemCategory.sandwich),
      MenuItem(name: 'فاهيتا دجاج - تورتيلا', price: 17.0, category: ItemCategory.sandwich),
      MenuItem(name: 'برجر دجاج مشوي - دبل', price: 18.0, category: ItemCategory.burger),
      MenuItem(name: 'برجر ماشروم', price: 17.0, category: ItemCategory.burger),
      MenuItem(name: 'دبل زنجر', price: 18.0, category: ItemCategory.burger),
      MenuItem(name: 'كلاسيك برجر', price: 16.0, category: ItemCategory.burger),
      MenuItem(name: 'برجر عربي', price: 17.0, category: ItemCategory.burger),
      MenuItem(name: 'هاليبينو برجر', price: 16.0, category: ItemCategory.burger),
    ],
  ),
    RestaurantProfile(
    receiptTitle: 'إيصال طلب بريستو',
    name: 'فروج الزين - جنزور',
    address: 'جنزور - طرابلس',
    menu: [
      MenuItem(name: 'بوكس شاورما عربي دجاج حجم صغير', price: 21.0, category: ItemCategory.meal),
      MenuItem(name: 'صحن شاورما دجاج جوسي', price: 24.0, category: ItemCategory.meal),
      MenuItem(name: 'شاورما دجاج - فطيرة', price: 14.0, category: ItemCategory.sandwich),
      MenuItem(name: 'وجبة فتة شاورما دجاج', price: 23.0, category: ItemCategory.meal),
      MenuItem(name: 'ساندوتش تشكن تويستر', price: 20.0, category: ItemCategory.sandwich),
      MenuItem(name: 'تاكوس دجاج مقلي', price: 25.0, category: ItemCategory.sandwich),
      MenuItem(name: 'ساندوتش تشكن اسكالوب', price: 21.0, category: ItemCategory.sandwich),
      MenuItem(name: 'ساندوتش تشكن كرسبي', price: 19.0, category: ItemCategory.sandwich),
      MenuItem(name: 'وجبة دجاجة محمرة كاملة', price: 65.0, category: ItemCategory.meal),
      MenuItem(name: 'وجبة ربع دجاجة محمرة', price: 23.0, category: ItemCategory.meal),
      MenuItem(name: 'وجبة نصف دجاجة محمرة', price: 36.0, category: ItemCategory.meal),
      MenuItem(name: 'وجبة ستربس - 5 قطع', price: 45.0, category: ItemCategory.meal),
      MenuItem(name: 'وجبة اسكالوب مقلي - شريحتين', price: 25.0, category: ItemCategory.meal),
      MenuItem(name: 'وجبة بروستد - 5 قطع', price: 65.0, category: ItemCategory.meal),
      MenuItem(name: 'وجبة بروستد - 3 قطع', price: 40.0, category: ItemCategory.meal),
    ],
  ),
  RestaurantProfile(
    receiptTitle: 'إيصال طلب بريستو',
    name: 'بيتزا المختار - جنزور',
    address: 'جنزور - طرابلس',
    menu: [
      MenuItem(name: 'بيتزا المختار تن', price: 10.0, category: ItemCategory.meal),
    ],
  ),
  RestaurantProfile(
    receiptTitle: 'إيصال طلب بريستو',
    name: 'سراج للمأكولات الشعبية',
    address: 'طريق المواشي - السراج',
    menu: [
      MenuItem(name: 'كسكسي دجاج', price: 28.0, category: ItemCategory.meal),
      MenuItem(name: 'رز دجاج بورديم', price: 28.0, category: ItemCategory.meal),
      MenuItem(name: 'رشته بدجاج', price: 28.0, category: ItemCategory.meal),
      MenuItem(name: 'مكرونه صالصة دجاج', price: 28.0, category: ItemCategory.meal),
      MenuItem(name: 'رز كبسة بدجاج بورديم', price: 28.0, category: ItemCategory.meal),
      MenuItem(name: 'مكرونه جاريه بدجاج', price: 28.0, category: ItemCategory.meal),
      MenuItem(name: 'وجبات دجاج محمر', price: 28.0, category: ItemCategory.meal),
      MenuItem(name: 'وجبات بورديم دجاج', price: 28.0, category: ItemCategory.meal),
      MenuItem(name: 'وجبات دجاج مشوي', price: 28.0, category: ItemCategory.meal),
      MenuItem(name: 'كسكسي لحم خروف وطني', price: 35.0, category: ItemCategory.meal),
      MenuItem(name: 'رز بلحم الخروف', price: 35.0, category: ItemCategory.meal),
      MenuItem(name: 'رشته باللحم الخروف', price: 35.0, category: ItemCategory.meal),
      MenuItem(name: 'مكرونه صالصة لحم', price: 35.0, category: ItemCategory.meal),
      MenuItem(name: 'رز بلاو كبدة ومكسرات', price: 35.0, category: ItemCategory.meal),
      MenuItem(name: 'رز برياني', price: 35.0, category: ItemCategory.meal),
      MenuItem(name: 'رز كبسة بلحم الخروف', price: 35.0, category: ItemCategory.meal),
      MenuItem(name: 'مكرونه جاريه بالحم', price: 35.0, category: ItemCategory.meal),
      MenuItem(name: 'وجبات لحم مغموم', price: 35.0, category: ItemCategory.meal),
      MenuItem(name: 'وجبات حمام محشي', price: 35.0, category: ItemCategory.meal),
      MenuItem(name: 'كسكسي بالحوت', price: 45.0, category: ItemCategory.meal),
      MenuItem(name: 'وجبات سمك حوت مشوي', price: 45.0, category: ItemCategory.meal),
      MenuItem(name: 'وجبات سمك مقلي', price: 45.0, category: ItemCategory.meal),
      MenuItem(name: 'طبيخة فواكه البحر', price: 45.0, category: ItemCategory.meal),
      MenuItem(name: 'كسكسي بالعصبان الوطني', price: 65.0, category: ItemCategory.meal),
      MenuItem(name: 'رز بالعصبان', price: 65.0, category: ItemCategory.meal),
      MenuItem(name: 'رشته بالعصبان', price: 65.0, category: ItemCategory.meal),
      MenuItem(name: 'رز بالخضره', price: 30.0, category: ItemCategory.meal),
      MenuItem(name: 'كسكسي بالخضرا', price: 30.0, category: ItemCategory.meal),
      MenuItem(name: 'رشته بالخضرا', price: 30.0, category: ItemCategory.meal),
      MenuItem(name: 'مكرونه صالصة بلاجبان', price: 30.0, category: ItemCategory.meal),
    ],
  ),
];
