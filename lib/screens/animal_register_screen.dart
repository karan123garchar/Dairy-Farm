import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import 'animal_types_breeds_screen.dart';

// ── Colors ──
const Color _green = Color(0xFF43E97B);
const Color _teal = Color(0xFF38F9D7);
const Color _purple = Color(0xFF667EEA);
const Color _orange = Color(0xFFED8936);
const Color _red = Color(0xFFE53E3E);
const Color _successGreen = Color(0xFF38A169);
const Color _errorText = Color(0xFFFC8181);

const Color _pageBg = Color(0xFF0F0F1A);
const Color _darkGreenBg = Color(0xFF0D1F0D);
const Color _tealBg = Color(0xFF0F1E1A);
const Color _panel = Color(0xFF1A1A2E);
const Color _dialogBg = Color(0xFF16213E);

// ── Shared styles ──
const TextStyle _labelStyle = TextStyle(
  color: Colors.white70,
  fontSize: 11,
  fontWeight: FontWeight.w500,
);
const TextInputType _decimalKeyboard =
    TextInputType.numberWithOptions(decimal: true);

Color _white(double alpha) => Colors.white.withValues(alpha: alpha);

class AnimalRegisterScreen extends StatefulWidget {
  final Map<String, dynamic>? preselectedFarm;

  const AnimalRegisterScreen({super.key, this.preselectedFarm});

  @override
  State<AnimalRegisterScreen> createState() => _AnimalRegisterScreenState();
}

class _AnimalRegisterScreenState extends State<AnimalRegisterScreen>
    with SingleTickerProviderStateMixin {
  // Fallbacks used when the API returns nothing.
  static const List<Map<String, Object>> _defaultAnimalTypes = [
    {'id': 1, 'name': 'Cow'},
    {'id': 2, 'name': 'Buffalo'},
    {'id': 3, 'name': 'Goat'},
    {'id': 4, 'name': 'Sheep'},
  ];
  static const List<Map<String, Object>> _defaultBreeds = [
    {'id': 1, 'animal_type_id': 1, 'name': 'Gir'},
    {'id': 2, 'animal_type_id': 1, 'name': 'Kankrej'},
    {'id': 3, 'animal_type_id': 1, 'name': 'Holstein Friesian (HF)'},
    {'id': 4, 'animal_type_id': 1, 'name': 'Jersey'},
    {'id': 5, 'animal_type_id': 2, 'name': 'Murrah'},
    {'id': 6, 'animal_type_id': 2, 'name': 'Jaffarabadi'},
    {'id': 7, 'animal_type_id': 2, 'name': 'Mehsana'},
  ];

  // Fallbacks used when loading throws.
  static const List<Map<String, Object>> _errorAnimalTypes = [
    {'id': 1, 'name': 'Cow'},
    {'id': 2, 'name': 'Buffalo'},
  ];
  static const List<Map<String, Object>> _errorBreeds = [
    {'id': 1, 'animal_type_id': 1, 'name': 'Gir'},
    {'id': 2, 'animal_type_id': 1, 'name': 'Kankrej'},
  ];

  final _formKey = GlobalKey<FormState>();

  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  // Controllers
  final _tagNumberCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _colorCtrl = TextEditingController();
  final _weightCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  // Selection states
  int? _selectedFarmId;
  String? _selectedFarmName;
  int? _selectedAnimalTypeId;
  int? _selectedBreedId;
  String _selectedGender = 'female';
  String _selectedStatus = 'active';

  DateTime? _dateOfBirth;
  DateTime? _purchaseDate;

  // Data lists
  List<dynamic> _farms = [];
  List<dynamic> _animalTypes = [];
  List<dynamic> _allBreeds = [];
  List<dynamic> _filteredBreeds = [];

  bool _isLoadingData = true;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fadeAnim =
        CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _animController.forward();

    final farm = widget.preselectedFarm;
    if (farm != null) {
      _selectedFarmId = _toInt(farm['id']);
      _selectedFarmName = farm['name']?.toString();
    }

    _loadInitialData();
  }

  @override
  void dispose() {
    _animController.dispose();
    _tagNumberCtrl.dispose();
    _nameCtrl.dispose();
    _priceCtrl.dispose();
    _colorCtrl.dispose();
    _weightCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  // ───────────────────────────────────────────────────────────────────────────
  // Helpers
  // ───────────────────────────────────────────────────────────────────────────

  /// Lenient id parsing: returns null when the value is not a number.
  static int? _toInt(dynamic value) =>
      value is int ? value : int.tryParse(value.toString());

  /// Strict id parsing: throws when the value is not a number.
  static int _parseId(dynamic value) =>
      value is int ? value : int.parse(value.toString());

  /// The API list in `res['data']`, or null if the call failed or it is empty.
  static List<dynamic>? _nonEmptyList(Map res) {
    final data = res['data'];
    return (res['success'] == true && data is List && data.isNotEmpty)
        ? data
        : null;
  }

  String _formatDate(DateTime dt) {
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }

  // ───────────────────────────────────────────────────────────────────────────
  // Data loading
  // ───────────────────────────────────────────────────────────────────────────

  Future<void> _loadInitialData() async {
    setState(() => _isLoadingData = true);

    try {
      if (_selectedFarmId == null) await _loadFarms();
      await _loadAnimalTypes();
      await _loadBreeds();
      _filterBreeds();
    } catch (_) {
      // In case of error, set fallback safe defaults
      _animalTypes = _errorAnimalTypes;
      _selectedAnimalTypeId = 1;
      _allBreeds = _errorBreeds;
      _filterBreeds();
    } finally {
      if (mounted) setState(() => _isLoadingData = false);
    }
  }

  /// Loads farms (only when none is pre-selected) and picks the first one.
  Future<void> _loadFarms() async {
    final farmRes = await AuthService.getFarms();
    if (farmRes['success'] == true && farmRes['data'] != null) {
      final data = farmRes['data'];
      if (data is List) {
        _farms = data;
      } else if (data is Map) {
        _farms = data['farms'] ?? data['data'] ?? [];
      }
      if (_farms.isNotEmpty) {
        _selectedFarmId = _toInt(_farms.first['id']);
        _selectedFarmName = _farms.first['name']?.toString();
      }
    }
  }

  /// Loads animal types and selects the first one by default.
  Future<void> _loadAnimalTypes() async {
    final typesRes = await AuthService.getAnimalTypes();
    _animalTypes = _nonEmptyList(typesRes) ?? _defaultAnimalTypes;

    if (_animalTypes.isNotEmpty) {
      _selectedAnimalTypeId = _toInt(_animalTypes.first['id']);
    }
  }

  Future<void> _loadBreeds() async {
    final breedsRes = await AuthService.getBreeds();
    _allBreeds = _nonEmptyList(breedsRes) ?? _defaultBreeds;
  }

  void _filterBreeds() {
    if (_selectedAnimalTypeId == null) {
      _filteredBreeds = _allBreeds;
    } else {
      _filteredBreeds = _allBreeds.where((b) {
        final tid = b['animal_type_id'];
        return tid != null &&
            tid.toString() == _selectedAnimalTypeId.toString();
      }).toList();
    }

    if (_filteredBreeds.isNotEmpty) {
      final currentMatch = _filteredBreeds.any(
        (b) => b['id'].toString() == _selectedBreedId.toString(),
      );
      if (!currentMatch) {
        _selectedBreedId = _toInt(_filteredBreeds.first['id']);
      }
    } else {
      _selectedBreedId = null;
    }
  }

  // ───────────────────────────────────────────────────────────────────────────
  // Actions
  // ───────────────────────────────────────────────────────────────────────────

  Future<void> _pickDate({required bool isDob}) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: isDob
          ? (_dateOfBirth ?? now.subtract(const Duration(days: 365)))
          : (_purchaseDate ?? now),
      firstDate: DateTime(2000),
      lastDate: now,
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: _green,
              onPrimary: Colors.black,
              surface: _panel,
              onSurface: Colors.white,
            ),
            dialogTheme: const DialogThemeData(
              backgroundColor: _dialogBg,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        if (isDob) {
          _dateOfBirth = picked;
        } else {
          _purchaseDate = picked;
        }
      });
    }
  }

  Future<void> _openTypesBreedsManager(int tabIndex) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AnimalTypesBreedsScreen(initialTabIndex: tabIndex),
      ),
    );
    _loadInitialData();
  }

  Future<void> _submitAnimal() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedFarmId == null) {
      _showSnackBar('Please select or specify a farm first.', isError: true);
      return;
    }

    if (_selectedAnimalTypeId == null) {
      _showSnackBar('Please select an animal type.', isError: true);
      return;
    }

    setState(() => _isSubmitting = true);

    final result = await AuthService.createAnimal(
      farmId: _selectedFarmId!,
      animalTypeId: _selectedAnimalTypeId!,
      breedId: _selectedBreedId,
      tagNumber: _tagNumberCtrl.text.trim().toUpperCase(),
      name: _nameCtrl.text.trim(),
      gender: _selectedGender,
      dateOfBirth: _dateOfBirth != null ? _formatDate(_dateOfBirth!) : null,
      purchaseDate:
          _purchaseDate != null ? _formatDate(_purchaseDate!) : null,
      purchasePrice: _priceCtrl.text.trim(),
      color: _colorCtrl.text.trim(),
      weight: _weightCtrl.text.trim(),
      status: _selectedStatus,
      notes: _notesCtrl.text.trim(),
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (result['success'] == true) {
      final createdAnimal = result['data'];
      _showSnackBar(
        result['message'] ?? 'Animal created successfully!',
        isError: false,
      );

      // Give a tiny delay for the snackbar, then pop back with the created data
      await Future.delayed(const Duration(milliseconds: 600));
      if (!mounted) return;

      Navigator.of(context).pop(createdAnimal);
    } else {
      _showSnackBar(_extractErrorMessage(result), isError: true);
    }
  }

  /// The first validation error if present, otherwise the general message.
  String _extractErrorMessage(Map result) {
    String errMsg = result['message'] ?? 'Failed to create animal.';
    final errors = result['errors'];
    if (errors is Map && errors.isNotEmpty) {
      final firstVal = errors.values.first;
      if (firstVal is List && firstVal.isNotEmpty) {
        errMsg = firstVal.first.toString();
      } else {
        errMsg = firstVal.toString();
      }
    }
    return errMsg;
  }

  void _showSnackBar(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle_outline,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(message,
                  style: const TextStyle(color: Colors.white, fontSize: 13)),
            ),
          ],
        ),
        backgroundColor: isError ? _red : _successGreen,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  // ───────────────────────────────────────────────────────────────────────────
  // Screen layout
  // ───────────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _pageBg,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_pageBg, _darkGreenBg, _tealBg],
          ),
        ),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnim,
            child: Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: _isLoadingData
                      ? const Center(
                          child: CircularProgressIndicator(
                            color: _green,
                            strokeWidth: 2.5,
                          ),
                        )
                      : _buildForm(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: _white(0.06),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _white(0.08)),
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded,
                  color: Colors.white70, size: 18),
            ),
          ),
          const SizedBox(width: 16),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Add New Animal',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Register cattle to your farm',
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFarmBanner(),
            const SizedBox(height: 20),
            ..._section('Animal Identity', _green, _identityFields()),
            ..._section('Characteristics', _teal, _characteristicsFields()),
            ..._section('Dates & Purchase', _purple, _datesFields()),
            ..._section('Notes & Remarks', _orange, _notesFields(),
                gapAfter: 28),
            _buildSubmitButton(),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  /// Section header + card + spacing below.
  List<Widget> _section(
    String title,
    Color color,
    List<Widget> children, {
    double gapAfter = 20,
  }) {
    return [
      _sectionHeader(title, color),
      const SizedBox(height: 12),
      _buildCard(children),
      SizedBox(height: gapAfter),
    ];
  }

  // ── Farm banner ──

  String get _farmTitle {
    final title = _selectedFarmName ??
        (widget.preselectedFarm != null
            ? widget.preselectedFarm!['name']
            : 'Farm');
    return title ?? 'My Farm';
  }

  Widget _buildFarmBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            _green.withValues(alpha: 0.15),
            _teal.withValues(alpha: 0.08),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _green.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _green.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.agriculture_rounded,
                color: _green, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'TARGET FARM',
                  style: TextStyle(
                    color: _green,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _farmTitle,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          if (widget.preselectedFarm == null && _farms.length > 1)
            _buildFarmSwitcher(),
        ],
      ),
    );
  }

  Widget _buildFarmSwitcher() {
    return PopupMenuButton<int>(
      icon: const Icon(Icons.swap_horiz_rounded, color: _green),
      color: _panel,
      onSelected: (id) {
        final found = _farms.firstWhere(
          (f) => f['id'].toString() == id.toString(),
          orElse: () => null,
        );
        setState(() {
          _selectedFarmId = id;
          _selectedFarmName = found?['name'];
        });
      },
      itemBuilder: (context) {
        return _farms.map((f) {
          final fid = _parseId(f['id']);
          return PopupMenuItem<int>(
            value: fid,
            child: Text(
              f['name'] ?? 'Farm #$fid',
              style: const TextStyle(color: Colors.white),
            ),
          );
        }).toList();
      },
    );
  }

  // ── Form sections ──

  List<Widget> _identityFields() {
    return [
      // Tag Number (Required)
      _buildField(
        controller: _tagNumberCtrl,
        label: 'Tag Number * (e.g. HF-001)',
        icon: Icons.qr_code_rounded,
        validator: (val) {
          if (val == null || val.trim().isEmpty) {
            return 'Tag number is required';
          }
          return null;
        },
      ),
      const SizedBox(height: 14),

      _buildField(
        controller: _nameCtrl,
        label: 'Animal Name (e.g. Gauri)',
        icon: Icons.pets_rounded,
      ),
      const SizedBox(height: 14),

      // Animal Type
      _buildDropdown(
        label: 'Animal Type *',
        icon: Icons.category_rounded,
        trailingAction: _buildManageAction(tabIndex: 0, color: _green),
        value: _selectedAnimalTypeId,
        items: _dropdownItems(_animalTypes),
        onChanged: (val) {
          setState(() {
            _selectedAnimalTypeId = val;
            _filterBreeds();
          });
        },
      ),
      const SizedBox(height: 14),

      // Breed
      _buildDropdown(
        label: 'Breed',
        icon: Icons.auto_awesome_rounded,
        trailingAction: _buildManageAction(tabIndex: 1, color: _teal),
        value: _selectedBreedId,
        items: _dropdownItems(_filteredBreeds),
        onChanged: (val) {
          setState(() => _selectedBreedId = val);
        },
      ),
    ];
  }

  List<Widget> _characteristicsFields() {
    return [
      const Text('Gender *', style: _labelStyle),
      const SizedBox(height: 8),
      Row(
        children: [
          Expanded(
            child: _buildGenderOption(
              label: 'Female (♀)',
              value: 'female',
              icon: Icons.female_rounded,
              color: const Color(0xFFFF6584),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildGenderOption(
              label: 'Male (♂)',
              value: 'male',
              icon: Icons.male_rounded,
              color: const Color(0xFF4D96FF),
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
      Row(
        children: [
          Expanded(
            child: _buildField(
              controller: _weightCtrl,
              label: 'Weight (kg)',
              icon: Icons.scale_rounded,
              keyboardType: _decimalKeyboard,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildField(
              controller: _colorCtrl,
              label: 'Color (e.g. Red)',
              icon: Icons.palette_outlined,
            ),
          ),
        ],
      ),
    ];
  }

  List<Widget> _datesFields() {
    return [
      Row(
        children: [
          Expanded(
            child: _buildDateTile(
              label: 'Date of Birth',
              date: _dateOfBirth,
              icon: Icons.cake_outlined,
              onTap: () => _pickDate(isDob: true),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildDateTile(
              label: 'Purchase Date',
              date: _purchaseDate,
              icon: Icons.calendar_today_rounded,
              onTap: () => _pickDate(isDob: false),
            ),
          ),
        ],
      ),
      const SizedBox(height: 14),

      _buildField(
        controller: _priceCtrl,
        label: 'Purchase Price (₹)',
        icon: Icons.currency_rupee_rounded,
        keyboardType: _decimalKeyboard,
      ),
      const SizedBox(height: 14),

      const Text('Status', style: _labelStyle),
      const SizedBox(height: 8),
      Row(
        children: [
          _buildStatusPill('active', 'Active', _green),
          const SizedBox(width: 8),
          _buildStatusPill('sold', 'Sold', _orange),
          const SizedBox(width: 8),
          _buildStatusPill('deceased', 'Deceased', _red),
        ],
      ),
    ];
  }

  List<Widget> _notesFields() {
    return [
      _buildField(
        controller: _notesCtrl,
        label: 'Notes (e.g. Healthy Gir cow, vaccinated)',
        icon: Icons.notes_rounded,
        maxLines: 3,
      ),
    ];
  }

  Widget _buildSubmitButton() {
    return Container(
      width: double.infinity,
      height: 54,
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [_green, _teal]),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: _green.withValues(alpha: 0.35),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _isSubmitting ? null : _submitAnimal,
          borderRadius: BorderRadius.circular(16),
          child: Center(
            child: _isSubmitting
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      color: Colors.black87,
                      strokeWidth: 2.5,
                    ),
                  )
                : const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.add_circle_outline_rounded,
                        color: _tealBg,
                        size: 22,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Register Animal',
                        style: TextStyle(
                          color: _tealBg,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  // ───────────────────────────────────────────────────────────────────────────
  // Helper widgets
  // ───────────────────────────────────────────────────────────────────────────

  Widget _sectionHeader(String title, Color color) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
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
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _white(0.04),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _white(0.07)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  /// Decoration shared by the gender options and status pills.
  BoxDecoration _selectableDecoration({
    required bool isSelected,
    required Color color,
    required double selectedAlpha,
    required double radius,
  }) {
    return BoxDecoration(
      color: isSelected ? color.withValues(alpha: selectedAlpha) : _white(0.04),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: isSelected ? color : _white(0.1),
        width: isSelected ? 1.5 : 1,
      ),
    );
  }

  Widget _buildGenderOption({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    final isSelected = _selectedGender == value;
    return GestureDetector(
      onTap: () => setState(() => _selectedGender = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: _selectableDecoration(
          isSelected: isSelected,
          color: color,
          selectedAlpha: 0.2,
          radius: 12,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: isSelected ? color : Colors.white60, size: 18),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.white60,
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusPill(String value, String label, Color color) {
    final isSelected = _selectedStatus == value;
    return GestureDetector(
      onTap: () => setState(() => _selectedStatus = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: _selectableDecoration(
          isSelected: isSelected,
          color: color,
          selectedAlpha: 0.25,
          radius: 20,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? color : Colors.white60,
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildDateTile({
    required String label,
    required DateTime? date,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: _labelStyle),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: _white(0.05),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: _white(0.1)),
            ),
            child: Row(
              children: [
                Icon(icon, color: _green, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    date != null ? _formatDate(date) : 'Select date',
                    style: TextStyle(
                      color: date != null ? Colors.white : Colors.white38,
                      fontSize: 13,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// "Manage / Add" link shown next to the type and breed dropdown labels.
  Widget _buildManageAction({required int tabIndex, required Color color}) {
    return GestureDetector(
      onTap: () => _openTypesBreedsManager(tabIndex),
      child: Row(
        children: [
          Icon(Icons.add_circle_outline_rounded, color: color, size: 13),
          const SizedBox(width: 4),
          Text(
            'Manage / Add',
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  List<DropdownMenuItem<int>> _dropdownItems(List<dynamic> list) {
    return list.map((e) {
      return DropdownMenuItem<int>(
        value: _parseId(e['id']),
        child: Text(
          e['name'] ?? 'Unknown',
          style: const TextStyle(color: Colors.white),
        ),
      );
    }).toList();
  }

  Widget _buildDropdown({
    required String label,
    required IconData icon,
    required int? value,
    required List<DropdownMenuItem<int>> items,
    required ValueChanged<int?> onChanged,
    Widget? trailingAction,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: _labelStyle),
            if (trailingAction != null) trailingAction,
          ],
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: _white(0.05),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: _white(0.1)),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<int>(
              value: value,
              isExpanded: true,
              dropdownColor: _panel,
              icon: const Icon(Icons.keyboard_arrow_down_rounded,
                  color: Colors.white60),
              hint: const Text('Select',
                  style: TextStyle(color: Colors.white38, fontSize: 13)),
              items: items,
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }

  OutlineInputBorder _outline(Color color, [double width = 1]) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(11),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: _labelStyle),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          validator: validator,
          style: const TextStyle(color: Colors.white, fontSize: 14),
          decoration: InputDecoration(
            prefixIcon: Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Icon(icon, color: _green, size: 18),
            ),
            prefixIconConstraints:
                const BoxConstraints(minWidth: 40, minHeight: 40),
            filled: true,
            fillColor: _white(0.05),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            border: _outline(_white(0.1)),
            enabledBorder: _outline(_white(0.1)),
            focusedBorder: _outline(_green, 1.5),
            errorBorder: _outline(_red),
            focusedErrorBorder: _outline(_red, 1.5),
            errorStyle: const TextStyle(color: _errorText, fontSize: 11),
          ),
        ),
      ],
    );
  }
}
