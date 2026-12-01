// lib/screens/admin/admin_screens.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/models.dart';
import '../../services/firebase_service.dart';
import '../../utils/app_theme.dart';
import '../../widgets/common_widgets.dart';

// ─────────────────────────────────────────────────────────
// ADMIN DASHBOARD
// ─────────────────────────────────────────────────────────
class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _tab == 0 ? const _AdminHomeTab() : const AdminUsersScreen(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard),
              label: 'Dashboard'),
          NavigationDestination(
              icon: Icon(Icons.people_outline),
              selectedIcon: Icon(Icons.people),
              label: 'Users'),
        ],
      ),
    );
  }
}

class _AdminHomeTab extends StatelessWidget {
  const _AdminHomeTab();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Panel'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await FirebaseService.logout();
              if (context.mounted) {
Navigator.of(context).popUntil((r) => r.isFirst);
              }
            },
          ),
        ],
      ),
      body: FutureBuilder<Map<String, int>>(
        future: FirebaseService.getAppStats(),
        builder: (context, snapshot) {
          final stats = snapshot.data ?? {};
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text('App Overview',
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDark)),
              const SizedBox(height: 16),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.4,
                children: [
                  StatCard(
                    title: 'Shop Owners',
                    value: '${stats['owners'] ?? 0}',
                    icon: Icons.store,
                    color: AppTheme.primary,
                  ),
                  StatCard(
                    title: 'Active Accounts',
                    value: '${stats['active'] ?? 0}',
                    icon: Icons.check_circle_outline,
                    color: AppTheme.accent,
                  ),
                  StatCard(
                    title: 'Total Customers',
                    value: '${stats['customers'] ?? 0}',
                    icon: Icons.people,
                    color: AppTheme.warning,
                  ),
                  StatCard(
                    title: 'Transactions',
                    value: '${stats['transactions'] ?? 0}',
                    icon: Icons.swap_horiz,
                    color: AppTheme.danger,
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const Text('Recent Shop Owners',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textDark)),
              const SizedBox(height: 12),
              StreamBuilder<List<UserModel>>(
                stream: FirebaseService.getAllOwners(),
                builder: (context, snap) {
                  final users = (snap.data ?? []).take(5).toList();
                  return Column(
                    children: users
                        .map((u) => _UserCard(
                              user: u,
                              onTap: () => Navigator.pushNamed(
                                context,
                                AppRoutes.adminUserDetail,
                                arguments: u,
                              ),
                            ))
                        .toList(),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
// ADMIN USERS LIST
// ─────────────────────────────────────────────────────────
class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('All Shop Owners')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              onChanged: (v) => setState(() => _search = v.toLowerCase()),
              decoration: const InputDecoration(
                hintText: 'Search by name or email...',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<UserModel>>(
              stream: FirebaseService.getAllOwners(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                      child: CircularProgressIndicator(
                          color: AppTheme.primary));
                }
                final all = snapshot.data ?? [];
                final filtered = _search.isEmpty
                    ? all
                    : all
                        .where((u) =>
                            u.name.toLowerCase().contains(_search) ||
                            u.email.toLowerCase().contains(_search))
                        .toList();

                if (filtered.isEmpty) {
                  return const EmptyState(
                    icon: Icons.people_outline,
                    title: 'No users found',
                    subtitle: 'No shop owners registered yet',
                  );
                }

                return ListView.builder(
                  itemCount: filtered.length,
                  itemBuilder: (_, i) => _UserCard(
                    user: filtered[i],
                    onTap: () => Navigator.pushNamed(
                      context,
                      AppRoutes.adminUserDetail,
                      arguments: filtered[i],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────
// ADMIN USER DETAIL
// ─────────────────────────────────────────────────────────
class AdminUserDetailScreen extends StatefulWidget {
  final UserModel user;
  const AdminUserDetailScreen({super.key, required this.user});

  @override
  State<AdminUserDetailScreen> createState() =>
      _AdminUserDetailScreenState();
}

class _AdminUserDetailScreenState extends State<AdminUserDetailScreen> {
  late UserModel _user;
  bool _loading = false;
  List<TransactionModel> _recentTx = [];

  @override
  void initState() {
    super.initState();
    _user = widget.user;
    _loadTx();
  }

  Future<void> _loadTx() async {
    final txs =
        await FirebaseService.getRecentTransactionsByOwner(_user.id);
    if (mounted) setState(() => _recentTx = txs);
  }

  Future<void> _toggleStatus() async {
    final newStatus = _user.status == 'active' ? 'disabled' : 'active';
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(
            newStatus == 'disabled' ? 'Disable Account' : 'Enable Account'),
        content: Text(newStatus == 'disabled'
            ? 'This will prevent ${_user.name} from logging in.'
            : 'This will restore access for ${_user.name}.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              newStatus == 'disabled' ? 'Disable' : 'Enable',
              style: TextStyle(
                  color: newStatus == 'disabled'
                      ? AppTheme.danger
                      : AppTheme.accent),
            ),
          ),
        ],
      ),
    );
    if (confirm == true) {
      setState(() => _loading = true);
      await FirebaseService.setUserStatus(_user.id, newStatus);
      setState(() {
        _user = UserModel(
          id: _user.id,
          name: _user.name,
          email: _user.email,
          phone: _user.phone,
          shopName: _user.shopName,
          role: _user.role,
          status: newStatus,
          dateJoined: _user.dateJoined,
          lastActive: _user.lastActive,
          customersCount: _user.customersCount,
          transactionsCount: _user.transactionsCount,
          receiptsCount: _user.receiptsCount,
        );
        _loading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(newStatus == 'disabled'
                ? 'Account disabled'
                : 'Account enabled'),
            backgroundColor:
                newStatus == 'disabled' ? AppTheme.danger : AppTheme.accent,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final df = DateFormat('dd MMM yyyy');
    final isActive = _user.status == 'active';

    return Scaffold(
      appBar: AppBar(title: Text(_user.shopName)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Profile Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: AppTheme.primary.withOpacity(0.1),
                        child: Text(
                          _user.name[0].toUpperCase(),
                          style: const TextStyle(
                              fontSize: 24,
                              color: AppTheme.primary,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_user.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18)),
                            Text(_user.email,
                                style: const TextStyle(
                                    color: AppTheme.textGray)),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: (isActive
                                        ? AppTheme.accent
                                        : AppTheme.danger)
                                    .withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                isActive ? 'Active' : 'Disabled',
                                style: TextStyle(
                                    color: isActive
                                        ? AppTheme.accent
                                        : AppTheme.danger,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  _row(Icons.phone_outlined, 'Phone', _user.phone),
                  _row(Icons.store_outlined, 'Shop', _user.shopName),
                  _row(Icons.calendar_today_outlined, 'Joined',
                      df.format(_user.dateJoined)),
                  _row(Icons.access_time, 'Last Active',
                      df.format(_user.lastActive)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Usage Stats
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Usage Stats',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: AppTheme.textDark)),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _statChip('Customers', _user.customersCount,
                          AppTheme.primary),
                      _statChip('Transactions', _user.transactionsCount,
                          AppTheme.warning),
                      _statChip('Receipts', _user.receiptsCount,
                          AppTheme.accent),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Recent Transactions
          if (_recentTx.isNotEmpty) ...[
            const Text('Recent Activity',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDark)),
            const SizedBox(height: 8),
            ..._recentTx.map((tx) => TransactionTile(
                  type: tx.type,
                  amount: tx.amount,
                  notes: tx.notes,
                  date: tx.date,
                )),
            const SizedBox(height: 16),
          ],

          // Toggle Button
          _loading
              ? const Center(
                  child: CircularProgressIndicator(color: AppTheme.primary))
              : ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        isActive ? AppTheme.danger : AppTheme.accent,
                  ),
                  onPressed: _toggleStatus,
                  icon: Icon(isActive ? Icons.block : Icons.check_circle),
                  label: Text(
                      isActive ? 'Disable Account' : 'Enable Account'),
                ),
        ],
      ),
    );
  }

  Widget _row(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppTheme.primary),
          const SizedBox(width: 8),
          Text('$label: ',
              style: const TextStyle(
                  color: AppTheme.textGray, fontSize: 13)),
          Text(value,
              style: const TextStyle(
                  fontWeight: FontWeight.w500, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _statChip(String label, int value, Color color) {
    return Column(
      children: [
        Text('$value',
            style: TextStyle(
                fontSize: 24, fontWeight: FontWeight.bold, color: color)),
        Text(label,
            style: const TextStyle(
                color: AppTheme.textGray, fontSize: 12)),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────
// SHARED: USER CARD WIDGET
// ─────────────────────────────────────────────────────────
class _UserCard extends StatelessWidget {
  final UserModel user;
  final VoidCallback onTap;
  const _UserCard({required this.user, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isActive = user.status == 'active';
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: AppTheme.primary.withOpacity(0.1),
          child: Text(user.name[0].toUpperCase(),
              style: const TextStyle(
                  color: AppTheme.primary, fontWeight: FontWeight.bold)),
        ),
        title: Text(user.shopName,
            style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text('${user.name} • ${user.email}',
            style: const TextStyle(fontSize: 12, color: AppTheme.textGray)),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color:
                    (isActive ? AppTheme.accent : AppTheme.danger).withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                isActive ? 'Active' : 'Disabled',
                style: TextStyle(
                    color: isActive ? AppTheme.accent : AppTheme.danger,
                    fontSize: 11,
                    fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 4),
            Text('${user.customersCount} customers',
                style: const TextStyle(
                    fontSize: 10, color: AppTheme.textGray)),
          ],
        ),
      ),
    );
  }
}
