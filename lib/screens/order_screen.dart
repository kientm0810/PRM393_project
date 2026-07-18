import 'package:flutter/material.dart';

import '../models/restaurant_models.dart';
import '../services/api_service.dart';

class OrderScreen extends StatefulWidget {
  const OrderScreen({super.key, required this.table});

  final RestaurantTable table;

  @override
  State<OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends State<OrderScreen> {
  final _api = ApiService();
  final Map<String, CartItem> _cart = {};
  List<MenuItem> _menu = [];
  RestaurantOrder? _currentOrder;
  bool _isLoading = true;
  bool _isSending = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final menu = await _api.getMenu();
      RestaurantOrder? order;
      if (widget.table.currentOrderId != null) {
        order = await _api.getOrder(widget.table.currentOrderId!);
      }
      if (mounted) {
        setState(() {
          _menu = menu;
          _currentOrder = order;
        });
      }
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Không thể tải menu hoặc đơn hàng.';
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _addToCart(MenuItem menuItem) {
    setState(() {
      final item = _cart[menuItem.id];
      if (item == null) {
        _cart[menuItem.id] = CartItem(menuItem: menuItem);
      } else {
        item.quantity++;
      }
    });
  }

  void _changeQuantity(CartItem item, int change) {
    setState(() {
      item.quantity += change;
      if (item.quantity == 0) {
        _cart.remove(item.menuItem.id);
      }
    });
  }

  Future<void> _sendOrder() async {
    if (_cart.isEmpty) {
      _showMessage('Hãy chọn ít nhất một món.');
      return;
    }

    setState(() => _isSending = true);
    try {
      await _api.sendOrder(
        tableId: widget.table.id,
        currentOrderId: _currentOrder?.id,
        items: _cart.values.toList(),
      );
      if (!mounted) {
        return;
      }
      setState(() => _cart.clear());
      _showMessage('Đã gửi đơn xuống bếp.');
      await _loadData();
    } on ApiException catch (error) {
      _showMessage(error.message);
    } catch (_) {
      _showMessage('Không thể gửi đơn. Kiểm tra kết nối backend.');
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  double get _cartTotal => _cart.values.fold(0, (sum, item) => sum + item.total);

  String _money(double amount) => '${amount.toStringAsFixed(2)} đ';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Gọi món · ${widget.table.name}')),
      body: _buildBody(),
      bottomNavigationBar: _cart.isEmpty
          ? null
          : SafeArea(
              minimum: const EdgeInsets.all(12),
              child: FilledButton.icon(
                onPressed: _isSending ? null : _sendOrder,
                icon: _isSending
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send),
                label: Text('Gửi ${_cart.length} món · ${_money(_cartTotal)}'),
              ),
            ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_errorMessage != null) {
      return Center(
        child: FilledButton.icon(
          onPressed: _loadData,
          icon: const Icon(Icons.refresh),
          label: Text(_errorMessage!),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          if (_currentOrder != null) _buildCurrentOrder(),
          if (_cart.isNotEmpty) _buildCart(),
          const Padding(
            padding: EdgeInsets.only(top: 12, bottom: 8),
            child: Text('Menu', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          ),
          ..._menu.map(_buildMenuItem),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildCurrentOrder() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Đơn hiện tại · ${_currentOrder!.statusName}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            ..._currentOrder!.items.map(
              (item) => Text(
                '${item.quantity} x ${item.menuItemName} · ${item.statusName}',
              ),
            ),
            const SizedBox(height: 8),
            Text('Tổng đã có: ${_money(_currentOrder!.totalAmount)}'),
          ],
        ),
      ),
    );
  }

  Widget _buildCart() {
    return Card(
      color: Theme.of(context).colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Món mới chọn', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            ..._cart.values.map(
              (item) => Row(
                children: [
                  Expanded(child: Text(item.menuItem.name)),
                  IconButton(
                    onPressed: () => _changeQuantity(item, -1),
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                  Text('${item.quantity}'),
                  IconButton(
                    onPressed: () => _changeQuantity(item, 1),
                    icon: const Icon(Icons.add_circle_outline),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem(MenuItem item) {
    return Card(
      child: ListTile(
        enabled: item.isAvailable,
        title: Text(item.name),
        subtitle: Text(
          item.description.isEmpty
              ? '${_money(item.price)}${item.isAvailable ? '' : ' · Hết món'}'
              : '${item.description}\n${_money(item.price)}${item.isAvailable ? '' : ' · Hết món'}',
        ),
        isThreeLine: item.description.isNotEmpty,
        trailing: IconButton(
          tooltip: 'Thêm món',
          onPressed: item.isAvailable ? () => _addToCart(item) : null,
          icon: const Icon(Icons.add_circle),
        ),
      ),
    );
  }
}
