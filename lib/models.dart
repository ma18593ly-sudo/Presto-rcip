class MenuItem {
  final String name;
  final double price;

  MenuItem({required this.name, required this.price});
}

class RestaurantProfile {
  final String receiptTitle;
  final String name;
  final String address;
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

  GeneratedShiftInvoice({
    required this.date,
    required this.orderNumber,
    required this.timeText,
    required this.deliveryFee,
    required this.lines,
  });

  double get subtotal => lines.fold(0, (s, l) => s + l.subtotal);
  double get total => subtotal + deliveryFee;
}

final List<RestaurantProfile> defaultRestaurants = [
  RestaurantProfile(
    receiptTitle: 'إيصال طلب بريستو',
    name: 'سبارو - السراج',
    address: 'السراج - طريق المواشي',
    menu: [
      MenuItem(name: 'برجر عربي + جبنة شيدر', price: 18.0),
      MenuItem(name: 'دبل زنجر', price: 18.0),
      MenuItem(name: 'تويستر ساندوتش - تورتيلا', price: 15.0),
      MenuItem(name: 'كلاسيك برجر', price: 16.0),
      MenuItem(name: 'برجر عربي', price: 17.0),
      MenuItem(name: 'هاليبينو برجر', price: 16.0),
      MenuItem(name: 'فاهيتا دجاج - خبزة', price: 17.0),
      MenuItem(name: 'ساندوتش اكسترا فاير مشوي', price: 19.0),
      MenuItem(name: 'فاهيتا دجاج - تورتيلا', price: 17.0),
      MenuItem(name: 'ساندوتش تويستر هالبينو', price: 17.0),
      MenuItem(name: 'اكسترا فاير تشكن', price: 18.0),
      MenuItem(name: 'ساندوتش اسكالوب - خبزة', price: 18.0),
    ],
  ),
  RestaurantProfile(
    receiptTitle: 'إيصال طلب بريستو',
    name: 'شاورما السلطان - طرابلس',
    address: 'قرقارش - طرابلس',
    menu: [
      MenuItem(name: 'صاروخ شاورما دجاج', price: 16.0),
      MenuItem(name: 'وجبة عربي دجاج', price: 24.0),
      MenuItem(name: 'ساندوتش كرسبي', price: 17.0),
      MenuItem(name: 'بطاطا ثومية كبيرة', price: 10.0),
    ],
  ),
  RestaurantProfile(
    receiptTitle: 'إيصال طلب بريستو',
    name: 'بيتزا وباستا السراج',
    address: 'السراج - شارع الخدمات',
    menu: [
      MenuItem(name: 'بيتزا مارجريتا وسط', price: 22.0),
      MenuItem(name: 'بيتزا دجاج باربكيو', price: 26.0),
      MenuItem(name: 'باستا ألفريدو', price: 21.0),
      MenuItem(name: 'ساندوتش فيلي ستيك', price: 23.0),
    ],
  ),
];
