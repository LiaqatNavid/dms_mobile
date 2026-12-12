import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../widgets/app_theme.dart';
import '../models/user_model.dart';
import 'customers_screen.dart';
import 'products_screen.dart';
import 'sales_screen.dart';
import 'sales_returns_screen.dart';
import 'purchases_screen.dart';
import 'purchase_returns_screen.dart';
import 'transaction_form_screen.dart';
import 'vouchers_screen.dart';
import 'dealer_ledger_screen.dart';
import 'reports_screen.dart';
import 'settings_screen.dart';
import 'login_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _apiService = ApiService();
  bool _isLoading = true;
  String? _error;

  int _customerCount = 0;
  int _todaySalesCount = 0;
  double _todaySalesAmount = 0.0;
  double _todayPurchasesAmount = 0.0;
  double _todayReceiptsAmount = 0.0;
  List<Map<String, dynamic>> _recentSales = [];

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // Check if access was closed from Web Portal
      final check = await _apiService.checkAccess();
      if (check['access_closed'] == true) {
        if (mounted) {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(
              builder: (_) => const LoginScreen(
                initialErrorMessage: "Grant Software Login Access (For Order Views & App Access) was Closed from Web Portal. Session ended.",
              ),
            ),
            (route) => false,
          );
        }
        return;
      }

      final data = await _apiService.fetchDashboard();
      final List rawSales = data['recent_sales'] ?? [];

      setState(() {
        _customerCount = data['customer_count'] ?? 0;
        _todaySalesCount = data['today_sales_count'] ?? 0;
        _todaySalesAmount = double.tryParse(data['today_sales_amount']?.toString() ?? '0') ?? 0.0;
        _todayPurchasesAmount = double.tryParse(data['today_purchases_amount']?.toString() ?? '0') ?? 0.0;
        _todayReceiptsAmount = double.tryParse(data['today_receipts_amount']?.toString() ?? '0') ?? 0.0;
        _recentSales = List<Map<String, dynamic>>.from(rawSales);
        _isLoading = false;
      });
    } catch (e) {
      if (e.toString().contains('401') || e.toString().contains('403')) {
        await _apiService.logout();
        if (mounted) {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(
              builder: (_) => const LoginScreen(
                initialErrorMessage: "Software Login Access has been revoked from the Web Portal.",
              ),
            ),
            (route) => false,
          );
        }
        return;
      }
      setState(() {
        _error = "Could not connect to server. Pull down to retry.";
        _isLoading = false;
      });
    }
  }

  void _handleLogout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Confirm Logout"),
        content: const Text("Are you sure you want to log out from this device?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Log Out"),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _apiService.logout();
      if (mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _apiService.currentUser;
    final company = _apiService.companyInfo;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              company?['name'] ?? "Prime FMCG Distribution",
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              "Welcome, ${user?.fullName ?? 'User'}",
              style: const TextStyle(fontSize: 11, color: Colors.white70),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: "Refresh Dashboard",
            onPressed: _loadDashboardData,
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: "Settings",
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      drawer: _buildDrawer(user, company),
      body: RefreshIndicator(
        onRefresh: _loadDashboardData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // User Role Card
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.borderSubtle),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: AppTheme.primaryPurple.withValues(alpha: 0.12),
                      child: const Icon(Icons.person, color: AppTheme.primaryPurple),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?.fullName ?? "Field Officer",
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.textDark),
                          ),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryPurple.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  user?.roleName ?? "Salesman",
                                  style: const TextStyle(fontSize: 11, color: AppTheme.primaryPurple, fontWeight: FontWeight.bold),
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Icon(Icons.circle, size: 8, color: Colors.green),
                              const SizedBox(width: 4),
                              const Text("Live Online", style: TextStyle(fontSize: 11, color: Colors.green, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // HERO ACTION: NEW SALE INVOICE (Permission Gated)
              if (user?.hasPermission('sales.create') ?? false)
                GestureDetector(
                  onTap: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const TransactionFormScreen(type: TransactionType.sale)),
                    );
                    _loadDashboardData();
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: AppTheme.orangeButtonGradient,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.accentOrange.withValues(alpha: 0.35),
                          blurRadius: 14,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.point_of_sale, color: Colors.white, size: 30),
                        ),
                        const SizedBox(width: 16),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "NEW SALE INVOICE",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.8,
                                ),
                              ),
                              SizedBox(height: 3),
                              Text(
                                "Create Sales Bill & sync to Web Portal",
                                style: TextStyle(color: Colors.white, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 18),
                      ],
                    ),
                  ),
                ),

              const SizedBox(height: 18),

              // Metrics Cards Row 1
              Row(
                children: [
                  if (user?.hasPermission(['sales.view', 'sales.create', 'sales.post']) ?? false)
                    Expanded(
                      child: _buildMetricCard(
                        title: "Today's Sales ($_todaySalesCount)",
                        value: AppTheme.formatCurrencyInt(_todaySalesAmount),
                        subtitle: "Billed today",
                        icon: Icons.point_of_sale,
                        color: AppTheme.primaryPurple,
                      ),
                    ),
                  if ((user?.hasPermission(['sales.view', 'sales.create', 'sales.post']) ?? false) &&
                      (user?.hasPermission(['purchases.view', 'purchases.create', 'purchases.post']) ?? false))
                    const SizedBox(width: 12),
                  if (user?.hasPermission(['purchases.view', 'purchases.create', 'purchases.post']) ?? false)
                    Expanded(
                      child: _buildMetricCard(
                        title: "Today's Purchases",
                        value: AppTheme.formatCurrencyInt(_todayPurchasesAmount),
                        subtitle: "Purchased today",
                        icon: Icons.local_shipping,
                        color: AppTheme.accentOrange,
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 12),

              // Metrics Cards Row 2
              Row(
                children: [
                  if (user?.hasPermission(['vouchers.receipt', 'vouchers.payment']) ?? false)
                    Expanded(
                      child: _buildMetricCard(
                        title: "Today's Recovery",
                        value: AppTheme.formatCurrencyInt(_todayReceiptsAmount),
                        subtitle: "Receipts (RV)",
                        icon: Icons.account_balance_wallet,
                        color: const Color(0xFF059669),
                      ),
                    ),
                  if ((user?.hasPermission(['vouchers.receipt', 'vouchers.payment']) ?? false) &&
                      (user?.hasPermission(['dealers.view', 'dealers.manage']) ?? false))
                    const SizedBox(width: 12),
                  if (user?.hasPermission(['dealers.view', 'dealers.manage']) ?? false)
                    Expanded(
                      child: _buildMetricCard(
                        title: "Customers",
                        value: _customerCount.toString(),
                        subtitle: "Active dealers",
                        icon: Icons.store,
                        color: const Color(0xFF10B981),
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 22),

              // Quick Actions Grid (Synced with Web Portal Permissions)
              const Text(
                "Allowed Modules (Web Portal Sync)",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.textDark),
              ),
              const SizedBox(height: 10),
              _buildAllowedModulesGrid(user),

              const SizedBox(height: 24),

              // Recent Sales Section (Permission Gated)
              if (user?.hasPermission(['sales.view', 'sales.create', 'sales.post']) ?? false) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "Recent Sales Invoices",
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.textDark),
                    ),
                    TextButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const SalesScreen()),
                      ),
                      child: const Text("View All"),
                    ),
                  ],
                ),

                if (_isLoading)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24.0),
                      child: CircularProgressIndicator(),
                    ),
                  )
                else if (_error != null)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(_error!, style: TextStyle(color: Colors.red.shade900)),
                  )
                else if (_recentSales.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.borderSubtle),
                    ),
                    child: const Column(
                      children: [
                        Icon(Icons.inbox, size: 40, color: AppTheme.textMuted),
                        SizedBox(height: 8),
                        Text("No sales invoices yet.", style: TextStyle(color: AppTheme.textMuted)),
                      ],
                    ),
                  )
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _recentSales.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (ctx, idx) => _buildSaleListItem(_recentSales[idx]),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: const TextStyle(fontSize: 12, color: AppTheme.textMuted, fontWeight: FontWeight.bold)),
              Icon(icon, color: color, size: 20),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(subtitle, style: const TextStyle(fontSize: 11, color: AppTheme.textMuted)),
        ],
      ),
    );
  }

  Widget _buildQuickButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.borderSubtle),
        ),
        child: Column(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: color.withValues(alpha: 0.12),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textDark),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSaleListItem(Map<String, dynamic> sale) {
    final code = sale['code']?.toString() ?? '';
    final shop = sale['shop_name'] ?? sale['dealer_name'] ?? 'Customer';
    final status = sale['document_status']?.toString() ?? 'draft';
    final net = double.tryParse(sale['net_receivable']?.toString() ?? '0') ?? 0;

    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const SalesScreen()),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppTheme.primaryPurple.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.receipt_long, color: AppTheme.primaryPurple),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          code,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.textDark),
                        ),
                        AppTheme.statusBadge(status),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      shop.toString(),
                      style: const TextStyle(fontSize: 13, color: AppTheme.textDark),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          AppTheme.formatDateShort(sale['sale_date']?.toString()),
                          style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                        ),
                        Text(
                          AppTheme.formatCurrency(net),
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.accentOrange),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDrawer(UserModel? user, Map<String, dynamic>? company) {
    return Drawer(
      child: Column(
        children: [
          UserAccountsDrawerHeader(
            decoration: const BoxDecoration(gradient: AppTheme.headerGradient),
            currentAccountPicture: CircleAvatar(
              backgroundColor: Colors.white,
              child: Text(
                user?.fullName.isNotEmpty == true ? user!.fullName[0].toUpperCase() : 'U',
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.primaryPurple),
              ),
            ),
            accountName: Text(user?.fullName ?? "Field Officer", style: const TextStyle(fontWeight: FontWeight.bold)),
            accountEmail: Text("${user?.roleName ?? 'Salesman'} | ${company?['name'] ?? 'DMS'}"),
          ),
          ListTile(
            leading: const Icon(Icons.dashboard, color: AppTheme.primaryPurple),
            title: const Text("Dashboard"),
            onTap: () => Navigator.pop(context),
          ),
          if (user?.hasPermission(['sales.view', 'sales.create', 'sales.post']) ?? false)
            ListTile(
              leading: const Icon(Icons.point_of_sale, color: AppTheme.accentOrange),
              title: const Text("Sales Invoices"),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const SalesScreen()));
              },
            ),
          if (user?.hasPermission(['sales_returns.view', 'sales_returns.create']) ?? false)
            ListTile(
              leading: const Icon(Icons.assignment_return, color: AppTheme.textDark),
              title: const Text("Sales Returns"),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const SalesReturnsScreen()));
              },
            ),
          if (user?.hasPermission(['purchases.view', 'purchases.create', 'purchases.post']) ?? false)
            ListTile(
              leading: const Icon(Icons.local_shipping, color: AppTheme.textDark),
              title: const Text("Purchases (GRN)"),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const PurchasesScreen()));
              },
            ),
          if (user?.hasPermission(['purchase_returns.view', 'purchase_returns.create']) ?? false)
            ListTile(
              leading: const Icon(Icons.keyboard_return, color: AppTheme.textDark),
              title: const Text("Purchase Returns"),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const PurchaseReturnsScreen()));
              },
            ),
          if (user?.hasPermission(['vouchers.receipt', 'vouchers.payment', 'vouchers.journal']) ?? false)
            ListTile(
              leading: const Icon(Icons.payments_outlined, color: AppTheme.textDark),
              title: const Text("Vouchers & Recoveries"),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const VouchersScreen()));
              },
            ),
          if (user?.hasPermission(['dealers.view', 'dealers.manage', 'vouchers.receipt']) ?? false)
            ListTile(
              leading: const Icon(Icons.store, color: AppTheme.textDark),
              title: const Text("Customers & Dealers"),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const CustomersScreen()));
              },
            ),
          if (user?.hasPermission(['inventory.view', 'inventory.manage']) ?? false)
            ListTile(
              leading: const Icon(Icons.shopping_bag, color: AppTheme.textDark),
              title: const Text("Products & Stock"),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const ProductsScreen()));
              },
            ),
          if (user?.hasPermission(['ledgers.view', 'reports.dealer_ledger']) ?? false)
            ListTile(
              leading: const Icon(Icons.account_balance_wallet, color: AppTheme.textDark),
              title: const Text("Customer Ledger"),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const DealerLedgerScreen()));
              },
            ),
          if (user?.hasAnyReportPermission ?? false)
            ListTile(
              leading: const Icon(Icons.bar_chart, color: AppTheme.textDark),
              title: const Text("Business Reports"),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const ReportsScreen()));
              },
            ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.settings, color: AppTheme.textDark),
            title: const Text("Server & App Settings"),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()));
            },
          ),
          const Spacer(),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text("Log Out", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
            onTap: _handleLogout,
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _buildAllowedModulesGrid(UserModel? user) {
    final List<Widget> buttons = [];

    if (user?.hasPermission(['sales.view', 'sales.create', 'sales.post']) ?? false) {
      buttons.add(_buildQuickButton(
        label: "Sale",
        icon: Icons.point_of_sale,
        color: const Color(0xFF2563EB),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SalesScreen())),
      ));
    }
    if (user?.hasPermission(['sales_returns.view', 'sales_returns.create']) ?? false) {
      buttons.add(_buildQuickButton(
        label: "Sale Return",
        icon: Icons.assignment_return,
        color: AppTheme.accentOrange,
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SalesReturnsScreen())),
      ));
    }
    if (user?.hasPermission(['purchases.view', 'purchases.create', 'purchases.post']) ?? false) {
      buttons.add(_buildQuickButton(
        label: "Purchase",
        icon: Icons.local_shipping,
        color: AppTheme.primaryPurple,
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PurchasesScreen())),
      ));
    }
    if (user?.hasPermission(['purchase_returns.view', 'purchase_returns.create']) ?? false) {
      buttons.add(_buildQuickButton(
        label: "Purch Return",
        icon: Icons.keyboard_return,
        color: const Color(0xFFB45309),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PurchaseReturnsScreen())),
      ));
    }
    if (user?.hasPermission(['vouchers.receipt', 'vouchers.payment', 'vouchers.journal']) ?? false) {
      buttons.add(_buildQuickButton(
        label: "Recoveries",
        icon: Icons.payments_outlined,
        color: const Color(0xFF059669),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const VouchersScreen())),
      ));
    }
    if (user?.hasPermission(['dealers.view', 'dealers.manage', 'vouchers.receipt']) ?? false) {
      buttons.add(_buildQuickButton(
        label: "Customers",
        icon: Icons.people_alt,
        color: const Color(0xFF0D9488),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CustomersScreen())),
      ));
    }
    if (user?.hasPermission(['inventory.view', 'inventory.manage']) ?? false) {
      buttons.add(_buildQuickButton(
        label: "Catalog",
        icon: Icons.shopping_bag,
        color: const Color(0xFFD97706),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProductsScreen())),
      ));
    }
    if (user?.hasPermission(['ledgers.view', 'reports.dealer_ledger']) ?? false) {
      buttons.add(_buildQuickButton(
        label: "Ledger",
        icon: Icons.account_balance_wallet,
        color: const Color(0xFF7C3AED),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DealerLedgerScreen())),
      ));
    }
    if (user?.hasAnyReportPermission ?? false) {
      buttons.add(_buildQuickButton(
        label: "Reports",
        icon: Icons.bar_chart,
        color: const Color(0xFFE11D48),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ReportsScreen())),
      ));
    }

    if (buttons.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.amber.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.amber.shade200),
        ),
        child: const Text(
          "No module permissions are currently enabled for your role in the Web Portal. Ask your administrator to grant access, then pull down to refresh.",
          style: TextStyle(fontSize: 13, color: AppTheme.textDark),
        ),
      );
    }

    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      childAspectRatio: 1.05,
      children: buttons,
    );
  }
}
