import 'package:flutter/material.dart';
import '../services/auth_service.dart';

class ExpenseListScreen extends StatefulWidget {
  final Map<String, dynamic>? farm;
  final Map<String, dynamic>? animal;

  const ExpenseListScreen({super.key, this.farm, this.animal});

  @override
  State<ExpenseListScreen> createState() => _ExpenseListScreenState();
}

class _ExpenseListScreenState extends State<ExpenseListScreen> {
  static const Color _primaryGreen = Color(0xFF0C3823);
  static const Color _accentGreen = Color(0xFF2D6A4F);
  static const Color _bg = Color(0xFFEFF6F1);
  static const Color _border = Color(0xFFE5E7EB);

  List<dynamic> _expenses = [];
  List<dynamic> _filtered = [];
  bool _isLoading = true;
  String? _error;
  String _searchQuery = '';
  String? _selectedCategory;
  final _searchCtrl = TextEditingController();

  static const _categories = [
    'Medicine',
    'Feed',
    'Equipment',
    'Labour',
    'Veterinary',
    'Maintenance',
    'Transport',
    'Electricity',
    'Other',
  ];

  static const _paymentMethods = [
    'cash',
    'upi',
    'bank_transfer',
    'cheque',
    'card'
  ];

  @override
  void initState() {
    super.initState();
    _loadExpenses();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadExpenses() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final farmId = widget.farm != null
        ? (widget.farm!['id'] is int
            ? widget.farm!['id'] as int
            : int.tryParse(widget.farm!['id'].toString()))
        : null;
    final animalId = widget.animal != null
        ? (widget.animal!['id'] is int
            ? widget.animal!['id'] as int
            : int.tryParse(widget.animal!['id'].toString()))
        : null;

    final result =
        await AuthService.getExpenses(farmId: farmId, animalId: animalId);
    if (!mounted) return;

    if (result['success'] == true && result['data'] is List) {
      setState(() {
        _expenses = result['data'];
        _isLoading = false;
      });
      _applyFilters();
    } else {
      setState(() {
        _error = result['message'] ?? 'Failed to load expenses.';
        _isLoading = false;
      });
    }
  }

  void _applyFilters() {
    setState(() {
      _filtered = _expenses.where((e) {
        final title = (e['title'] ?? '').toString().toLowerCase();
        final category =
            (e['expense_category'] ?? '').toString().toLowerCase();
        final supplier = (e['supplier'] ?? '').toString().toLowerCase();
        final q = _searchQuery.toLowerCase();
        final matchesQuery = q.isEmpty ||
            title.contains(q) ||
            category.contains(q) ||
            supplier.contains(q);
        final matchesCategory = _selectedCategory == null ||
            (e['expense_category'] ?? '').toString().toLowerCase() ==
                _selectedCategory!.toLowerCase();
        return matchesQuery && matchesCategory;
      }).toList();
    });
  }

  Future<void> _deleteExpense(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Expense',
            style: TextStyle(
                color: Color(0xFF111827), fontWeight: FontWeight.w700)),
        content: const Text(
          'Are you sure you want to delete this expense record?',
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

    final result = await AuthService.deleteExpense(id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(result['message'] ?? ''),
      backgroundColor: result['success'] == true
          ? const Color(0xFF15803D)
          : const Color(0xFFDC2626),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
    if (result['success'] == true) _loadExpenses();
  }

  Future<void> _showExpenseForm({Map<String, dynamic>? existing}) async {
    final isEdit = existing != null;
    final formKey = GlobalKey<FormState>();
    bool isSubmitting = false;

    List<dynamic> farms = [];
    List<dynamic> animals = [];
    int? selectedFarmId;
    int? selectedAnimalId;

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
    }

    if (widget.animal != null) {
      selectedAnimalId = widget.animal!['id'] is int
          ? widget.animal!['id'] as int
          : int.tryParse(widget.animal!['id'].toString());
    } else if (isEdit && existing['animal_id'] != null) {
      selectedAnimalId = existing['animal_id'] is int
          ? existing['animal_id'] as int
          : int.tryParse(existing['animal_id'].toString());
    }

    if (selectedFarmId != null) {
      final aResult = await AuthService.getAnimals(farmId: selectedFarmId);
      if (aResult['success'] == true && aResult['data'] is List) {
        animals = aResult['data'];
      }
    }
    if (!mounted) return;

    final titleCtrl = TextEditingController(text: existing?['title'] ?? '');
    final amountCtrl =
        TextEditingController(text: existing?['amount']?.toString() ?? '');
    final now = DateTime.now();
    final todayStr =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final dateCtrl =
        TextEditingController(text: existing?['expense_date'] ?? todayStr);
    final supplierCtrl =
        TextEditingController(text: existing?['supplier'] ?? '');
    final descCtrl =
        TextEditingController(text: existing?['description'] ?? '');
    final receiptCtrl =
        TextEditingController(text: existing?['receipt_number'] ?? '');
    String selectedCat = existing?['expense_category'] ?? _categories[0];
    String selectedPayment = existing?['payment_method'] ?? 'cash';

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
                          color: const Color(0xFFFEE2E2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.payments_rounded,
                            color: Color(0xFFDC2626), size: 20),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        isEdit ? 'Edit Expense Record' : 'Add Expense Record',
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
                          _label('Farm'),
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
                            onChanged: (val) async {
                              setModalState(() {
                                selectedFarmId = val;
                                selectedAnimalId = null;
                                animals = [];
                              });
                              if (val != null) {
                                final aRes = await AuthService.getAnimals(
                                    farmId: val);
                                if (aRes['success'] == true &&
                                    aRes['data'] is List) {
                                  setModalState(() => animals = aRes['data']);
                                }
                              }
                            },
                          ),
                          const SizedBox(height: 14),

                          if (animals.isNotEmpty) ...[
                            _label('Animal (Optional)'),
                            _dropdown<int>(
                              value: selectedAnimalId,
                              hint: 'Select animal',
                              items: animals.map<DropdownMenuItem<int>>((a) {
                                return DropdownMenuItem<int>(
                                  value: a['id'] as int,
                                  child: Text(
                                      '${a['name'] ?? ''} (${a['tag_number'] ?? '#${a['id']}'})',
                                      style: const TextStyle(
                                          color: Color(0xFF111827),
                                          fontSize: 14)),
                                );
                              }).toList(),
                              onChanged: (val) =>
                                  setModalState(() => selectedAnimalId = val),
                            ),
                            const SizedBox(height: 14),
                          ],

                          _label('Title / Purpose *'),
                          _textField(
                            controller: titleCtrl,
                            hint: 'e.g. Fodder purchase, Vaccine dose',
                            validator: (v) => v == null || v.trim().isEmpty
                                ? 'Title is required'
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
                                    _label('Amount (₹) *'),
                                    _textField(
                                      controller: amountCtrl,
                                      hint: 'e.g. 1500',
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
                            ],
                          ),
                          const SizedBox(height: 14),

                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _label('Payment Method'),
                                    _dropdown<String>(
                                      value: selectedPayment,
                                      hint: 'Select method',
                                      items: _paymentMethods.map((m) {
                                        return DropdownMenuItem(
                                            value: m,
                                            child: Text(
                                                m
                                                    .replaceAll('_', ' ')
                                                    .toUpperCase(),
                                                style: const TextStyle(
                                                    color: Color(0xFF111827),
                                                    fontSize: 14)));
                                      }).toList(),
                                      onChanged: (val) {
                                        if (val != null) {
                                          setModalState(
                                              () => selectedPayment = val);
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
                                    _label('Expense Date *'),
                                    _dateField(ctx, dateCtrl, setModalState),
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
                                    _label('Supplier / Payee'),
                                    _textField(
                                      controller: supplierCtrl,
                                      hint: 'e.g. Agro Vet Clinic',
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _label('Receipt / Invoice #'),
                                    _textField(
                                      controller: receiptCtrl,
                                      hint: 'e.g. INV-2024-01',
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          _label('Description / Notes'),
                          _textField(
                            controller: descCtrl,
                            hint: 'Additional notes or transaction reference',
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
                                      if (!isEdit && selectedFarmId == null) {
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
                                        res =
                                            await AuthService.updateExpense(
                                          id: existing['id'] as int,
                                          farmId: selectedFarmId,
                                          animalId: selectedAnimalId,
                                          title: titleCtrl.text.trim(),
                                          expenseCategory: selectedCat,
                                          amount: amountCtrl.text.trim(),
                                          expenseDate: dateCtrl.text.trim(),
                                          paymentMethod: selectedPayment,
                                          supplier: supplierCtrl.text
                                                  .trim()
                                                  .isNotEmpty
                                              ? supplierCtrl.text.trim()
                                              : null,
                                          receiptNumber: receiptCtrl.text
                                                  .trim()
                                                  .isNotEmpty
                                              ? receiptCtrl.text.trim()
                                              : null,
                                          description: descCtrl.text
                                                  .trim()
                                                  .isNotEmpty
                                              ? descCtrl.text.trim()
                                              : null,
                                        );
                                      } else {
                                        res =
                                            await AuthService.createExpense(
                                          farmId: selectedFarmId!,
                                          animalId: selectedAnimalId,
                                          title: titleCtrl.text.trim(),
                                          expenseCategory: selectedCat,
                                          amount: amountCtrl.text.trim(),
                                          expenseDate: dateCtrl.text.trim(),
                                          paymentMethod: selectedPayment,
                                          supplier: supplierCtrl.text
                                                  .trim()
                                                  .isNotEmpty
                                              ? supplierCtrl.text.trim()
                                              : null,
                                          receiptNumber: receiptCtrl.text
                                                  .trim()
                                                  .isNotEmpty
                                              ? receiptCtrl.text.trim()
                                              : null,
                                          description: descCtrl.text
                                                  .trim()
                                                  .isNotEmpty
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
                                        _loadExpenses();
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
                                      isEdit
                                          ? 'Update Expense'
                                          : 'Save Expense',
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

  Color _catColor(String cat) {
    switch (cat.toLowerCase()) {
      case 'medicine':
      case 'veterinary':
        return const Color(0xFFDC2626);
      case 'feed':
        return const Color(0xFFD97706);
      case 'equipment':
      case 'maintenance':
        return const Color(0xFF2563EB);
      case 'labour':
        return const Color(0xFF9333EA);
      case 'transport':
      case 'electricity':
        return const Color(0xFF0284C7);
      default:
        return const Color(0xFF4B5563);
    }
  }

  Color _catBg(String cat) {
    switch (cat.toLowerCase()) {
      case 'medicine':
      case 'veterinary':
        return const Color(0xFFFEE2E2);
      case 'feed':
        return const Color(0xFFFEF3C7);
      case 'equipment':
      case 'maintenance':
        return const Color(0xFFDBEAFE);
      case 'labour':
        return const Color(0xFFF3E8FF);
      case 'transport':
      case 'electricity':
        return const Color(0xFFE0F2FE);
      default:
        return const Color(0xFFF3F4F6);
    }
  }

  @override
  Widget build(BuildContext context) {
    double totalAmount = 0;
    for (final e in _filtered) {
      totalAmount += double.tryParse(e['amount']?.toString() ?? '0') ?? 0;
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
          widget.farm != null ? '${widget.farm!['name']} Expenses' : 'Farm Expenses',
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
            onPressed: _loadExpenses,
            tooltip: 'Refresh',
          ),
          const SizedBox(width: 4),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showExpenseForm(),
        backgroundColor: _primaryGreen,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text(
          'Add Expense',
          style: TextStyle(
              color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14),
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
                  'Expense Tracker',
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
                      ? 'Managing expenses for ${widget.farm!['name']}'
                      : 'Live records of feeds, medicines, labour & farm bills',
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
                          'TOTAL SPENT',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF6B7280),
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '₹${totalAmount.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFFDC2626),
                            letterSpacing: -0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(width: 1, height: 36, color: _border),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'TRANSACTIONS',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF6B7280),
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_filtered.length} entries',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: _primaryGreen,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Search + Category chips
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
                      hintText: 'Search title, category, supplier...',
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
                                _buildCard(_filtered[i]),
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

  Widget _buildCard(Map<String, dynamic> e) {
    final category = e['expense_category'] ?? 'Other';
    final catColor = _catColor(category);
    final catBg = _catBg(category);
    final amount = double.tryParse(e['amount']?.toString() ?? '0') ?? 0;
    final date = e['expense_date'] ?? '';
    final payMethod = (e['payment_method'] ?? 'cash')
        .toString()
        .replaceAll('_', ' ')
        .toUpperCase();
    final farm = e['farm'];
    final animal = e['animal'];

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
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
                  child: Icon(Icons.payments_rounded,
                      color: catColor, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        e['title'] ?? '',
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
                              category,
                              style: TextStyle(
                                color: catColor,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            date,
                            style: const TextStyle(
                              color: Color(0xFF9CA3AF),
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '-₹${amount.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: Color(0xFFDC2626),
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      payMethod,
                      style: const TextStyle(
                        color: Color(0xFF6B7280),
                        fontSize: 10,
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
                if (farm != null) ...[
                  const Icon(Icons.agriculture_rounded,
                      color: Color(0xFF9CA3AF), size: 14),
                  const SizedBox(width: 4),
                  Text(
                    farm['name'] ?? '',
                    style: const TextStyle(
                        color: Color(0xFF6B7280), fontSize: 11.5),
                  ),
                ],
                if (animal != null) ...[
                  const SizedBox(width: 10),
                  const Icon(Icons.cruelty_free_rounded,
                      color: Color(0xFF9CA3AF), size: 14),
                  const SizedBox(width: 4),
                  Text(
                    animal['tag_number'] ?? '',
                    style: const TextStyle(
                        color: Color(0xFF6B7280), fontSize: 11.5),
                  ),
                ],
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.edit_rounded,
                      color: _accentGreen, size: 19),
                  onPressed: () => _showExpenseForm(existing: e),
                  tooltip: 'Edit Expense',
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints(minWidth: 36, minHeight: 36),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded,
                      color: Color(0xFFDC2626), size: 19),
                  onPressed: () => _deleteExpense(e['id'] as int),
                  tooltip: 'Delete Expense',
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
                onPressed: _loadExpenses,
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
            const Icon(Icons.payments_outlined,
                color: Color(0xFF9CA3AF), size: 64),
            const SizedBox(height: 16),
            Text(
              _searchQuery.isNotEmpty || _selectedCategory != null
                  ? 'No expenses match filters'
                  : 'No expense records yet',
              style: const TextStyle(
                  color: Color(0xFF4B5563),
                  fontSize: 15,
                  fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            const Text(
              'Tap + to record your first expense',
              style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 13),
            ),
          ],
        ),
      );
}
