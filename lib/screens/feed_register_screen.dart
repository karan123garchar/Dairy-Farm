import 'package:flutter/material.dart';
import '../services/auth_service.dart';

class FeedRegisterScreen extends StatefulWidget {
  final Map<String, dynamic>? farm;
  final Map<String, dynamic>? animal;
  final Map<String, dynamic>? existingRecord;

  const FeedRegisterScreen({
    super.key,
    this.farm,
    this.animal,
    this.existingRecord,
  });

  @override
  State<FeedRegisterScreen> createState() => _FeedRegisterScreenState();
}

class _FeedRegisterScreenState extends State<FeedRegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _isFetchingData = true;

  // Dropdown data
  List<dynamic> _farms = [];
  List<dynamic> _animals = [];
  List<dynamic> _categories = [];

  int? _selectedFarmId;
  int? _selectedAnimalId;
  int? _selectedCategoryId;
  bool _isIndividualAnimal = false;

  // Form controllers
  final _feedNameCtrl = TextEditingController();
  final _quantityCtrl = TextEditingController();
  final _unitPriceCtrl = TextEditingController();
  final _totalCostCtrl = TextEditingController();
  final _supplierCtrl = TextEditingController();
  final _feedingDateCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  String _selectedUnit = 'kg';

  static const _commonUnits = ['kg', 'bundle', 'quintal', 'ton', 'litre'];

  static const _commonFeeds = [
    'Wheat Straw',
    'Green Grass',
    'Corn Silage',
    'Alfalfa Hay',
    'Cottonseed Cake',
    'Mustard Cake',
    'Mineral Mixture',
    'Grain Mash',
  ];

  bool get _isEditMode => widget.existingRecord != null;

  @override
  void initState() {
    super.initState();
    _loadInitialData();

    _quantityCtrl.addListener(_calculateTotalCost);
    _unitPriceCtrl.addListener(_calculateTotalCost);
  }

  @override
  void dispose() {
    _quantityCtrl.removeListener(_calculateTotalCost);
    _unitPriceCtrl.removeListener(_calculateTotalCost);
    _feedNameCtrl.dispose();
    _quantityCtrl.dispose();
    _unitPriceCtrl.dispose();
    _totalCostCtrl.dispose();
    _supplierCtrl.dispose();
    _feedingDateCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _calculateTotalCost() {
    final qty = double.tryParse(_quantityCtrl.text.trim());
    final price = double.tryParse(_unitPriceCtrl.text.trim());
    if (qty != null && price != null) {
      final total = (qty * price).toStringAsFixed(2);
      if (_totalCostCtrl.text != total) {
        _totalCostCtrl.text = total;
      }
    }
  }

  Future<void> _loadInitialData() async {
    setState(() => _isFetchingData = true);

    // Fetch farms and categories in parallel
    final results = await Future.wait([
      AuthService.getFarms(),
      AuthService.getFeedCategories(),
    ]);

    if (!mounted) return;

    final farmsResult = results[0];
    final categoriesResult = results[1];

    if (farmsResult['success'] == true && farmsResult['data'] is List) {
      _farms = farmsResult['data'];
    }

    if (categoriesResult['success'] == true &&
        categoriesResult['data'] is List) {
      _categories = categoriesResult['data'];
    }

    // Pre-select Farm
    if (widget.farm != null) {
      _selectedFarmId = widget.farm!['id'] is int
          ? widget.farm!['id'] as int
          : int.tryParse(widget.farm!['id'].toString());
    } else if (_isEditMode) {
      final rec = widget.existingRecord!;
      _selectedFarmId = rec['farm_id'] is int
          ? rec['farm_id'] as int
          : int.tryParse(rec['farm_id'].toString());
    }

    if (_selectedFarmId != null) {
      await _loadAnimals(_selectedFarmId!);
    }

    // Pre-select Animal
    if (widget.animal != null) {
      _selectedAnimalId = widget.animal!['id'] is int
          ? widget.animal!['id'] as int
          : int.tryParse(widget.animal!['id'].toString());
      _isIndividualAnimal = true;
    }

    // Fill fields for edit mode
    if (_isEditMode) {
      final rec = widget.existingRecord!;
      _feedNameCtrl.text = rec['feed_name'] ?? '';
      _quantityCtrl.text = rec['quantity']?.toString() ?? '';
      _selectedUnit = rec['unit'] ?? 'kg';
      _unitPriceCtrl.text = rec['unit_price']?.toString() ?? '';
      _totalCostCtrl.text = rec['total_cost']?.toString() ?? '';
      _supplierCtrl.text = rec['supplier'] ?? '';
      _feedingDateCtrl.text = rec['feeding_date'] ?? '';
      _notesCtrl.text = rec['notes'] ?? '';

      final catId = rec['feed_category_id'] is int
          ? rec['feed_category_id'] as int
          : int.tryParse(rec['feed_category_id']?.toString() ?? '');
      _selectedCategoryId = catId;

      final animalId = rec['animal_id'] is int
          ? rec['animal_id'] as int
          : int.tryParse(rec['animal_id']?.toString() ?? '');

      if (animalId != null) {
        _selectedAnimalId = animalId;
        _isIndividualAnimal = true;
      } else {
        _isIndividualAnimal = false;
      }
    } else {
      final now = DateTime.now();
      _feedingDateCtrl.text =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    }

    setState(() => _isFetchingData = false);
  }

  Future<void> _loadAnimals(int farmId) async {
    final result = await AuthService.getAnimals(farmId: farmId);
    if (!mounted) return;
    if (result['success'] == true && result['data'] is List) {
      setState(() {
        _animals = result['data'];
        if (_selectedAnimalId != null &&
            !_animals.any((a) => a['id'] == _selectedAnimalId)) {
          _selectedAnimalId = null;
        }
      });
    }
  }

  Future<void> _selectDate(
      BuildContext context, TextEditingController ctrl) async {
    DateTime initial = DateTime.now();
    if (ctrl.text.isNotEmpty) {
      try {
        initial = DateTime.parse(ctrl.text);
      } catch (_) {}
    }

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2035),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFFFFB300),
              onPrimary: Color(0xFF0F1E1A),
              surface: Color(0xFF1A1A2E),
              onSurface: Colors.white,
            ),
            dialogTheme: const DialogThemeData(
              backgroundColor: Color(0xFF1A1A2E),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      final formatted =
          '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      setState(() => ctrl.text = formatted);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedFarmId == null) {
      _showSnackBar('Please select a farm', isError: true);
      return;
    }
    if (_selectedCategoryId == null) {
      _showSnackBar('Please select a feed category', isError: true);
      return;
    }

    setState(() => _isLoading = true);

    Map<String, dynamic> result;

    final animalIdToSave = _isIndividualAnimal ? _selectedAnimalId : null;

    if (_isEditMode) {
      final id = widget.existingRecord!['id'] is int
          ? widget.existingRecord!['id'] as int
          : int.parse(widget.existingRecord!['id'].toString());

      result = await AuthService.updateFeed(
        id: id,
        farmId: _selectedFarmId,
        animalId: animalIdToSave,
        feedCategoryId: _selectedCategoryId,
        feedName: _feedNameCtrl.text.trim(),
        quantity: _quantityCtrl.text.trim(),
        unit: _selectedUnit,
        unitPrice: _unitPriceCtrl.text.trim().isNotEmpty
            ? _unitPriceCtrl.text.trim()
            : null,
        totalCost: _totalCostCtrl.text.trim().isNotEmpty
            ? _totalCostCtrl.text.trim()
            : null,
        supplier: _supplierCtrl.text.trim().isNotEmpty
            ? _supplierCtrl.text.trim()
            : null,
        feedingDate: _feedingDateCtrl.text.trim(),
        notes: _notesCtrl.text.trim().isNotEmpty
            ? _notesCtrl.text.trim()
            : null,
      );
    } else {
      result = await AuthService.createFeed(
        farmId: _selectedFarmId!,
        animalId: animalIdToSave,
        feedCategoryId: _selectedCategoryId!,
        feedName: _feedNameCtrl.text.trim(),
        quantity: _quantityCtrl.text.trim(),
        unit: _selectedUnit,
        unitPrice: _unitPriceCtrl.text.trim().isNotEmpty
            ? _unitPriceCtrl.text.trim()
            : null,
        totalCost: _totalCostCtrl.text.trim().isNotEmpty
            ? _totalCostCtrl.text.trim()
            : null,
        supplier: _supplierCtrl.text.trim().isNotEmpty
            ? _supplierCtrl.text.trim()
            : null,
        feedingDate: _feedingDateCtrl.text.trim(),
        notes: _notesCtrl.text.trim().isNotEmpty
            ? _notesCtrl.text.trim()
            : null,
      );
    }

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result['success'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result['message'] ?? 'Feed record saved successfully'),
          backgroundColor: const Color(0xFF43E97B),
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      Navigator.pop(context, true);
    } else {
      _showSnackBar(result['message'] ?? 'Operation failed.', isError: true);
    }
  }

  void _showSnackBar(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor:
            isError ? const Color(0xFFFC8181) : const Color(0xFF43E97B),
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = _isEditMode ? 'Edit Feed Record' : 'Add Feed Record';

    return Scaffold(
      backgroundColor: const Color(0xFF0F0F1A),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF0F0F1A),
              Color(0xFF1E170A),
              Color(0xFF131024),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Top Bar
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: Colors.white.withValues(alpha: 0.08)),
                        ),
                        child: const Icon(Icons.arrow_back_ios_new_rounded,
                            color: Colors.white70, size: 18),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _isEditMode
                                ? 'Update fodder, grain, or nutrition stock'
                                : 'Record fodder, feed stock, or cattle ration',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.45),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Content Form
              Expanded(
                child: _isFetchingData
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: Color(0xFFFFB300),
                        ),
                      )
                    : SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 8),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // ── Section 1: Allocation & Farm ──
                              _sectionHeader(
                                  'Allocation & Farm',
                                  Icons.store_rounded,
                                  const Color(0xFFFFB300)),
                              const SizedBox(height: 12),
                              _buildCard([
                                _buildDropdown<int>(
                                  label: 'Farm *',
                                  value: _selectedFarmId,
                                  icon: Icons.agriculture_rounded,
                                  items: _farms.map<DropdownMenuItem<int>>((f) {
                                    return DropdownMenuItem<int>(
                                      value: f['id'] as int,
                                      child: Text(
                                        f['name'] ?? 'Farm #${f['id']}',
                                        style: const TextStyle(
                                            color: Colors.white, fontSize: 14),
                                      ),
                                    );
                                  }).toList(),
                                  onChanged: (val) {
                                    setState(() {
                                      _selectedFarmId = val;
                                      _selectedAnimalId = null;
                                      _animals = [];
                                    });
                                    if (val != null) _loadAnimals(val);
                                  },
                                  validator: (v) =>
                                      v == null ? 'Please select a farm' : null,
                                ),
                                const SizedBox(height: 16),

                                // Radio toggle: Whole Farm Stock vs Individual Animal
                                Row(
                                  children: [
                                    Expanded(
                                      child: GestureDetector(
                                        onTap: () => setState(
                                            () => _isIndividualAnimal = false),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              vertical: 10, horizontal: 12),
                                          decoration: BoxDecoration(
                                            color: !_isIndividualAnimal
                                                ? const Color(0xFFFFB300)
                                                    .withValues(alpha: 0.15)
                                                : Colors.white
                                                    .withValues(alpha: 0.04),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            border: Border.all(
                                              color: !_isIndividualAnimal
                                                  ? const Color(0xFFFFB300)
                                                  : Colors.white
                                                      .withValues(alpha: 0.1),
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Icon(Icons.inventory_2_rounded,
                                                  color: !_isIndividualAnimal
                                                      ? const Color(0xFFFFB300)
                                                      : Colors.white54,
                                                  size: 16),
                                              const SizedBox(width: 8),
                                              Text(
                                                'Farm / Herd Stock',
                                                style: TextStyle(
                                                  color: !_isIndividualAnimal
                                                      ? Colors.white
                                                      : Colors.white60,
                                                  fontSize: 12,
                                                  fontWeight:
                                                      !_isIndividualAnimal
                                                          ? FontWeight.w700
                                                          : FontWeight.w500,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: GestureDetector(
                                        onTap: () => setState(
                                            () => _isIndividualAnimal = true),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              vertical: 10, horizontal: 12),
                                          decoration: BoxDecoration(
                                            color: _isIndividualAnimal
                                                ? const Color(0xFF38F9D7)
                                                    .withValues(alpha: 0.15)
                                                : Colors.white
                                                    .withValues(alpha: 0.04),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            border: Border.all(
                                              color: _isIndividualAnimal
                                                  ? const Color(0xFF38F9D7)
                                                  : Colors.white
                                                      .withValues(alpha: 0.1),
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Icon(Icons.cruelty_free_rounded,
                                                  color: _isIndividualAnimal
                                                      ? const Color(0xFF38F9D7)
                                                      : Colors.white54,
                                                  size: 16),
                                              const SizedBox(width: 8),
                                              Text(
                                                'Specific Animal',
                                                style: TextStyle(
                                                  color: _isIndividualAnimal
                                                      ? Colors.white
                                                      : Colors.white60,
                                                  fontSize: 12,
                                                  fontWeight:
                                                      _isIndividualAnimal
                                                          ? FontWeight.w700
                                                          : FontWeight.w500,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),

                                if (_isIndividualAnimal) ...[
                                  const SizedBox(height: 16),
                                  _buildDropdown<int>(
                                    label: 'Select Animal *',
                                    value: _selectedAnimalId,
                                    icon: Icons.cruelty_free_rounded,
                                    hint: _selectedFarmId == null
                                        ? 'Choose farm first'
                                        : (_animals.isEmpty
                                            ? 'No animals found'
                                            : 'Select animal'),
                                    items: _animals
                                        .map<DropdownMenuItem<int>>((a) {
                                      final tag = a['tag_number'] ?? '';
                                      final name = a['name'] != null &&
                                              a['name'].toString().isNotEmpty
                                          ? ' (${a['name']})'
                                          : '';
                                      return DropdownMenuItem<int>(
                                        value: a['id'] as int,
                                        child: Text(
                                          'Tag: $tag$name',
                                          style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 14),
                                        ),
                                      );
                                    }).toList(),
                                    onChanged: (val) => setState(
                                        () => _selectedAnimalId = val),
                                    validator: (v) => _isIndividualAnimal &&
                                            v == null
                                        ? 'Please select an animal'
                                        : null,
                                  ),
                                ],
                              ]),

                              const SizedBox(height: 24),

                              // ── Section 2: Feed & Category Details ──
                              _sectionHeader(
                                  'Feed & Nutrition',
                                  Icons.grass_rounded,
                                  const Color(0xFF43E97B)),
                              const SizedBox(height: 12),
                              _buildCard([
                                _buildDropdown<int>(
                                  label: 'Feed Category *',
                                  value: _selectedCategoryId,
                                  icon: Icons.category_rounded,
                                  hint: _categories.isEmpty
                                      ? 'No categories available'
                                      : 'Select feed category',
                                  items: _categories
                                      .map<DropdownMenuItem<int>>((c) {
                                    return DropdownMenuItem<int>(
                                      value: c['id'] as int,
                                      child: Text(
                                        c['name'] ?? 'Category #${c['id']}',
                                        style: const TextStyle(
                                            color: Colors.white, fontSize: 14),
                                      ),
                                    );
                                  }).toList(),
                                  onChanged: (val) => setState(
                                      () => _selectedCategoryId = val),
                                  validator: (v) => v == null
                                      ? 'Please select a category'
                                      : null,
                                ),
                                const SizedBox(height: 16),
                                _buildTextField(
                                  controller: _feedNameCtrl,
                                  label: 'Feed Name *',
                                  icon: Icons.eco_rounded,
                                  hint: 'e.g. Wheat Straw, Green Grass',
                                  validator: (v) => (v == null || v.trim().isEmpty)
                                      ? 'Feed name is required'
                                      : null,
                                ),
                                const SizedBox(height: 10),

                                // Quick suggestion chips for Feed Name
                                Text(
                                  'Common Feeds:',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.45),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: _commonFeeds.map((feed) {
                                    final isSelected =
                                        _feedNameCtrl.text.trim() == feed;
                                    return GestureDetector(
                                      onTap: () {
                                        setState(() {
                                          _feedNameCtrl.text = feed;
                                        });
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 5),
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? const Color(0xFF43E97B)
                                              : Colors.white
                                                  .withValues(alpha: 0.05),
                                          borderRadius:
                                              BorderRadius.circular(20),
                                          border: Border.all(
                                            color: isSelected
                                                ? const Color(0xFF43E97B)
                                                : Colors.white
                                                    .withValues(alpha: 0.12),
                                          ),
                                        ),
                                        child: Text(
                                          feed,
                                          style: TextStyle(
                                            color: isSelected
                                                ? const Color(0xFF0F1E1A)
                                                : Colors.white70,
                                            fontSize: 11,
                                            fontWeight: isSelected
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ]),

                              const SizedBox(height: 24),

                              // ── Section 3: Quantity & Cost ──
                              _sectionHeader(
                                  'Quantity & Cost',
                                  Icons.scale_rounded,
                                  const Color(0xFF38F9D7)),
                              const SizedBox(height: 12),
                              _buildCard([
                                Row(
                                  children: [
                                    Expanded(
                                      flex: 3,
                                      child: _buildTextField(
                                        controller: _quantityCtrl,
                                        label: 'Quantity *',
                                        icon: Icons.numbers_rounded,
                                        hint: 'e.g. 100',
                                        keyboardType: const TextInputType
                                            .numberWithOptions(decimal: true),
                                        validator: (v) =>
                                            (v == null || v.trim().isEmpty)
                                                ? 'Quantity is required'
                                                : null,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      flex: 2,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Unit',
                                            style: TextStyle(
                                              color: Colors.white
                                                  .withValues(alpha: 0.6),
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          DropdownButtonFormField<String>(
                                            key: ValueKey(_selectedUnit),
                                            initialValue: _selectedUnit,
                                            items: _commonUnits
                                                .map<DropdownMenuItem<String>>(
                                                    (u) {
                                              return DropdownMenuItem<String>(
                                                value: u,
                                                child: Text(
                                                  u,
                                                  style: const TextStyle(
                                                      color: Colors.white,
                                                      fontSize: 14),
                                                ),
                                              );
                                            }).toList(),
                                            onChanged: (val) {
                                              if (val != null) {
                                                setState(
                                                    () => _selectedUnit = val);
                                              }
                                            },
                                            dropdownColor:
                                                const Color(0xFF1A1A2E),
                                            style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 14),
                                            decoration: InputDecoration(
                                              filled: true,
                                              fillColor: Colors.white
                                                  .withValues(alpha: 0.05),
                                              border: OutlineInputBorder(
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                                borderSide: BorderSide(
                                                    color: Colors.white
                                                        .withValues(
                                                            alpha: 0.1)),
                                              ),
                                              enabledBorder: OutlineInputBorder(
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                                borderSide: BorderSide(
                                                    color: Colors.white
                                                        .withValues(
                                                            alpha: 0.1)),
                                              ),
                                              focusedBorder: OutlineInputBorder(
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                                borderSide: const BorderSide(
                                                    color: Color(0xFF38F9D7)),
                                              ),
                                              contentPadding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 12,
                                                      vertical: 12),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _buildTextField(
                                        controller: _unitPriceCtrl,
                                        label: 'Unit Price (₹)',
                                        icon: Icons.currency_rupee_rounded,
                                        hint: 'e.g. 8.00',
                                        keyboardType: const TextInputType
                                            .numberWithOptions(decimal: true),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: _buildTextField(
                                        controller: _totalCostCtrl,
                                        label: 'Total Cost (₹)',
                                        icon: Icons.receipt_long_rounded,
                                        hint: 'e.g. 800.00',
                                        keyboardType: const TextInputType
                                            .numberWithOptions(decimal: true),
                                      ),
                                    ),
                                  ],
                                ),
                              ]),

                              const SizedBox(height: 24),

                              // ── Section 4: Schedule, Supplier & Notes ──
                              _sectionHeader(
                                  'Schedule & Details',
                                  Icons.calendar_today_rounded,
                                  const Color(0xFF667EEA)),
                              const SizedBox(height: 12),
                              _buildCard([
                                _buildDateField(
                                  controller: _feedingDateCtrl,
                                  label: 'Feeding / Entry Date *',
                                  icon: Icons.event_available_rounded,
                                  validator: (v) =>
                                      (v == null || v.trim().isEmpty)
                                          ? 'Date is required'
                                          : null,
                                ),
                                const SizedBox(height: 16),
                                _buildTextField(
                                  controller: _supplierCtrl,
                                  label: 'Supplier / Source',
                                  icon: Icons.local_shipping_rounded,
                                  hint: 'e.g. ABC Fodder Supplier',
                                ),
                                const SizedBox(height: 16),
                                _buildTextField(
                                  controller: _notesCtrl,
                                  label: 'Notes / Remarks',
                                  icon: Icons.notes_rounded,
                                  hint: 'e.g. Morning ration, Farm stock',
                                  maxLines: 3,
                                ),
                              ]),

                              const SizedBox(height: 32),

                              // Submit Button
                              Container(
                                width: double.infinity,
                                height: 54,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFFFFB300),
                                      Color(0xFFF57C00),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFFFFB300)
                                          .withValues(alpha: 0.3),
                                      blurRadius: 18,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                child: ElevatedButton(
                                  onPressed: _isLoading ? null : _submit,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.transparent,
                                    shadowColor: Colors.transparent,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                  ),
                                  child: _isLoading
                                      ? const SizedBox(
                                          width: 22,
                                          height: 22,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.5,
                                            valueColor:
                                                AlwaysStoppedAnimation<Color>(
                                                    Color(0xFF0F1E1A)),
                                          ),
                                        )
                                      : Text(
                                          _isEditMode
                                              ? 'Update Feed Record'
                                              : 'Save Feed Record',
                                          style: const TextStyle(
                                            color: Color(0xFF0F1E1A),
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                ),
                              ),
                              const SizedBox(height: 32),
                            ],
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Helper Widgets ──

  Widget _sectionHeader(String title, IconData icon, Color color) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color, size: 16),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildCard(List<Widget> children) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  Widget _buildDropdown<T>({
    required String label,
    required T? value,
    required IconData icon,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
    String? hint,
    String? Function(T?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.6),
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<T>(
          key: ValueKey(value),
          initialValue: value,
          items: items,
          onChanged: onChanged,
          validator: validator,
          dropdownColor: const Color(0xFF1A1A2E),
          style: const TextStyle(color: Colors.white, fontSize: 14),
          icon: const Icon(Icons.keyboard_arrow_down_rounded,
              color: Colors.white54),
          decoration: InputDecoration(
            hintText: hint ?? 'Select',
            hintStyle:
                TextStyle(color: Colors.white.withValues(alpha: 0.3), fontSize: 13),
            prefixIcon: Icon(icon, color: const Color(0xFFFFB300), size: 18),
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.05),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
                  BorderSide(color: Colors.white.withValues(alpha: 0.1)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
                  BorderSide(color: Colors.white.withValues(alpha: 0.1)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFFFB300)),
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
        ),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? hint,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.6),
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: keyboardType,
          validator: validator,
          style: const TextStyle(color: Colors.white, fontSize: 14),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
                color: Colors.white.withValues(alpha: 0.25), fontSize: 13),
            prefixIcon: Padding(
              padding: EdgeInsets.only(bottom: maxLines > 1 ? 40 : 0),
              child: Icon(icon, color: const Color(0xFFFFB300), size: 18),
            ),
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.05),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
                  BorderSide(color: Colors.white.withValues(alpha: 0.1)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
                  BorderSide(color: Colors.white.withValues(alpha: 0.1)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFFFB300)),
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
        ),
      ],
    );
  }

  Widget _buildDateField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.6),
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          readOnly: true,
          onTap: () => _selectDate(context, controller),
          validator: validator,
          style: const TextStyle(color: Colors.white, fontSize: 13),
          decoration: InputDecoration(
            hintText: 'YYYY-MM-DD',
            hintStyle: TextStyle(
                color: Colors.white.withValues(alpha: 0.25), fontSize: 12),
            prefixIcon: Icon(icon, color: const Color(0xFF667EEA), size: 18),
            suffixIcon: const Icon(Icons.arrow_drop_down, color: Colors.white38),
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.05),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
                  BorderSide(color: Colors.white.withValues(alpha: 0.1)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
                  BorderSide(color: Colors.white.withValues(alpha: 0.1)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF667EEA)),
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          ),
        ),
      ],
    );
  }
}
