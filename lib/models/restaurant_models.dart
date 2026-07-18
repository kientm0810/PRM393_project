class RestaurantTable {
  const RestaurantTable({
    required this.id,
    required this.name,
    required this.capacity,
    required this.status,
    this.currentOrderId,
  });

  final String id;
  final String name;
  final int capacity;
  final int status;
  final String? currentOrderId;

  factory RestaurantTable.fromJson(Map<String, dynamic> json) {
    return RestaurantTable(
      id: json['id'] as String,
      name: json['name'] as String,
      capacity: json['capacity'] as int,
      status: json['status'] as int,
      currentOrderId: json['currentOrderId'] as String?,
    );
  }

  String get statusName {
    switch (status) {
      case 0:
        return 'Trống';
      case 1:
        return 'Đang phục vụ';
      case 2:
        return 'Đang thanh toán';
      case 3:
        return 'Đã đặt trước';
      default:
        return 'Không rõ';
    }
  }

  bool get canOrder => status == 0 || status == 1 || status == 3;
}

class MenuItem {
  const MenuItem({
    required this.id,
    required this.name,
    required this.price,
    required this.description,
    required this.isAvailable,
  });

  final String id;
  final String name;
  final double price;
  final String description;
  final bool isAvailable;

  factory MenuItem.fromJson(Map<String, dynamic> json) {
    return MenuItem(
      id: json['id'] as String,
      name: json['name'] as String,
      price: (json['price'] as num).toDouble(),
      description: (json['description'] as String?) ?? '',
      isAvailable: json['isAvailable'] as bool,
    );
  }
}

class OrderItem {
  const OrderItem({
    required this.id,
    required this.menuItemName,
    required this.quantity,
    required this.unitPrice,
    required this.status,
  });

  final String id;
  final String menuItemName;
  final int quantity;
  final double unitPrice;
  final int status;

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      id: json['id'] as String,
      menuItemName: json['menuItemName'] as String,
      quantity: json['quantity'] as int,
      unitPrice: (json['unitPrice'] as num).toDouble(),
      status: json['status'] as int,
    );
  }

  double get total => quantity * unitPrice;

  String get statusName {
    switch (status) {
      case 0:
        return 'Mới';
      case 1:
        return 'Đang làm';
      case 2:
        return 'Đã xong';
      case 3:
        return 'Đã phục vụ';
      case 4:
        return 'Đã hủy';
      default:
        return 'Không rõ';
    }
  }
}

class RestaurantOrder {
  const RestaurantOrder({
    required this.id,
    required this.tableName,
    required this.status,
    required this.totalAmount,
    required this.items,
  });

  final String id;
  final String tableName;
  final int status;
  final double totalAmount;
  final List<OrderItem> items;

  factory RestaurantOrder.fromJson(Map<String, dynamic> json) {
    final items = (json['items'] as List<dynamic>)
        .map((item) => OrderItem.fromJson(item as Map<String, dynamic>))
        .toList();

    return RestaurantOrder(
      id: json['id'] as String,
      tableName: json['tableName'] as String,
      status: json['status'] as int,
      totalAmount: (json['totalAmount'] as num).toDouble(),
      items: items,
    );
  }

  String get statusName {
    const names = ['Mới', 'Đã gửi bếp', 'Đang chuẩn bị', 'Sẵn sàng', 'Đã phục vụ', 'Hoàn tất', 'Đã hủy'];
    return status >= 0 && status < names.length ? names[status] : 'Không rõ';
  }
}

class CartItem {
  CartItem({required this.menuItem, this.quantity = 1});

  final MenuItem menuItem;
  int quantity;

  double get total => menuItem.price * quantity;

  Map<String, dynamic> toOrderJson() => {
        'menuItemId': menuItem.id,
        'quantity': quantity,
      };
}
