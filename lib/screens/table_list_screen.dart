import 'package:flutter/material.dart';

import '../models/auth_session.dart';
import '../models/restaurant_models.dart';
import '../services/api_service.dart';
import 'kitchen_orders_screen.dart';
import 'login_screen.dart';
import 'order_screen.dart';

class TableListScreen extends StatefulWidget {
  const TableListScreen({super.key, required this.session});

  final AuthSession session;

  @override
  State<TableListScreen> createState() => _TableListScreenState();
}

class _TableListScreenState extends State<TableListScreen> {
  final _api = ApiService();
  bool _isLoading = true;
  String? _errorMessage;
  List<RestaurantTable> _tables = [];

  @override
  void initState() {
    super.initState();
    _loadTables();
  }

  Future<void> _loadTables() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final tables = await _api.getTables();
      if (mounted) {
        setState(() => _tables = tables);
      }
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Không thể tải danh sách bàn. Kiểm tra backend.';
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _logout() async {
    try {
      await _api.logout();
    } catch (_) {
      // The local session is cleared even if the server is offline.
    }
    if (!mounted) {
      return;
    }
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  Future<void> _openTable(RestaurantTable table) async {
    if (!table.canOrder) {
      _showMessage('Bàn đang thanh toán nên không thể thêm món.');
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => OrderScreen(table: table)),
    );
    _loadTables();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Color _statusColor(int status) {
    switch (status) {
      case 0:
        return Colors.green;
      case 1:
        return Colors.orange;
      case 2:
        return Colors.purple;
      case 3:
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.session.user.isKitchen) {
      return KitchenOrdersScreen(session: widget.session);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Chọn bàn'),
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
            padding: const EdgeInsets.all(16),
            child: Text(
              '${widget.session.user.fullName} (${widget.session.user.roleName})',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (!widget.session.user.canTakeOrders) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('Role này chưa được backend cấp quyền gọi món.'),
        ),
      );
    }

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_errorMessage != null) {
      return Center(
        child: FilledButton.icon(
          onPressed: _loadTables,
          icon: const Icon(Icons.refresh),
          label: Text(_errorMessage!),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadTables,
      child: ListView.separated(
        padding: const EdgeInsets.all(12),
        itemCount: _tables.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final table = _tables[index];
          return Card(
            child: ListTile(
              onTap: () => _openTable(table),
              leading: CircleAvatar(
                backgroundColor: _statusColor(table.status),
                child: const Icon(Icons.table_restaurant, color: Colors.white),
              ),
              title: Text(table.name),
              subtitle: Text('${table.capacity} chỗ · ${table.statusName}'),
              trailing: const Icon(Icons.chevron_right),
            ),
          );
        },
      ),
    );
  }
}
