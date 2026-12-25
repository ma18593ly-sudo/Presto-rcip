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
    name: 'العاصمة - السراج',
    address: 'السراج - طرابلس',
    menu: [
      MenuItem(name: 'ساندوتش اسكالوب مقلي - فطيرة', price: 20.0, category: ItemCategory.sandwich),
      MenuItem(name: 'اسكالوب مقلي بالجبنة - فطيرة', price: 21.0, category: ItemCategory.sandwich),
      MenuItem(name: 'اسكالوب جامبو - فطيرة', price: 25.0, category: ItemCategory.sandwich),
      MenuItem(name: 'تشكن بانيه - دبل', price: 20.0, category: ItemCategory.sandwich),
      MenuItem(name: 'ساندوتش تويستر', price: 22.0, category: ItemCategory.sandwich),
      MenuItem(name: 'ساندوتش مايتي زنجر', price: 24.0, category: ItemCategory.sandwich),
      MenuItem(name: 'ساندوتش لافينو', price: 23.0, category: ItemCategory.sandwich),
      MenuItem(name: 'ساندوتش تويستر - بوكس', price: 25.0, category: ItemCategory.sandwich),
      MenuItem(name: 'ساندوتش فاهيتا دجاج وطني', price: 18.0, category: ItemCategory.sandwich),
      MenuItem(name: 'بيتزا دجاج', price: 27.0, category: ItemCategory.meal),
      MenuItem(name: 'بيتزا تن', price: 22.0, category: ItemCategory.meal),
      MenuItem(name: 'بيتزا فقاع و تن', price: 23.0, category: ItemCategory.meal),
      MenuItem(name: 'بيتزا خضروات', price: 22.0, category: ItemCategory.meal),
      MenuItem(name: 'برجر فرن لحم - دبل', price: 31.0, category: ItemCategory.burger),
      MenuItem(name: 'برجر فرن دجاج - دبل', price: 26.0, category: ItemCategory.burger),
      MenuItem(name: 'ليباني اسكالوب', price: 29.0, category: ItemCategory.meal),
      MenuItem(name: 'ليباني دجاج', price: 29.0, category: ItemCategory.meal),
      MenuItem(name: 'كالزوني دجاج', price: 27.0, category: ItemCategory.meal),
      MenuItem(name: 'باقيت كبدة', price: 32.0, category: ItemCategory.sandwich),
      MenuItem(name: 'مقلوبة كبدة', price: 29.0, category: ItemCategory.meal),
    ],
  ),
  RestaurantProfile(
    receiptTitle: 'إيصال طلب بريستو',
    name: 'لوس اندلس - السراج',
    address: 'السراج - طرابلس',
    menu: [
      MenuItem(name: 'كاليفورنيا برجر', price: 20.0, category: ItemCategory.burger),
      MenuItem(name: 'برجر سلوبي جو مفروم لحم بالجبنة', price: 19.0, category: ItemCategory.burger),
      MenuItem(name: 'برجر تشكن اريبيا', price: 15.0, category: ItemCategory.burger),
      MenuItem(name: 'برجر تشكن اريبيا بالجبنة', price: 16.0, category: ItemCategory.burger),
      MenuItem(name: 'برجر تشيزي نقي', price: 20.0, category: ItemCategory.burger),
      MenuItem(name: 'تريبوليتانيا برجر - دبل', price: 32.0, category: ItemCategory.burger),
      MenuItem(name: 'برجر سلوبي جو مفروم لحم بالبيض والجبنة', price: 20.0, category: ItemCategory.burger),
      MenuItem(name: 'برجر اورجينال تشيز', price: 20.0, category: ItemCategory.burger),
      MenuItem(name: 'برجر اورجينال تشيز - دبل', price: 30.0, category: ItemCategory.burger),
    ],
  ),
  RestaurantProfile(
    receiptTitle: 'إيصال طلب بريستو',
    name: 'مطبخ بريمو - السراج',
    address: 'السراج - طرابلس',
    menu: [
      MenuItem(name: 'وجبة كسكسي مسقي لحم قعود', price: 40.0, category: ItemCategory.meal),
      MenuItem(name: 'وجبة رشدة مسقية دجاج', price: 30.0, category: ItemCategory.meal),
      MenuItem(name: 'وجبة ارز بالخلطه دجاج', price: 35.0, category: ItemCategory.meal),
      MenuItem(name: 'وجبة فتات دجاج', price: 30.0, category: ItemCategory.meal),
      MenuItem(name: 'وجبة فتات لحم قعود', price: 40.0, category: ItemCategory.meal),
      MenuItem(name: 'وجبة رشدة مسقية لحم قعود', price: 40.0, category: ItemCategory.meal),
      MenuItem(name: 'وجبة ارز مسقي لحم قعود', price: 40.0, category: ItemCategory.meal),
      MenuItem(name: 'وجبة ارز مسقي دجاج', price: 30.0, category: ItemCategory.meal),
      MenuItem(name: 'وجبة كسكسي مسقي دجاج', price: 30.0, category: ItemCategory.meal),
      MenuItem(name: 'قعد كسكسي مسقي', price: 60.0, category: ItemCategory.meal),
      MenuItem(name: 'قعد فتات', price: 60.0, category: ItemCategory.meal),
      MenuItem(name: 'قعد ارز مسقي', price: 60.0, category: ItemCategory.meal),
      MenuItem(name: 'وجبة ارز بالخلطة', price: 21.0, category: ItemCategory.meal),
      MenuItem(name: 'وجبة رشدة مسقية لحم خروف', price: 50.0, category: ItemCategory.meal),
    ],
  ),



