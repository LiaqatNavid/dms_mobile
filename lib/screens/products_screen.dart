import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../widgets/app_theme.dart';
import '../models/product_model.dart';
import 'new_order_screen.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final _apiService = ApiService();
  final _searchController = TextEditingController();

  List<ProductModel> _allProducts = [];
  List<ProductModel> _filteredProducts = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchProducts();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchProducts() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final list = await _apiService.fetchProducts();
      setState(() {
        _allProducts = list;
        _filteredProducts = list;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = "Failed to load products: $e";
        _isLoading = false;
      });
    }
  }

  void _onSearch(String query) {
    final q = query.trim().toLowerCase();
    setState(() {
      _filteredProducts = _allProducts.where((p) {
        return p.name.toLowerCase().contains(q) ||
            p.code.toLowerCase().contains(q) ||
            (p.company ?? '').toLowerCase().contains(q) ||
            (p.manufacturerName ?? '').toLowerCase().contains(q) ||
            (p.categoryName ?? '').toLowerCase().contains(q);
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Products & Price List", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.accentOrange,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_shopping_cart),
        label: const Text("Book Order", style: TextStyle(fontWeight: FontWeight.bold)),
        onPressed: () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const NewOrderScreen()));
        },
      ),
      body: Column(
        children: [
          // Search Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: Colors.white,
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: "Search product name, code or manufacturer...",
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          _onSearch('');
                        },
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
              onChanged: _onSearch,
            ),
          ),

          // Products List
          Expanded(
            child: RefreshIndicator(
              onRefresh: _fetchProducts,
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(_error!, style: const TextStyle(color: Colors.red)),
                              const SizedBox(height: 12),
                              ElevatedButton(onPressed: _fetchProducts, child: const Text("Retry")),
                            ],
                          ),
                        )
                      : _filteredProducts.isEmpty
                          ? const Center(child: Text("No products found.", style: TextStyle(color: AppTheme.textMuted)))
                          : ListView.separated(
                              padding: const EdgeInsets.all(16),
                              itemCount: _filteredProducts.length,
                              separatorBuilder: (_, _) => const SizedBox(height: 10),
                              itemBuilder: (ctx, idx) {
                                final p = _filteredProducts[idx];
                                return Card(
                                  margin: EdgeInsets.zero,
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 46,
                                          height: 46,
                                          decoration: BoxDecoration(
                                            color: AppTheme.accentOrange.withValues(alpha: 0.1),
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          child: const Icon(Icons.shopping_bag_outlined, color: AppTheme.accentOrange),
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                p.name,
                                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.textDark),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                "Code: ${p.code} | Pack: ${p.packSize ?? 'Standard'} | Unit: ${p.unitSymbol}",
                                                style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                                              ),
                                              if (p.manufacturerName != null && p.manufacturerName!.isNotEmpty)
                                                Text(
                                                  "Principal: ${p.manufacturerName}",
                                                  style: const TextStyle(fontSize: 11, color: AppTheme.primaryPurple, fontWeight: FontWeight.w600),
                                                ),
                                            ],
                                          ),
                                        ),
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.end,
                                          children: [
                                            Text(
                                              AppTheme.formatCurrency(p.saleRate),
                                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.accentOrange),
                                            ),
                                            const Text(
                                              "Sale Price",
                                              style: TextStyle(fontSize: 10, color: AppTheme.textMuted),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
            ),
          ),
        ],
      ),
    );
  }
}
