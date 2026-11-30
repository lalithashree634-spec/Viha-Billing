import 'dart:math';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/product.dart';
import '../../services/inventory_repository.dart';
import '../../theme/app_colors.dart';
import '../../widgets/form_helpers.dart';
import '../../widgets/antd_message.dart';
import '../../widgets/antd_modal.dart';

class ProductMasterScreen extends StatefulWidget {
  const ProductMasterScreen({super.key});

  @override
  State<ProductMasterScreen> createState() => _ProductMasterScreenState();
}

class _ProductMasterScreenState extends State<ProductMasterScreen> {
  final InventoryRepository _repo = InventoryRepository();
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _tableHorizontalScroll = ScrollController();
  final NumberFormat _currencyFormatter = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 2);

  String _searchQuery = '';
  String _categoryFilter = 'All';
  String _stockFilter = 'All';
  String _statusFilter = 'All';

  // Strict Column Dimension Constants (Prevents any layout overflow)
  static const double colImage = 44.0;
  static const double colBarcode = 110.0;
  static const double colCategory = 115.0;
  static const double colSubcat = 120.0;
  static const double colUom = 55.0;
  static const double colCost = 85.0;
  static const double colSelling = 95.0;
  static const double colGst = 60.0;
  static const double colStock = 85.0;
  static const double colStatus = 95.0;
  static const double colActions = 80.0;
  static const double colSpacing = 8.0;
  static const double minTableWidth = 1220.0;

  @override
  void initState() {
    super.initState();
    _repo.addListener(_onRepoChanged);
  }

  @override
  void dispose() {
    _repo.removeListener(_onRepoChanged);
    _searchController.dispose();
    _tableHorizontalScroll.dispose();
    super.dispose();
  }

  void _onRepoChanged() {
    if (mounted) setState(() {});
  }

  List<Product> get _filteredProducts {
    return _repo.products.where((p) {
      final query = _searchQuery.trim().toLowerCase();
      final matchesSearch = query.isEmpty ||
          p.name.toLowerCase().contains(query) ||
          p.barcode.toLowerCase().contains(query) ||
          p.category.toLowerCase().contains(query) ||
          p.subcategory.toLowerCase().contains(query) ||
          p.hsnCode.toLowerCase().contains(query);

      final matchesCategory = _categoryFilter == 'All' || p.category.toLowerCase() == _categoryFilter.toLowerCase();

      final matchesStock = _stockFilter == 'All' ||
          (_stockFilter == 'In Stock' && p.stock > p.reorderLevel) ||
          (_stockFilter == 'Low Stock' && p.stock <= p.reorderLevel && p.stock > 0) ||
          (_stockFilter == 'Out of Stock' && p.stock <= 0);

      final matchesStatus = _statusFilter == 'All' ||
          (_statusFilter == 'Active' && p.isActive) ||
          (_statusFilter == 'Inactive' && !p.isActive);

      return matchesSearch && matchesCategory && matchesStock && matchesStatus;
    }).toList();
  }

  void _openProductForm([Product? productToEdit]) {
    if (_repo.categories.isEmpty) {
      AntdMessage.warning(context, 'Please create at least one Category in Category Master first');
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _ProductFormDialog(
        product: productToEdit,
        repo: _repo,
      ),
    );
  }

  void _confirmDelete(Product product) {
    AntdModal.confirm(
      context: context,
      title: 'Delete Product',
      content: 'Are you sure you want to delete "${product.name}" (SKU: ${product.barcode})? This action cannot be undone.',
      confirmText: 'Delete',
      isDanger: true,
      onConfirm: () {
        _repo.deleteProduct(product.id);
        AntdMessage.success(context, 'Product "${product.name}" deleted successfully');
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final products = _filteredProducts;
    final totalSkus = _repo.products.length;
    final activeCount = _repo.products.where((p) => p.isActive).length;
    final inStockCount = _repo.products.where((p) => p.stock > p.reorderLevel).length;
    final lowStockCount = _repo.products.where((p) => p.stock <= p.reorderLevel && p.stock > 0).length;
    final outOfStockCount = _repo.products.where((p) => p.stock <= 0).length;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // TOP BAR: Responsive Title & Live Statistics
            LayoutBuilder(
              builder: (context, constraints) {
                final isCompact = constraints.maxWidth < 1180;
                final statPills = [
                  _buildStatPill('Total SKUs', '$totalSkus', Icons.inventory_2_outlined),
                  _buildStatPill('Active', '$activeCount', Icons.check_circle_outline),
                  _buildStatPill('In Stock', '$inStockCount', Icons.inventory_outlined),
                  if (lowStockCount > 0)
                    _buildStatPill('Low Stock', '$lowStockCount', Icons.warning_amber_outlined, isAlert: true),
                  if (outOfStockCount > 0)
                    _buildStatPill('Out of Stock', '$outOfStockCount', Icons.error_outline, isDanger: true),
                  ErpFormWidgets.primaryButton(
                    onPressed: () => _openProductForm(),
                    text: 'Add Product',
                    icon: Icons.add,
                  ),
                ];

                if (isCompact) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Product Master',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: AppColors.pitchBlack,
                        ),
                      ),
                      const Text(
                        'Inventory items, barcode indexing, pricing, and GST configurations',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 11,
                          color: AppColors.zinc500,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: statPills,
                      ),
                    ],
                  );
                }
                return Row(
                  children: [
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Product Master',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: AppColors.pitchBlack,
                          ),
                        ),
                        Text(
                          'Inventory items, barcode indexing, pricing, and GST configurations',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 11,
                            color: AppColors.zinc500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.end,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: statPills,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 14),

            // FILTER BAR (Responsive, strict 40px height controls)
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.lightGray,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: AppColors.border),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isNarrow = constraints.maxWidth < 980;
                  final filterWidgets = [
                    SizedBox(
                      width: isNarrow ? 150 : 160,
                      child: ErpFormWidgets.dropdownField<String>(
                        value: _categoryFilter,
                        items: [
                          const DropdownMenuItem(value: 'All', child: Text('Category: All')),
                          ..._repo.categories.map(
                            (c) => DropdownMenuItem(value: c.name, child: Text(c.name)),
                          ),
                        ],
                        onChanged: (val) => setState(() => _categoryFilter = val ?? 'All'),
                      ),
                    ),
                    SizedBox(
                      width: isNarrow ? 140 : 150,
                      child: ErpFormWidgets.dropdownField<String>(
                        value: _stockFilter,
                        items: const [
                          DropdownMenuItem(value: 'All', child: Text('Stock: All')),
                          DropdownMenuItem(value: 'In Stock', child: Text('In Stock')),
                          DropdownMenuItem(value: 'Low Stock', child: Text('Low Stock Alert')),
                          DropdownMenuItem(value: 'Out of Stock', child: Text('Out of Stock')),
                        ],
                        onChanged: (val) => setState(() => _stockFilter = val ?? 'All'),
                      ),
                    ),
                    SizedBox(
                      width: isNarrow ? 130 : 140,
                      child: ErpFormWidgets.dropdownField<String>(
                        value: _statusFilter,
                        items: const [
                          DropdownMenuItem(value: 'All', child: Text('Status: All')),
                          DropdownMenuItem(value: 'Active', child: Text('Status: Active')),
                          DropdownMenuItem(value: 'Inactive', child: Text('Status: Inactive')),
                        ],
                        onChanged: (val) => setState(() => _statusFilter = val ?? 'All'),
                      ),
                    ),
                    ErpFormWidgets.secondaryButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() {
                          _searchQuery = '';
                          _categoryFilter = 'All';
                          _stockFilter = 'All';
                          _statusFilter = 'All';
                        });
                      },
                      text: 'Reset',
                      icon: Icons.refresh,
                    ),
                  ];

                  if (isNarrow) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ErpFormWidgets.textField(
                          controller: _searchController,
                          hintText: 'Search by SKU, barcode, product name or sub-category...',
                          prefixIcon: Icons.search,
                          onChanged: (val) => setState(() => _searchQuery = val),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: filterWidgets,
                        ),
                      ],
                    );
                  }

                  return Row(
                    children: [
                      // Search Input (Expanded)
                      Expanded(
                        child: ErpFormWidgets.textField(
                          controller: _searchController,
                          hintText: 'Search by SKU, barcode, product name or sub-category...',
                          prefixIcon: Icons.search,
                          onChanged: (val) => setState(() => _searchQuery = val),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ...filterWidgets.expand((w) => [w, const SizedBox(width: 8)]).take(filterWidgets.length * 2 - 1),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 12),

            // ENTERPRISE DATA TABLE (Zero Layout Overflow, Visible Horizontal Scrollbar)
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.lightGray,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: AppColors.border),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final double tableWidth = max(constraints.maxWidth, minTableWidth);

                    return Scrollbar(
                      controller: _tableHorizontalScroll,
                      thumbVisibility: true,
                      trackVisibility: true,
                      child: SingleChildScrollView(
                        controller: _tableHorizontalScroll,
                        scrollDirection: Axis.horizontal,
                        child: SizedBox(
                          width: tableWidth,
                          child: Column(
                            children: [
                              // Table Header
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                decoration: const BoxDecoration(
                                  color: AppColors.canvas,
                                  borderRadius: BorderRadius.vertical(top: Radius.circular(4)),
                                  border: Border(bottom: BorderSide(color: AppColors.border)),
                                ),
                                child: const Row(
                                  children: [
                                    SizedBox(width: colImage, child: Center(child: Text('IMAGE', style: TextStyle(fontFamily: 'Poppins', fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.zinc700)))),
                                    SizedBox(width: colSpacing),
                                    SizedBox(width: colBarcode, child: Text('BARCODE / SKU', style: TextStyle(fontFamily: 'Poppins', fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.zinc700))),
                                    SizedBox(width: colSpacing),
                                    Expanded(flex: 3, child: Text('PRODUCT NAME', style: TextStyle(fontFamily: 'Poppins', fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.zinc700))),
                                    SizedBox(width: colSpacing),
                                    SizedBox(width: colCategory, child: Text('CATEGORY', style: TextStyle(fontFamily: 'Poppins', fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.zinc700))),
                                    SizedBox(width: colSpacing),
                                    SizedBox(width: colSubcat, child: Text('SUB-CATEGORY', style: TextStyle(fontFamily: 'Poppins', fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.zinc700))),
                                    SizedBox(width: colSpacing),
                                    SizedBox(width: colUom, child: Text('UOM', style: TextStyle(fontFamily: 'Poppins', fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.zinc700))),
                                    SizedBox(width: colSpacing),
                                    SizedBox(width: colCost, child: Align(alignment: Alignment.centerRight, child: Text('COST', style: TextStyle(fontFamily: 'Poppins', fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.zinc700)))),
                                    SizedBox(width: colSpacing),
                                    SizedBox(width: colSelling, child: Align(alignment: Alignment.centerRight, child: Text('SELLING', style: TextStyle(fontFamily: 'Poppins', fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.zinc700)))),
                                    SizedBox(width: colSpacing),
                                    SizedBox(width: colGst, child: Center(child: Text('GST', style: TextStyle(fontFamily: 'Poppins', fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.zinc700)))),
                                    SizedBox(width: colSpacing),
                                    SizedBox(width: colStock, child: Center(child: Text('STOCK', style: TextStyle(fontFamily: 'Poppins', fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.zinc700)))),
                                    SizedBox(width: colSpacing),
                                    SizedBox(width: colStatus, child: Center(child: Text('STATUS', style: TextStyle(fontFamily: 'Poppins', fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.zinc700)))),
                                    SizedBox(width: colSpacing),
                                    SizedBox(width: colActions, child: Align(alignment: Alignment.centerRight, child: Text('ACTIONS', style: TextStyle(fontFamily: 'Poppins', fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.zinc700)))),
                                  ],
                                ),
                              ),

                              // Table Rows
                              Expanded(
                                child: products.isEmpty
                                    ? Center(
                                        child: Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            const Icon(Icons.inventory_2_outlined, size: 36, color: AppColors.zinc400),
                                            const SizedBox(height: 8),
                                            const Text(
                                              'No products found',
                                              style: TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.pitchBlack),
                                            ),
                                            const SizedBox(height: 4),
                                            const Text(
                                              'Try adjusting search or add a new product above',
                                              style: TextStyle(fontFamily: 'Poppins', fontSize: 11, color: AppColors.zinc500),
                                            ),
                                          ],
                                        ),
                                      )
                                    : ListView.separated(
                                        itemCount: products.length,
                                        separatorBuilder: (_, index) => const Divider(color: AppColors.border, height: 1),
                                        itemBuilder: (context, index) {
                                          final p = products[index];
                                          final isLowStock = p.stock <= p.reorderLevel && p.stock > 0;
                                          final isOutOfStock = p.stock <= 0;

                                          return Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                            color: index.isEven ? AppColors.lightGray : AppColors.canvas.withValues(alpha: 0.5),
                                            child: Row(
                                              children: [
                                                // Thumbnail Image (36x36)
                                                SizedBox(
                                                  width: colImage,
                                                  child: Center(
                                                    child: Container(
                                                      width: 36,
                                                      height: 36,
                                                      decoration: BoxDecoration(
                                                        color: AppColors.canvas,
                                                        borderRadius: BorderRadius.circular(4),
                                                        border: Border.all(color: AppColors.border),
                                                      ),
                                                      clipBehavior: Clip.antiAlias,
                                                      child: p.imageUrl.isNotEmpty
                                                          ? Image.network(
                                                              p.imageUrl,
                                                              fit: BoxFit.cover,
                                                              errorBuilder: (context, error, stackTrace) => const Icon(
                                                                Icons.inventory_2_outlined,
                                                                size: 16,
                                                                color: AppColors.zinc400,
                                                              ),
                                                            )
                                                          : const Icon(
                                                              Icons.inventory_2_outlined,
                                                              size: 16,
                                                              color: AppColors.zinc400,
                                                            ),
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: colSpacing),

                                                // SKU / Barcode
                                                SizedBox(
                                                  width: colBarcode,
                                                  child: Text(
                                                    p.barcode,
                                                    style: const TextStyle(
                                                      fontFamily: 'Poppins',
                                                      fontWeight: FontWeight.w600,
                                                      fontSize: 11,
                                                      color: AppColors.pitchBlack,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: colSpacing),

                                                // Product Name (Expanded flex)
                                                Expanded(
                                                  flex: 3,
                                                  child: Text(
                                                    p.name,
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontFamily: 'Poppins',
                                                      fontWeight: FontWeight.w600,
                                                      fontSize: 12,
                                                      color: AppColors.pitchBlack,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: colSpacing),

                                                // Category
                                                SizedBox(
                                                  width: colCategory,
                                                  child: Text(
                                                    p.category,
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: const TextStyle(fontFamily: 'Poppins', fontSize: 11, color: AppColors.zinc700),
                                                  ),
                                                ),
                                                const SizedBox(width: colSpacing),

                                                // Subcategory
                                                SizedBox(
                                                  width: colSubcat,
                                                  child: Text(
                                                    p.subcategory.isEmpty ? '—' : p.subcategory,
                                                    maxLines: 1,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: const TextStyle(fontFamily: 'Poppins', fontSize: 11, color: AppColors.zinc600),
                                                  ),
                                                ),
                                                const SizedBox(width: colSpacing),

                                                // UOM
                                                SizedBox(
                                                  width: colUom,
                                                  child: Text(
                                                    p.uom,
                                                    style: const TextStyle(fontFamily: 'Poppins', fontSize: 11, color: AppColors.zinc700),
                                                  ),
                                                ),
                                                const SizedBox(width: colSpacing),

                                                // Cost Price
                                                SizedBox(
                                                  width: colCost,
                                                  child: Align(
                                                    alignment: Alignment.centerRight,
                                                    child: Text(
                                                      _currencyFormatter.format(p.costPrice),
                                                      style: const TextStyle(fontFamily: 'Poppins', fontSize: 11, color: AppColors.zinc600),
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: colSpacing),

                                                // Selling Price (MRP)
                                                SizedBox(
                                                  width: colSelling,
                                                  child: Align(
                                                    alignment: Alignment.centerRight,
                                                    child: Text(
                                                      _currencyFormatter.format(p.price),
                                                      style: const TextStyle(
                                                        fontFamily: 'Poppins',
                                                        fontWeight: FontWeight.w600,
                                                        fontSize: 12,
                                                        color: AppColors.pitchBlack,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: colSpacing),

                                                // GST
                                                SizedBox(
                                                  width: colGst,
                                                  child: Center(
                                                    child: Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                      decoration: BoxDecoration(
                                                        color: AppColors.canvas,
                                                        borderRadius: BorderRadius.circular(3),
                                                        border: Border.all(color: AppColors.border),
                                                      ),
                                                      child: Text(
                                                        '${p.gstPercent.toStringAsFixed(0)}%',
                                                        style: const TextStyle(fontFamily: 'Poppins', fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.pitchBlack),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: colSpacing),

                                                // Stock
                                                SizedBox(
                                                  width: colStock,
                                                  child: Center(
                                                    child: Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                      decoration: BoxDecoration(
                                                        color: isOutOfStock
                                                            ? const Color(0xFFFFF1F0)
                                                            : (isLowStock ? const Color(0xFFFFFBE6) : const Color(0xFFF6FFED)),
                                                        borderRadius: BorderRadius.circular(3),
                                                        border: Border.all(
                                                          color: isOutOfStock
                                                              ? const Color(0xFFFFA39E)
                                                              : (isLowStock ? const Color(0xFFFFE58F) : const Color(0xFFB7EB8F)),
                                                        ),
                                                      ),
                                                      child: Text(
                                                        isOutOfStock ? '0 (Out)' : (isLowStock ? '${p.stock} (Low)' : '${p.stock}'),
                                                        style: TextStyle(
                                                          fontFamily: 'Poppins',
                                                          fontSize: 11,
                                                          fontWeight: FontWeight.w600,
                                                          color: isOutOfStock
                                                              ? const Color(0xFFCF1322)
                                                              : (isLowStock ? const Color(0xFFD46B08) : const Color(0xFF389E0D)),
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: colSpacing),

                                                // Status Badge
                                                SizedBox(
                                                  width: colStatus,
                                                  child: Center(
                                                    child: ErpFormWidgets.statusBadge(p.isActive),
                                                  ),
                                                ),
                                                const SizedBox(width: colSpacing),

                                                // Actions
                                                SizedBox(
                                                  width: colActions,
                                                  child: Row(
                                                    mainAxisAlignment: MainAxisAlignment.end,
                                                    children: [
                                                      SizedBox(
                                                        width: 32,
                                                        height: 32,
                                                        child: IconButton(
                                                          icon: const Icon(Icons.edit_outlined, size: 16, color: AppColors.zinc700),
                                                          tooltip: 'Edit Product',
                                                          onPressed: () => _openProductForm(p),
                                                          padding: EdgeInsets.zero,
                                                          visualDensity: VisualDensity.compact,
                                                        ),
                                                      ),
                                                      const SizedBox(width: 4),
                                                      SizedBox(
                                                        width: 32,
                                                        height: 32,
                                                        child: IconButton(
                                                          icon: const Icon(Icons.delete_outline, size: 16, color: Colors.redAccent),
                                                          tooltip: 'Delete Product',
                                                          onPressed: () => _confirmDelete(p),
                                                          padding: EdgeInsets.zero,
                                                          visualDensity: VisualDensity.compact,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          );
                                        },
                                      ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatPill(String title, String count, IconData icon, {bool isAlert = false, bool isDanger = false}) {
    Color bg = AppColors.lightGray;
    Color border = AppColors.border;
    Color iconColor = AppColors.zinc600;
    Color titleColor = AppColors.zinc600;
    Color countColor = AppColors.pitchBlack;

    if (isDanger) {
      bg = Colors.red.withValues(alpha: 0.10);
      border = Colors.red.shade300;
      iconColor = Colors.red.shade700;
      titleColor = Colors.red.shade800;
      countColor = Colors.red.shade900;
    } else if (isAlert) {
      bg = Colors.orange.withValues(alpha: 0.10);
      border = Colors.orange.shade300;
      iconColor = Colors.orange.shade700;
      titleColor = Colors.orange.shade800;
      countColor = Colors.orange.shade900;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: iconColor),
          const SizedBox(width: 6),
          Text(
            '$title: ',
            style: TextStyle(fontFamily: 'Poppins', fontSize: 11, color: titleColor),
          ),
          Text(
            count,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: countColor,
            ),
          ),
        ],
      ),
    );
  }
}

/// Comprehensive Product Form Dialog (Width 680px)
/// Strict 40px height for all inputs, dropdowns, and buttons with AntD v5 architecture
class _ProductFormDialog extends StatefulWidget {
  final Product? product;
  final InventoryRepository repo;

  const _ProductFormDialog({this.product, required this.repo});

  @override
  State<_ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends State<_ProductFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _barcodeController;
  late TextEditingController _costPriceController;
  late TextEditingController _sellingPriceController;
  late TextEditingController _stockController;
  late TextEditingController _reorderController;
  late TextEditingController _hsnController;
  late TextEditingController _imageUrlController;

  late String _selectedCategory;
  String? _selectedSubcategory;
  late String _selectedUom;
  late double _selectedGst;
  late bool _isActive;
  bool _isSaving = false;

  final List<String> _uomOptions = ['Pcs', 'Kg', 'Litre', 'Pack', 'Jar', 'Loaf', 'Bottle', 'Box', 'Grams', 'Pouch'];

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    final isEdit = p != null;

    _nameController = TextEditingController(text: isEdit ? p.name : '');
    _barcodeController = TextEditingController(
      text: isEdit ? p.barcode : '890${(1000000 + Random().nextInt(8999999))}',
    );
    _costPriceController = TextEditingController(text: isEdit ? p.costPrice.toStringAsFixed(2) : '100.00');
    _sellingPriceController = TextEditingController(text: isEdit ? p.price.toStringAsFixed(2) : '150.00');
    _stockController = TextEditingController(text: isEdit ? p.stock.toString() : '50');
    _reorderController = TextEditingController(text: isEdit ? p.reorderLevel.toString() : '10');
    _hsnController = TextEditingController(text: isEdit ? p.hsnCode : '');
    _imageUrlController = TextEditingController(text: isEdit ? p.imageUrl : '');

    _selectedCategory = isEdit ? p.category : widget.repo.categories.first.name;

    final subcats = widget.repo.getSubcategoriesForCategory(_selectedCategory);
    if (isEdit && p.subcategory.isNotEmpty && subcats.any((s) => s.name == p.subcategory)) {
      _selectedSubcategory = p.subcategory;
    } else {
      _selectedSubcategory = subcats.isNotEmpty ? subcats.first.name : '';
    }

    _selectedUom = isEdit ? p.uom : 'Pcs';
    _selectedGst = isEdit ? p.gstPercent : 5.0;
    _isActive = isEdit ? p.isActive : true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _barcodeController.dispose();
    _costPriceController.dispose();
    _sellingPriceController.dispose();
    _stockController.dispose();
    _reorderController.dispose();
    _hsnController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  void _onCategoryChanged(String? newCategory) {
    if (newCategory == null) return;
    setState(() {
      _selectedCategory = newCategory;
      final subcats = widget.repo.getSubcategoriesForCategory(newCategory);
      _selectedSubcategory = subcats.isNotEmpty ? subcats.first.name : '';

      final cat = widget.repo.categories.firstWhere(
        (c) => c.name == newCategory,
        orElse: () => widget.repo.categories.first,
      );
      _selectedGst = cat.gstPercent;
      if (cat.hsnCode.isNotEmpty && _hsnController.text.isEmpty) {
        _hsnController.text = cat.hsnCode;
      }
    });
  }

  void _generateBarcode() {
    setState(() {
      _barcodeController.text = '890${(1000000 + Random().nextInt(8999999))}';
    });
  }

  Future<void> _saveProduct() async {
    final name = _nameController.text.trim();
    final barcode = _barcodeController.text.trim();
    final cost = double.tryParse(_costPriceController.text.trim()) ?? 0.0;
    final price = double.tryParse(_sellingPriceController.text.trim()) ?? 0.0;
    final stock = int.tryParse(_stockController.text.trim()) ?? 0;
    final reorder = int.tryParse(_reorderController.text.trim()) ?? 10;

    if (name.isEmpty) {
      AntdMessage.error(context, 'Please enter Product Name');
      return;
    }

    if (barcode.isEmpty) {
      AntdMessage.error(context, 'Please enter or generate Barcode/SKU');
      return;
    }

    if (price <= 0) {
      AntdMessage.error(context, 'Selling Price must be greater than zero');
      return;
    }

    if (cost < 0) {
      AntdMessage.error(context, 'Cost Price cannot be negative');
      return;
    }

    setState(() => _isSaving = true);
    await Future.delayed(const Duration(milliseconds: 200));

    if (widget.product == null) {
      final newProd = Product(
        id: 'p_${DateTime.now().millisecondsSinceEpoch}',
        name: name,
        category: _selectedCategory,
        subcategory: _selectedSubcategory ?? '',
        barcode: barcode,
        price: price,
        costPrice: cost,
        gstPercent: _selectedGst,
        stock: stock,
        uom: _selectedUom,
        hsnCode: _hsnController.text.trim(),
        imageUrl: _imageUrlController.text.trim(),
        reorderLevel: reorder,
        isActive: _isActive,
      );
      widget.repo.addProduct(newProd);
      if (mounted) {
        Navigator.pop(context);
        AntdMessage.success(context, 'Product "$name" added to inventory');
      }
    } else {
      final updated = widget.product!.copyWith(
        name: name,
        category: _selectedCategory,
        subcategory: _selectedSubcategory ?? '',
        barcode: barcode,
        price: price,
        costPrice: cost,
        gstPercent: _selectedGst,
        stock: stock,
        uom: _selectedUom,
        hsnCode: _hsnController.text.trim(),
        imageUrl: _imageUrlController.text.trim(),
        reorderLevel: reorder,
        isActive: _isActive,
      );
      widget.repo.updateProduct(updated);
      if (mounted) {
        Navigator.pop(context);
        AntdMessage.success(context, 'Product "$name" updated successfully');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.product != null;
    final currentSubcats = widget.repo.getSubcategoriesForCategory(_selectedCategory);

    final cost = double.tryParse(_costPriceController.text) ?? 0.0;
    final selling = double.tryParse(_sellingPriceController.text) ?? 0.0;
    final profit = selling - cost;
    final marginPercent = selling > 0 ? ((profit / selling) * 100) : 0.0;
    final markupPercent = cost > 0 ? ((profit / cost) * 100) : 0.0;

    return AntdModal(
      title: isEdit ? 'Edit Product Master' : 'New Product Master',
      titleIcon: Icons.inventory_2_outlined,
      maxWidth: 680,
      content: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // SECTION 1: Item Identification
            _buildSectionHeader('Item Identification & Taxonomy'),
            const SizedBox(height: 10),

            // Product Name
            ErpFormWidgets.textField(
              controller: _nameController,
              label: 'Product Name',
              hintText: 'e.g. Artisan Filter Coffee (250g)',
              isRequired: true,
            ),
            const SizedBox(height: 12),

            // Barcode & UOM
            Row(
              children: [
                // Barcode / SKU with 40px Auto-generate Button
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Text(
                            'Barcode / SKU',
                            style: TextStyle(fontFamily: 'Poppins', fontSize: 12, fontWeight: FontWeight.w500, color: Color(0xFF1F1F1F)),
                          ),
                          Text(' *', style: TextStyle(fontFamily: 'Poppins', fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFFFF4D4F))),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: 40,
                              child: TextField(
                                controller: _barcodeController,
                                textAlignVertical: TextAlignVertical.center,
                                style: const TextStyle(fontFamily: 'Poppins', fontSize: 13, fontWeight: FontWeight.w400, color: Color(0xFF1F1F1F)),
                                decoration: InputDecoration(
                                  isDense: true,
                                  hintText: '8901234...',
                                  hintStyle: const TextStyle(fontFamily: 'Poppins', fontSize: 13, color: Color(0xFFBFBFBF)),
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                                  constraints: const BoxConstraints(minHeight: 40, maxHeight: 40),
                                  filled: true,
                                  fillColor: Colors.white,
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: const BorderSide(color: Color(0xFFD9D9D9), width: 1)),
                                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: const BorderSide(color: Color(0xFFD9D9D9), width: 1)),
                                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: const BorderSide(color: AppColors.pitchBlack, width: 1.5)),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            height: 40,
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: const Color(0xFF1F1F1F),
                                side: const BorderSide(color: Color(0xFFD9D9D9), width: 1),
                                padding: const EdgeInsets.symmetric(horizontal: 10),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                              ),
                              onPressed: _generateBarcode,
                              icon: const Icon(Icons.qr_code_rounded, size: 16, color: Color(0xFF595959)),
                              label: const Text('Generate', style: TextStyle(fontFamily: 'Poppins', fontSize: 12, fontWeight: FontWeight.w500)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                // UOM Dropdown
                Expanded(
                  flex: 2,
                  child: ErpFormWidgets.dropdownField<String>(
                    label: 'UOM (Unit)',
                    value: _selectedUom,
                    items: _uomOptions
                        .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedUom = val);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Category & Subcategory
            Row(
              children: [
                // Category
                Expanded(
                  child: ErpFormWidgets.dropdownField<String>(
                    label: 'Category',
                    value: _selectedCategory,
                    isRequired: true,
                    items: widget.repo.categories
                        .map((c) => DropdownMenuItem(value: c.name, child: Text(c.name)))
                        .toList(),
                    onChanged: _onCategoryChanged,
                  ),
                ),
                const SizedBox(width: 12),
                // Sub-Category
                Expanded(
                  child: ErpFormWidgets.dropdownField<String>(
                    label: 'Sub-Category',
                    value: _selectedSubcategory,
                    hintText: currentSubcats.isEmpty ? 'None (No sub-categories)' : 'Select sub-category',
                    items: [
                      const DropdownMenuItem(value: '', child: Text('None (General)')),
                      ...currentSubcats.map((s) => DropdownMenuItem(value: s.name, child: Text(s.name))),
                    ],
                    onChanged: (val) => setState(() => _selectedSubcategory = val),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // SECTION 2: Product Image & Visuals
            _buildSectionHeader('Product Image & Visuals'),
            const SizedBox(height: 10),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Live Preview Box (68x68)
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: AppColors.canvas,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppColors.border),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _imageUrlController.text.trim().isNotEmpty
                      ? Image.network(
                          _imageUrlController.text.trim(),
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => const Center(
                            child: Icon(Icons.broken_image_outlined, size: 22, color: AppColors.zinc400),
                          ),
                          loadingBuilder: (ctx, child, progress) {
                            if (progress == null) return child;
                            return const Center(
                              child: SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.pitchBlack),
                              ),
                            );
                          },
                        )
                      : const Center(
                          child: Icon(Icons.image_outlined, size: 24, color: AppColors.zinc400),
                        ),
                ),
                const SizedBox(width: 12),
                // Image URL input & Quick Presets
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ErpFormWidgets.textField(
                        controller: _imageUrlController,
                        label: 'Image URL',
                        hintText: 'https://images.unsplash.com/... or click a preset below',
                        prefixIcon: Icons.link_rounded,
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          _buildPresetChip('Coffee', 'https://images.unsplash.com/photo-1514432324607-a09d9b4aefdd?w=260&auto=format&fit=crop&q=65'),
                          _buildPresetChip('Tea', 'https://images.unsplash.com/photo-1576092768241-dec231879fc3?w=260&auto=format&fit=crop&q=65'),
                          _buildPresetChip('Bread', 'https://images.unsplash.com/photo-1509440159596-0249088772ff?w=260&auto=format&fit=crop&q=65'),
                          _buildPresetChip('Pastry', 'https://images.unsplash.com/photo-1555507036-ab1f4038808a?w=260&auto=format&fit=crop&q=65'),
                          _buildPresetChip('Ghee', 'https://images.unsplash.com/photo-1589985270826-4b7bb135bc9d?w=260&auto=format&fit=crop&q=65'),
                          _buildPresetChip('Almonds', 'https://images.unsplash.com/photo-1508061253366-f7da158b6d46?w=260&auto=format&fit=crop&q=65'),
                          _buildPresetChip('Cookies', 'https://images.unsplash.com/photo-1499636136210-6f4ee915583e?w=260&auto=format&fit=crop&q=65'),
                          _buildPresetChip('Spices', 'https://images.unsplash.com/photo-1596040033229-a9821ebd058d?w=260&auto=format&fit=crop&q=65'),
                          _buildPresetChip('Oil', 'https://images.unsplash.com/photo-1474979266404-7eaacbcd87c5?w=260&auto=format&fit=crop&q=65'),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // SECTION 3: Pricing & Margin
            _buildSectionHeader('Pricing, Margin & GST Taxation'),
            const SizedBox(height: 10),

            Row(
              children: [
                // Cost Price (40px)
                Expanded(
                  child: ErpFormWidgets.textField(
                    controller: _costPriceController,
                    label: 'Cost Price (₹)',
                    hintText: '0.00',
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 12),
                // Selling Price (40px)
                Expanded(
                  child: ErpFormWidgets.textField(
                    controller: _sellingPriceController,
                    label: 'Selling Price / MRP (₹)',
                    hintText: '0.00',
                    isRequired: true,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                // GST Slab Dropdown (40px)
                Expanded(
                  child: ErpFormWidgets.dropdownField<double>(
                    label: 'GST Slab',
                    value: _selectedGst,
                    items: const [
                      DropdownMenuItem(value: 0.0, child: Text('0% (Exempt)')),
                      DropdownMenuItem(value: 5.0, child: Text('5% GST')),
                      DropdownMenuItem(value: 12.0, child: Text('12% GST')),
                      DropdownMenuItem(value: 18.0, child: Text('18% GST')),
                      DropdownMenuItem(value: 28.0, child: Text('28% Luxury')),
                    ],
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedGst = val);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                // Live Margin & Profit Pill Indicator (40px)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Gross Margin & Profit',
                        style: TextStyle(fontFamily: 'Poppins', fontSize: 12, fontWeight: FontWeight.w500, color: Color(0xFF1F1F1F)),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        height: 40,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: marginPercent > 0 ? const Color(0xFFF6FFED) : (marginPercent < 0 ? const Color(0xFFFFF1F0) : Colors.white),
                          border: Border.all(
                            color: marginPercent > 0 ? const Color(0xFFB7EB8F) : (marginPercent < 0 ? const Color(0xFFFFA39E) : const Color(0xFFD9D9D9)),
                            width: 1,
                          ),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        alignment: Alignment.centerLeft,
                        child: Text(
                          marginPercent != 0
                              ? '${marginPercent.toStringAsFixed(1)}% margin (₹${profit.toStringAsFixed(2)}) • ${markupPercent.toStringAsFixed(0)}% markup'
                              : '0.0% margin (₹0.00)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: marginPercent > 0 ? const Color(0xFF389E0D) : (marginPercent < 0 ? const Color(0xFFCF1322) : const Color(0xFF8C8C8C)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // SECTION 4: Stock Control & Status
            _buildSectionHeader('Inventory, Logistics & Status'),
            const SizedBox(height: 10),

            Row(
              children: [
                // Opening Stock
                Expanded(
                  child: ErpFormWidgets.textField(
                    controller: _stockController,
                    label: 'Current / Opening Stock',
                    hintText: '0',
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 12),
                // Reorder Level
                Expanded(
                  child: ErpFormWidgets.textField(
                    controller: _reorderController,
                    label: 'Low Stock Alert Trigger',
                    hintText: '10',
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                // HSN Code
                Expanded(
                  child: ErpFormWidgets.textField(
                    controller: _hsnController,
                    label: 'HSN / SAC Code',
                    hintText: 'e.g. 0901',
                  ),
                ),
                const SizedBox(width: 12),
                // Status Dropdown
                Expanded(
                  child: ErpFormWidgets.dropdownField<bool>(
                    label: 'Status',
                    value: _isActive,
                    items: const [
                      DropdownMenuItem(value: true, child: Text('Active')),
                      DropdownMenuItem(value: false, child: Text('Inactive')),
                    ],
                    onChanged: (val) {
                      if (val != null) setState(() => _isActive = val);
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        ErpFormWidgets.outlinedButton(
          onPressed: () => Navigator.pop(context),
          text: 'Cancel',
        ),
        ErpFormWidgets.primaryButton(
          onPressed: _saveProduct,
          text: isEdit ? 'Update Product' : 'Save Product',
          icon: Icons.check,
          isLoading: _isSaving,
        ),
      ],
    );
  }

  Widget _buildPresetChip(String label, String url) {
    final isSelected = _imageUrlController.text.trim() == url;
    return InkWell(
      onTap: () {
        setState(() {
          _imageUrlController.text = url;
        });
      },
      borderRadius: BorderRadius.circular(4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.pitchBlack : Colors.white,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: isSelected ? AppColors.pitchBlack : const Color(0xFFD9D9D9)),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 10,
            fontWeight: FontWeight.w500,
            color: isSelected ? Colors.white : AppColors.zinc700,
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border, width: 1)),
      ),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 10,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.6,
          color: AppColors.zinc700,
        ),
      ),
    );
  }
}
