import 'package:flutter/material.dart';
import '../services/auth_service.dart';

class InventoryListScreen extends StatefulWidget {
  final Map<String, dynamic>? farm;

  const InventoryListScreen({super.key, this.farm});

  @override
  State<InventoryListScreen> createState() => _InventoryListScreenState();
}

class _InventoryListScreenState extends State<InventoryListScreen> {
  static const Color _primaryGreen = Color(0xFF0C3823);
  static const Color _accentGreen = Color(0xFF2D6A4F);
  static const Color _bg = Color(0xFFEFF6F1);
  static const Color _border = Color(0xFFE5E7EB);

  List<dynamic> _items = [];
  List<dynamic> _filtered = [];
  bool _isLoading = true;
  String? _error;
  String _searchQuery = '';
  String? _selectedCategory;
  final _searchCtrl = TextEditingController();

  static const _categories = [
    'Feed',
    'Medicine',
    'Equipment',
    'Fertilizer',
    'Seed',
    'Tool',
    'Other',
  ];

  static const _units = [
    'kg',
    'liter',
    'bag',
    'piece',
    'box',
    'gram',
    'bottle',
    'ton',
  ];

  @override
  void initState() {
    super.initState();
    _loadInventory();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadInventory() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final farmId = widget.farm != null
        ? (widget.farm!['id'] is int
            ? widget.farm!['id'] as int
            : int.tryParse(widget.farm!['id'].toString()))
        : null;

    final result = await AuthService.getInventory(farmId: farmId);
    if (!mounted) return;

    if (result['success'] == true && result['data'] is List) {
      setState(() {
        _items = result['data'];
        _isLoading = false;
      });
      _applyFilters();
    } else {
      setState(() {
        _error = result['message'] ?? 'Failed to load inventory.';
        _isLoading = false;
      });
    }
  }

  void _applyFilters() {
    setState(() {
      _filtered = _items.where((item) {
        final name = (item['item_name'] ?? '').toString().toLowerCase();
        final cat = (item['category'] ?? '').toString().toLowerCase();
        final loc = (item['location'] ?? '').toString().toLowerCase();
        final sup = (item['supplier'] ?? '').toString().toLowerCase();
        final q = _searchQuery.toLowerCase();

        final matchesQuery = q.isEmpty ||
            name.contains(q) ||
            cat.contains(q) ||
            loc.contains(q) ||
            sup.contains(q);

        final matchesCategory = _selectedCategory == null ||
            (item['category'] ?? '').toString().toLowerCase() ==
                _selectedCategory!.toLowerCase();

        return matchesQuery && matchesCategory;
      }).toList();
    });
  }

  Future<void> _deleteItem(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Item',
            style: TextStyle(
                color: Color(0xFF111827), fontWeight: FontWeight.w700)),
        content: const Text(
          'Are you sure you want to delete this inventory item?',
          style: TextStyle(color: Color(0xFF4B5563)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final result = await AuthService.deleteInventoryItem(id);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(result['message'] ?? ''),
      backgroundColor: result['success'] == true
          ? const Color(0xFF15803D)
          : const Color(0xFFDC2626),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));

    if (result['success'] == true) _loadInventory();
  }

  Future<void> _showItemForm({Map<String, dynamic>? existing}) async {
    final isEdit = existing != null;
    final formKey = GlobalKey<FormState>();
    bool isSubmitting = false;

    List<dynamic> farms = [];
    int? selectedFarmId;

    final farmsResult = await AuthService.getFarms();
    if (farmsResult['success'] == true && farmsResult['data'] is List) {
      farms = farmsResult['data'];
    }
    if (!mounted) return;

    if (widget.farm != null) {
      selectedFarmId = widget.farm!['id'] is int
          ? widget.farm!['id'] as int
          : int.tryParse(widget.farm!['id'].toString());
    } else if (isEdit && existing['farm_id'] != null) {
      selectedFarmId = existing['farm_id'] is int
          ? existing['farm_id'] as int
          : int.tryParse(existing['farm_id'].toString());
    } else if (farms.isNotEmpty) {
      selectedFarmId = farms[0]['id'] as int;
    }

    final nameCtrl = TextEditingController(text: existing?['item_name'] ?? '');
    final qtyCtrl =
        TextEditingController(text: existing?['quantity']?.toString() ?? '');
    final minQtyCtrl = TextEditingController(
        text: (existing?['min_quantity'] ?? existing?['minimum_stock'])
                ?.toString() ??
            '');
    final priceCtrl =
        TextEditingController(text: existing?['unit_price']?.toString() ?? '');
    final locCtrl = TextEditingController(text: existing?['location'] ?? '');
    final supCtrl = TextEditingController(text: existing?['supplier'] ?? '');
    final now = DateTime.now();
    final todayStr =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final dateCtrl = TextEditingController(
        text: (existing?['last_restocked_date'] ?? existing?['purchase_date']) ??
            todayStr);
    final descCtrl =
        TextEditingController(text: existing?['description'] ?? '');

    String selectedCat = existing?['category'] ?? _categories[0];
    String selectedUnit = existing?['unit'] ?? _units[0];

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          return Container(
            height: MediaQuery.of(ctx).size.height * 0.92,
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Column(
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                      color: const Color(0xFFD1D5DB),
                      borderRadius: BorderRadius.circular(2)),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDCFCE7),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.inventory_2_rounded,
                            color: Color(0xFF15803D), size: 20),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        isEdit ? 'Edit Inventory Item' : 'Add Inventory Item',
                        style: const TextStyle(
                            color: _primaryGreen,
                            fontSize: 18,
                            fontWeight: FontWeight.w700),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.close, color: Color(0xFF6B7280)),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                ),
                const Divider(color: Color(0xFFE5E7EB), height: 24),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                    child: Form(
                      key: formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _label('Farm *'),
                          _dropdown<int>(
                            value: selectedFarmId,
                            hint: 'Select farm',
                            items: farms.map<DropdownMenuItem<int>>((f) {
                              return DropdownMenuItem<int>(
                                value: f['id'] as int,
                                child: Text(f['name'] ?? 'Farm #${f['id']}',
                                    style: const TextStyle(
                                        color: Color(0xFF111827),
                                        fontSize: 14)),
                              );
                            }).toList(),
                            onChanged: (val) =>
                                setModalState(() => selectedFarmId = val),
                          ),
                          const SizedBox(height: 14),

                          _label('Item Name *'),
                          _textField(
                            controller: nameCtrl,
                            hint: 'e.g. Mineral Mixture, Feed Bags',
                            validator: (v) => v == null || v.trim().isEmpty
                                ? 'Item name is required'
                                : null,
                          ),
                          const SizedBox(height: 14),

                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _label('Category *'),
                                    _dropdown<String>(
                                      value: selectedCat,
                                      hint: 'Select category',
                                      items: _categories.map((c) {
                                        return DropdownMenuItem(
                                            value: c,
                                            child: Text(c,
                                                style: const TextStyle(
                                                    color: Color(0xFF111827),
                                                    fontSize: 14)));
                                      }).toList(),
                                      onChanged: (val) {
                                        if (val != null) {
                                          setModalState(
                                              () => selectedCat = val);
                                        }
                                      },
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _label('Unit *'),
                                    _dropdown<String>(
                                      value: selectedUnit,
                                      hint: 'Select unit',
                                      items: _units.map((u) {
                                        return DropdownMenuItem(
                                            value: u,
                                            child: Text(u,
                                                style: const TextStyle(
                                                    color: Color(0xFF111827),
                                                    fontSize: 14)));
                                      }).toList(),
                                      onChanged: (val) {
                                        if (val != null) {
                                          setModalState(
                                              () => selectedUnit = val);
                                        }
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _label('Quantity *'),
                                    _textField(
                                      controller: qtyCtrl,
                                      hint: 'e.g. 50',
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                              decimal: true),
                                      validator: (v) =>
                                          v == null || v.trim().isEmpty
                                              ? 'Required'
                                              : null,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _label('Min. Stock Alert'),
                                    _textField(
                                      controller: minQtyCtrl,
                                      hint: 'e.g. 10',
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                              decimal: true),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _label('Unit Price (₹)'),
                                    _textField(
                                      controller: priceCtrl,
                                      hint: 'e.g. 8.00',
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                              decimal: true),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          _label('Storage Location'),
                          _textField(
                            controller: locCtrl,
                            hint: 'e.g. Warehouse A, Room 2',
                          ),
                          const SizedBox(height: 14),

                          _label('Supplier'),
                          _textField(
                            controller: supCtrl,
                            hint: 'e.g. ABC Fodder Supplier',
                          ),
                          const SizedBox(height: 14),

                          _label('Restocked Date'),
                          _dateField(ctx, dateCtrl, setModalState),
                          const SizedBox(height: 14),

                          _label('Notes / Description'),
                          _textField(
                            controller: descCtrl,
                            hint: 'Optional notes or batch details',
                            maxLines: 2,
                          ),
                          const SizedBox(height: 24),

                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: ElevatedButton(
                              onPressed: isSubmitting
                                  ? null
                                  : () async {
                                      if (!formKey.currentState!.validate()) {
                                        return;
                                      }
                                      if (selectedFarmId == null) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                            content:
                                                Text('Please select a farm'),
                                            backgroundColor: Color(0xFFDC2626),
                                          ),
                                        );
                                        return;
                                      }
                                      setModalState(() => isSubmitting = true);

                                      Map<String, dynamic> res;
                                      if (isEdit) {
                                        res = await AuthService
                                            .updateInventoryItem(
                                          id: existing['id'] as int,
                                          farmId: selectedFarmId,
                                          category: selectedCat,
                                          itemName: nameCtrl.text.trim(),
                                          quantity: qtyCtrl.text.trim(),
                                          unit: selectedUnit,
                                          minQuantity: minQtyCtrl
                                                  .text.trim().isNotEmpty
                                              ? minQtyCtrl.text.trim()
                                              : null,
                                          unitPrice:
                                              priceCtrl.text.trim().isNotEmpty
                                                  ? priceCtrl.text.trim()
                                                  : null,
                                          location:
                                              locCtrl.text.trim().isNotEmpty
                                                  ? locCtrl.text.trim()
                                                  : null,
                                          supplier:
                                              supCtrl.text.trim().isNotEmpty
                                                  ? supCtrl.text.trim()
                                                  : null,
                                          lastRestockedDate:
                                              dateCtrl.text.trim().isNotEmpty
                                                  ? dateCtrl.text.trim()
                                                  : null,
                                          description:
                                              descCtrl.text.trim().isNotEmpty
                                                  ? descCtrl.text.trim()
                                                  : null,
                                        );
                                      } else {
                                        res = await AuthService
                                            .createInventoryItem(
                                          farmId: selectedFarmId!,
                                          category: selectedCat,
                                          itemName: nameCtrl.text.trim(),
                                          quantity: qtyCtrl.text.trim(),
                                          unit: selectedUnit,
                                          minQuantity: minQtyCtrl
                                                  .text.trim().isNotEmpty
                                              ? minQtyCtrl.text.trim()
                                              : null,
                                          unitPrice:
                                              priceCtrl.text.trim().isNotEmpty
                                                  ? priceCtrl.text.trim()
                                                  : null,
                                          location:
                                              locCtrl.text.trim().isNotEmpty
                                                  ? locCtrl.text.trim()
                                                  : null,
                                          supplier:
                                              supCtrl.text.trim().isNotEmpty
                                                  ? supCtrl.text.trim()
                                                  : null,
                                          lastRestockedDate:
                                              dateCtrl.text.trim().isNotEmpty
                                                  ? dateCtrl.text.trim()
                                                  : null,
                                          description:
                                              descCtrl.text.trim().isNotEmpty
                                                  ? descCtrl.text.trim()
                                                  : null,
                                        );
                                      }

                                      setModalState(
                                          () => isSubmitting = false);
                                      if (!context.mounted) return;

                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(SnackBar(
                                        content: Text(res['message'] ??
                                            (res['success'] == true
                                                ? 'Saved!'
                                                : 'Failed')),
                                        backgroundColor: res['success'] == true
                                            ? const Color(0xFF15803D)
                                            : const Color(0xFFDC2626),
                                        behavior: SnackBarBehavior.floating,
                                        shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(12)),
                                      ));

                                      if (res['success'] == true) {
                                        Navigator.pop(ctx);
                                        _loadInventory();
                                      }
                                    },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _primaryGreen,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14)),
                              ),
                              child: isSubmitting
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2),
                                    )
                                  : Text(
                                      isEdit ? 'Update Item' : 'Save Item',
                                      style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text,
            style: const TextStyle(
                color: Color(0xFF374151),
                fontSize: 12.5,
                fontWeight: FontWeight.w600)),
      );

  Widget _textField({
    required TextEditingController controller,
    String? hint,
    TextInputType? keyboardType,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) =>
      TextFormField(
        controller: controller,
        validator: validator,
        keyboardType: keyboardType,
        maxLines: maxLines,
        style: const TextStyle(color: Color(0xFF111827), fontSize: 14),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle:
              const TextStyle(color: Color(0xFF9CA3AF), fontSize: 13),
          filled: true,
          fillColor: const Color(0xFFF9FAFB),
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _border)),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _border)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _accentGreen, width: 1.5)),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        ),
      );

  Widget _dropdown<T>({
    T? value,
    String? hint,
    required List<DropdownMenuItem<T>> items,
    required void Function(T?) onChanged,
  }) =>
      DropdownButtonFormField<T>(
        initialValue: value,
        items: items,
        onChanged: onChanged,
        dropdownColor: Colors.white,
        style: const TextStyle(color: Color(0xFF111827), fontSize: 14),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle:
              const TextStyle(color: Color(0xFF9CA3AF), fontSize: 13),
          filled: true,
          fillColor: const Color(0xFFF9FAFB),
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _border)),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _border)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _accentGreen, width: 1.5)),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        ),
      );

  Widget _dateField(
          BuildContext ctx, TextEditingController ctrl, StateSetter setModalState) =>
      TextFormField(
        controller: ctrl,
        readOnly: true,
        style: const TextStyle(color: Color(0xFF111827), fontSize: 14),
        decoration: InputDecoration(
          hintText: 'YYYY-MM-DD',
          hintStyle:
              const TextStyle(color: Color(0xFF9CA3AF), fontSize: 13),
          filled: true,
          fillColor: const Color(0xFFF9FAFB),
          suffixIcon: const Icon(Icons.calendar_today_rounded,
              color: Color(0xFF6B7280), size: 18),
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _border)),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _border)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _accentGreen, width: 1.5)),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        ),
        onTap: () async {
          DateTime initial = DateTime.now();
          if (ctrl.text.isNotEmpty) {
            try {
              initial = DateTime.parse(ctrl.text);
            } catch (_) {}
          }
          final picked = await showDatePicker(
            context: ctx,
            initialDate: initial,
            firstDate: DateTime(2000),
            lastDate: DateTime(2035),
            builder: (context, child) => Theme(
              data: ThemeData.light().copyWith(
                colorScheme: const ColorScheme.light(
                  primary: _primaryGreen,
                  onPrimary: Colors.white,
                  surface: Colors.white,
                  onSurface: Color(0xFF111827),
                ),
              ),
              child: child!,
            ),
          );
          if (picked != null) {
            setModalState(() => ctrl.text =
                '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}');
          }
        },
      );

  Color _categoryColor(String cat) {
    switch (cat.toLowerCase()) {
      case 'feed':
        return const Color(0xFFD97706);
      case 'medicine':
        return const Color(0xFFDC2626);
      case 'equipment':
        return const Color(0xFF2563EB);
      case 'fertilizer':
        return const Color(0xFF16A34A);
      case 'seed':
        return const Color(0xFF059669);
      case 'tool':
        return const Color(0xFF9333EA);
      default:
        return const Color(0xFF4B5563);
    }
  }

  Color _categoryBg(String cat) {
    switch (cat.toLowerCase()) {
      case 'feed':
        return const Color(0xFFFEF3C7);
      case 'medicine':
        return const Color(0xFFFEE2E2);
      case 'equipment':
        return const Color(0xFFDBEAFE);
      case 'fertilizer':
        return const Color(0xFFDCFCE7);
      case 'seed':
        return const Color(0xFFD1FAE5);
      case 'tool':
        return const Color(0xFFF3E8FF);
      default:
        return const Color(0xFFF3F4F6);
    }
  }

  @override
  Widget build(BuildContext context) {
    double totalVal = 0;
    int lowStockCount = 0;
    for (final it in _filtered) {
      final qty = double.tryParse(it['quantity']?.toString() ?? '0') ?? 0;
      final minQty = double.tryParse(
              (it['min_quantity'] ?? it['minimum_stock'])?.toString() ??
                  '0') ??
          0;
      final price = double.tryParse(it['unit_price']?.toString() ?? '0') ?? 0;
      final v = double.tryParse(it['total_value']?.toString() ?? '') ??
          (qty * price);
      totalVal += v;
      if (minQty > 0 && qty <= minQty) {
        lowStockCount++;
      }
    }

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _primaryGreen,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.farm != null ? '${widget.farm!['name']} Inventory' : 'Farm Inventory',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white, size: 22),
            onPressed: _loadInventory,
            tooltip: 'Refresh',
          ),
          const SizedBox(width: 4),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showItemForm(),
        backgroundColor: _primaryGreen,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text(
          'Add Item',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      ),
      body: Column(
        children: [
          // Subheader
          Container(
            color: Colors.white,
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Inventory & Supplies',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: _primaryGreen,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.farm != null
                      ? 'Managing stock for ${widget.farm!['name']}'
                      : 'Live stock monitoring, feeds, medicines & equipment',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF6B7280),
                  ),
                ),
              ],
            ),
          ),

          // Summary Banner Card
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _border),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'TOTAL ITEMS',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF6B7280),
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_filtered.length}',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: _primaryGreen,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(width: 1, height: 36, color: _border),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'LOW STOCK',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF6B7280),
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$lowStockCount',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: lowStockCount > 0
                                ? const Color(0xFFDC2626)
                                : const Color(0xFF15803D),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(width: 1, height: 36, color: _border),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'TOTAL VALUE',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF6B7280),
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '₹${totalVal.toStringAsFixed(0)}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF111827),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Search & Filter
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                Container(
                  height: 46,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _border),
                  ),
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (v) {
                      _searchQuery = v;
                      _applyFilters();
                    },
                    style: const TextStyle(
                        color: Color(0xFF111827), fontSize: 13.5),
                    decoration: InputDecoration(
                      hintText: 'Search items, category, supplier, location...',
                      hintStyle: const TextStyle(
                          color: Color(0xFF9CA3AF), fontSize: 13),
                      prefixIcon: const Icon(Icons.search_rounded,
                          color: Color(0xFF9CA3AF), size: 20),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear,
                                  color: Color(0xFF9CA3AF), size: 18),
                              onPressed: () {
                                _searchCtrl.clear();
                                _searchQuery = '';
                                _applyFilters();
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _chip(null, 'All'),
                      ..._categories.map((c) => _chip(c, c)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // List
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: _primaryGreen))
                : _error != null
                    ? _buildError()
                    : _filtered.isEmpty
                        ? _buildEmpty()
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
                            itemCount: _filtered.length,
                            itemBuilder: (ctx, i) =>
                                _buildItemCard(_filtered[i]),
                          ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String? value, String label) {
    final isSelected = _selectedCategory == value;
    return GestureDetector(
      onTap: () {
        setState(() => _selectedCategory = value);
        _applyFilters();
      },
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? _primaryGreen : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: isSelected ? _primaryGreen : _border),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : const Color(0xFF4B5563),
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildItemCard(Map<String, dynamic> item) {
    final cat = item['category'] ?? 'Other';
    final catColor = _categoryColor(cat);
    final catBg = _categoryBg(cat);
    final itemName = item['item_name'] ?? '';
    final qty = double.tryParse(item['quantity']?.toString() ?? '0') ?? 0;
    final minQty = double.tryParse(
            (item['min_quantity'] ?? item['minimum_stock'])?.toString() ??
                '0') ??
        0;
    final unit = item['unit'] ?? 'kg';
    final unitPrice =
        double.tryParse(item['unit_price']?.toString() ?? '') ?? 0;
    final totalVal =
        double.tryParse(item['total_value']?.toString() ?? '') ??
            (qty * unitPrice);
    final loc = item['location'];
    final sup = item['supplier'];
    final farm = item['farm'];
    final isLowStock = minQty > 0 && qty <= minQty;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isLowStock ? const Color(0xFFFCA5A5) : _border,
          width: isLowStock ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: catBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.inventory_2_rounded,
                      color: catColor, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        itemName,
                        style: const TextStyle(
                          color: Color(0xFF111827),
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: catBg,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              cat,
                              style: TextStyle(
                                color: catColor,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (isLowStock) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEE2E2),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'LOW STOCK',
                                style: TextStyle(
                                  color: Color(0xFFDC2626),
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${qty.toStringAsFixed(qty.truncateToDouble() == qty ? 0 : 2)} $unit',
                      style: TextStyle(
                        color: isLowStock
                            ? const Color(0xFFDC2626)
                            : _primaryGreen,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    if (totalVal > 0)
                      Text(
                        '₹${totalVal.toStringAsFixed(2)}',
                        style: const TextStyle(
                          color: Color(0xFF6B7280),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          Container(height: 1, color: const Color(0xFFF3F4F6)),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 6, 8, 8),
            child: Row(
              children: [
                if (loc != null && loc.toString().isNotEmpty) ...[
                  const Icon(Icons.location_on_outlined,
                      color: Color(0xFF9CA3AF), size: 14),
                  const SizedBox(width: 4),
                  Text(
                    '$loc',
                    style: const TextStyle(
                      color: Color(0xFF6B7280),
                      fontSize: 11.5,
                    ),
                  ),
                ],
                if (sup != null && sup.toString().isNotEmpty) ...[
                  const SizedBox(width: 10),
                  const Icon(Icons.local_shipping_outlined,
                      color: Color(0xFF9CA3AF), size: 14),
                  const SizedBox(width: 4),
                  Text(
                    '$sup',
                    style: const TextStyle(
                      color: Color(0xFF6B7280),
                      fontSize: 11.5,
                    ),
                  ),
                ],
                if (farm != null) ...[
                  const SizedBox(width: 10),
                  const Icon(Icons.agriculture_rounded,
                      color: Color(0xFF9CA3AF), size: 14),
                  const SizedBox(width: 4),
                  Text(
                    farm['name'] ?? '',
                    style: const TextStyle(
                      color: Color(0xFF6B7280),
                      fontSize: 11.5,
                    ),
                  ),
                ],
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.edit_rounded,
                      color: _accentGreen, size: 19),
                  onPressed: () => _showItemForm(existing: item),
                  tooltip: 'Edit Item',
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints(minWidth: 36, minHeight: 36),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded,
                      color: Color(0xFFDC2626), size: 19),
                  onPressed: () => _deleteItem(item['id'] as int),
                  tooltip: 'Delete Item',
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints(minWidth: 36, minHeight: 36),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError() => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded,
                  color: Color(0xFFDC2626), size: 48),
              const SizedBox(height: 12),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: Color(0xFF374151), fontSize: 14),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _loadInventory,
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Retry'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primaryGreen,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
      );

  Widget _buildEmpty() => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.inventory_2_outlined,
                color: Color(0xFF9CA3AF), size: 64),
            const SizedBox(height: 16),
            Text(
              _searchQuery.isNotEmpty || _selectedCategory != null
                  ? 'No inventory items match filters'
                  : 'No inventory items recorded yet',
              style: const TextStyle(
                  color: Color(0xFF4B5563),
                  fontSize: 15,
                  fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            const Text(
              'Tap + to add your first inventory item',
              style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 13),
            ),
          ],
        ),
      );
}
