import 'package:flutter/material.dart';

import '../models/auth_session.dart';
import '../models/restaurant_models.dart';
import '../services/api_service.dart';
import 'login_screen.dart';

class KitchenOrdersScreen extends StatefulWidget {
  const KitchenOrdersScreen({super.key, required this.session});

  final AuthSession session;

  @override
  State<KitchenOrdersScreen> createState() => _KitchenOrdersScreenState();
}

class _KitchenOrdersScreenState extends State<KitchenOrdersScreen> {
  final _api = ApiService();
  List<RestaurantOrder> _orders = [];
  bool _isLoading = true;
  String _station = 'kitchen';
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final orders = await _api.getKitchenOrders(_station);
      if (mounted) {
        setState(() => _orders = orders);
      }
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Không thể tải đơn bếp.';
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _runAction(Future<void> Function() action) async {
    try {
      await action();
      await _loadOrders();
    } on ApiException catch (error) {
      _showMessage(error.message);
    } catch (_) {
      _showMessage('Không thể cập nhật đơn.');
    }
  }

  Future<void> _logout() async {
    try {
      await _api.logout();
    } catch (_) {
      // The local session is cleared even if the server is offline.
    }
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (_) => false,
      );
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Màn hình bếp'),
        actions: [
          IconButton(
            tooltip: 'Đăng xuất',
            icon: const Icon(Icons.logout),
            onPressed: _logout,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: DropdownButtonFormField<String>(
              initialValue: _station,
              decoration: const InputDecoration(border: OutlineInputBorder()),
              items: const [
                DropdownMenuItem(value: 'kitchen', child: Text('Bếp')),
                DropdownMenuItem(value: 'bar', child: Text('Quầy bar')),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => _station = value);
                  _loadOrders();
                }
              },
            ),
          ),
          Expanded(child: _buildBody()),
        ],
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
          onPressed: _loadOrders,
          icon: const Icon(Icons.refresh),
          label: Text(_errorMessage!),
        ),
      );
    }
    if (_orders.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadOrders,
        child: ListView(
          children: const [
            SizedBox(height: 200),
            Center(child: Text('Không có đơn cần xử lý.')),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadOrders,
      child: ListView.separated(
        padding: const EdgeInsets.all(12),
        itemCount: _orders.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) => _buildOrderCard(_orders[index]),
      ),
    );
  }

  Widget _buildOrderCard(RestaurantOrder order) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${order.tableName} · ${order.statusName}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            ...order.items.map(
              (item) => ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('${item.quantity} x ${item.menuItemName}'),
                subtitle: Text(item.statusName),
                trailing: item.status == 0 || item.status == 1
                    ? TextButton(
                        onPressed: () => _runAction(() => _api.markItemReady(item.id)),
                        child: const Text('Xong món'),
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 8),
            if (order.status == 1)
              FilledButton(
                onPressed: () => _runAction(() => _api.markOrderPreparing(order.id)),
                child: const Text('Bắt đầu chuẩn bị'),
              ),
            if (order.status == 2)
              OutlinedButton(
                onPressed: () => _runAction(() => _api.markOrderReady(order.id)),
                child: const Text('Hoàn tất cả đơn'),
              ),
          ],
        ),
      ),
    );
  }
}
