import 'package:flutter/material.dart';
import '../services/auth_service.dart';

class MilkRegisterScreen extends StatefulWidget {
  final Map<String, dynamic>? farm;
  final Map<String, dynamic>? animal;
  final Map<String, dynamic>? existingRecord;

  const MilkRegisterScreen({
    super.key,
    this.farm,
    this.animal,
    this.existingRecord,
  });

  @override
  State<MilkRegisterScreen> createState() => _MilkRegisterScreenState();
}

class _MilkRegisterScreenState extends State<MilkRegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _isFetchingData = true;

  // Farm & Animal Lists
  List<dynamic> _farms = [];
  List<dynamic> _animals = [];

  int? _selectedFarmId;
  int? _selectedAnimalId;

  // Controllers
  final _recordDateCtrl = TextEditingController();
  final _morningQtyCtrl = TextEditingController();
  final _eveningQtyCtrl = TextEditingController();
  final _fatCtrl = TextEditingController();
  final _snfCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  double _totalQuantity = 0.0;

  bool get _isEditMode => widget.existingRecord != null;

  @override
  void initState() {
    super.initState();
    _morningQtyCtrl.addListener(_updateTotal);
    _eveningQtyCtrl.addListener(_updateTotal);
    _loadInitialData();
  }

  void _updateTotal() {
    final morning = double.tryParse(_morningQtyCtrl.text.trim()) ?? 0.0;
    final evening = double.tryParse(_eveningQtyCtrl.text.trim()) ?? 0.0;
    setState(() {
      _totalQuantity = morning + evening;
    });
  }

  @override
  void dispose() {
    _morningQtyCtrl.removeListener(_updateTotal);
    _eveningQtyCtrl.removeListener(_updateTotal);
    _recordDateCtrl.dispose();
    _morningQtyCtrl.dispose();
    _eveningQtyCtrl.dispose();
    _fatCtrl.dispose();
    _snfCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    setState(() => _isFetchingData = true);

    final farmsResult = await AuthService.getFarms();
    if (!mounted) return;

    if (farmsResult['success'] == true && farmsResult['data'] is List) {
      _farms = farmsResult['data'];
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
          : int.tryParse(rec['farm_id']?.toString() ?? '');
    } else if (_farms.isNotEmpty) {
      _selectedFarmId = _farms.first['id'] is int
          ? _farms.first['id'] as int
          : int.tryParse(_farms.first['id'].toString());
    }

    // Load animals for the farm
    if (_selectedFarmId != null) {
      await _loadAnimals(_selectedFarmId!);
    }

    // Pre-select Animal
    if (widget.animal != null) {
      final aId = widget.animal!['id'] is int
          ? widget.animal!['id'] as int
          : int.tryParse(widget.animal!['id'].toString());
      if (_animals.any((a) => a['id'] == aId)) {
        _selectedAnimalId = aId;
      }
    }

    // Populate fields if in Edit Mode
    if (_isEditMode) {
      final rec = widget.existingRecord!;
      _recordDateCtrl.text = rec['record_date']?.toString() ?? '';
      _morningQtyCtrl.text = rec['morning_quantity']?.toString() ?? '';
      _eveningQtyCtrl.text = rec['evening_quantity']?.toString() ?? '';
      _fatCtrl.text = rec['fat_percentage']?.toString() ?? '';
      _snfCtrl.text = rec['snf_percentage']?.toString() ?? '';
      _notesCtrl.text = rec['notes']?.toString() ?? '';

      final aId = rec['animal_id'] is int
          ? rec['animal_id'] as int
          : int.tryParse(rec['animal_id']?.toString() ?? '');
      if (_animals.any((a) => a['id'] == aId)) {
        _selectedAnimalId = aId;
      }
    } else {
      final now = DateTime.now();
      _recordDateCtrl.text =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    }

    _updateTotal();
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

  Future<void> _selectDate(BuildContext context) async {
    DateTime initial = DateTime.now();
    if (_recordDateCtrl.text.isNotEmpty) {
      try {
        initial = DateTime.parse(_recordDateCtrl.text);
      } catch (_) {}
    }

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 30)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFF00C6FF),
              onPrimary: Colors.white,
              surface: Color(0xFF1A1A2E),
              onSurface: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _recordDateCtrl.text =
            '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      });
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedFarmId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a farm.'),
          backgroundColor: Color(0xFFFC8181),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    if (_selectedAnimalId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select an animal.'),
          backgroundColor: Color(0xFFFC8181),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    final morning = double.parse(_morningQtyCtrl.text.trim());
    final evening = double.parse(_eveningQtyCtrl.text.trim());
    final fat = _fatCtrl.text.trim().isNotEmpty
        ? double.tryParse(_fatCtrl.text.trim())
        : null;
    final snf = _snfCtrl.text.trim().isNotEmpty
        ? double.tryParse(_snfCtrl.text.trim())
        : null;
    final notes = _notesCtrl.text.trim().isNotEmpty ? _notesCtrl.text.trim() : null;

    Map<String, dynamic> result;

    if (_isEditMode) {
      final recId = widget.existingRecord!['id'] is int
          ? widget.existingRecord!['id'] as int
          : int.parse(widget.existingRecord!['id'].toString());

      result = await AuthService.updateMilkRecord(
        id: recId,
        farmId: _selectedFarmId,
        animalId: _selectedAnimalId,
        recordDate: _recordDateCtrl.text.trim(),
        morningQuantity: morning,
        eveningQuantity: evening,
        fatPercentage: fat,
        snfPercentage: snf,
        notes: notes,
      );
    } else {
      result = await AuthService.createMilkRecord(
        farmId: _selectedFarmId!,
        animalId: _selectedAnimalId!,
        recordDate: _recordDateCtrl.text.trim(),
        morningQuantity: morning,
        eveningQuantity: evening,
        fatPercentage: fat,
        snfPercentage: snf,
        notes: notes,
      );
    }

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result['success'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result['message'] ??
                (_isEditMode
                    ? 'Milk record updated successfully!'
                    : 'Milk record logged successfully!'),
          ),
          backgroundColor: const Color(0xFF00C6FF),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      Navigator.of(context).pop(true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result['message'] ?? 'Failed to save milk record.'),
          backgroundColor: const Color(0xFFFC8181),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F1A),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          _isEditMode ? 'Edit Milk Record' : 'Log Milk Production',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: _isFetchingData
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF00C6FF)),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Summary Banner
                    _buildSummaryCard(),
                    const SizedBox(height: 24),

                    // Farm Selection
                    _buildLabel('Farm *'),
                    _buildFarmDropdown(),
                    const SizedBox(height: 16),

                    // Animal Selection
                    _buildLabel('Animal *'),
                    _buildAnimalDropdown(),
                    const SizedBox(height: 16),

                    // Date Picker
                    _buildLabel('Record Date *'),
                    _buildDateField(),
                    const SizedBox(height: 20),

                    // Morning & Evening Quantities
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabel('Morning (L) *'),
                              _buildQuantityField(
                                controller: _morningQtyCtrl,
                                icon: Icons.wb_sunny_rounded,
                                iconColor: const Color(0xFFFFA726),
                                hint: 'e.g. 8.5',
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabel('Evening (L) *'),
                              _buildQuantityField(
                                controller: _eveningQtyCtrl,
                                icon: Icons.nights_stay_rounded,
                                iconColor: const Color(0xFF7E57C2),
                                hint: 'e.g. 7.5',
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Quality Parameters: Fat & SNF
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabel('Fat % (Optional)'),
                              _buildNumberField(
                                controller: _fatCtrl,
                                icon: Icons.water_drop_rounded,
                                iconColor: const Color(0xFF00C6FF),
                                hint: 'e.g. 4.2',
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabel('SNF % (Optional)'),
                              _buildNumberField(
                                controller: _snfCtrl,
                                icon: Icons.biotech_rounded,
                                iconColor: const Color(0xFF00E676),
                                hint: 'e.g. 8.5',
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Notes
                    _buildLabel('Notes / Remarks'),
                    _buildNotesField(),
                    const SizedBox(height: 32),

                    // Submit Button
                    _buildSubmitButton(),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildSummaryCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0072FF), Color(0xFF00C6FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00C6FF).withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Total Daily Yield',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    _totalQuantity.toStringAsFixed(2),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Text(
                    'Liters',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.local_drink_rounded,
              color: Colors.white,
              size: 32,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          color: Color(0xFFCCCCCC),
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildFarmDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A2E),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: _selectedFarmId,
          isExpanded: true,
          dropdownColor: const Color(0xFF1A1A2E),
          icon: const Icon(Icons.arrow_drop_down, color: Color(0xFF00C6FF)),
          hint: const Text('Select Farm',
              style: TextStyle(color: Colors.white38, fontSize: 14)),
          items: _farms.map<DropdownMenuItem<int>>((farm) {
            final id = farm['id'] is int
                ? farm['id'] as int
                : int.parse(farm['id'].toString());
            return DropdownMenuItem<int>(
              value: id,
              child: Text(
                farm['name'] ?? 'Farm #$id',
                style: const TextStyle(color: Colors.white, fontSize: 14),
              ),
            );
          }).toList(),
          onChanged: (val) {
            if (val == null) return;
            setState(() {
              _selectedFarmId = val;
              _selectedAnimalId = null;
            });
            _loadAnimals(val);
          },
        ),
      ),
    );
  }

  Widget _buildAnimalDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A2E),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: _selectedAnimalId,
          isExpanded: true,
          dropdownColor: const Color(0xFF1A1A2E),
          icon: const Icon(Icons.arrow_drop_down, color: Color(0xFF00C6FF)),
          hint: Text(
            _animals.isEmpty
                ? 'No animals found for this farm'
                : 'Select Animal',
            style: const TextStyle(color: Colors.white38, fontSize: 14),
          ),
          items: _animals.map<DropdownMenuItem<int>>((animal) {
            final id = animal['id'] is int
                ? animal['id'] as int
                : int.parse(animal['id'].toString());
            final tag = animal['tag_number'] ?? animal['id'].toString();
            final name = animal['name'] != null && animal['name'].toString().isNotEmpty
                ? ' (${animal['name']})'
                : '';
            final breed = animal['breed']?['name'] != null
                ? ' - ${animal['breed']['name']}'
                : '';

            return DropdownMenuItem<int>(
              value: id,
              child: Text(
                'Tag: $tag$name$breed',
                style: const TextStyle(color: Colors.white, fontSize: 14),
              ),
            );
          }).toList(),
          onChanged: _animals.isEmpty
              ? null
              : (val) {
                  setState(() => _selectedAnimalId = val);
                },
        ),
      ),
    );
  }

  Widget _buildDateField() {
    return GestureDetector(
      onTap: () => _selectDate(context),
      child: AbsorbPointer(
        child: TextFormField(
          controller: _recordDateCtrl,
          style: const TextStyle(color: Colors.white, fontSize: 14),
          validator: (v) =>
              (v == null || v.trim().isEmpty) ? 'Date is required' : null,
          decoration: InputDecoration(
            filled: true,
            fillColor: const Color(0xFF1A1A2E),
            hintText: 'YYYY-MM-DD',
            hintStyle: const TextStyle(color: Colors.white38, fontSize: 14),
            prefixIcon: const Icon(Icons.calendar_today_rounded,
                color: Color(0xFF00C6FF), size: 18),
            suffixIcon: const Icon(Icons.arrow_drop_down, color: Colors.white38),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFF00C6FF)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuantityField({
    required TextEditingController controller,
    required IconData icon,
    required Color iconColor,
    required String hint,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: const TextStyle(color: Colors.white, fontSize: 14),
      validator: (v) {
        if (v == null || v.trim().isEmpty) return 'Required';
        final numVal = double.tryParse(v.trim());
        if (numVal == null || numVal < 0) return 'Invalid';
        return null;
      },
      decoration: InputDecoration(
        filled: true,
        fillColor: const Color(0xFF1A1A2E),
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white38, fontSize: 14),
        prefixIcon: Icon(icon, color: iconColor, size: 18),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF00C6FF)),
        ),
      ),
    );
  }

  Widget _buildNumberField({
    required TextEditingController controller,
    required IconData icon,
    required Color iconColor,
    required String hint,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: const TextStyle(color: Colors.white, fontSize: 14),
      validator: (v) {
        if (v != null && v.trim().isNotEmpty) {
          final numVal = double.tryParse(v.trim());
          if (numVal == null || numVal < 0 || numVal > 100) {
            return '0-100%';
          }
        }
        return null;
      },
      decoration: InputDecoration(
        filled: true,
        fillColor: const Color(0xFF1A1A2E),
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white38, fontSize: 14),
        prefixIcon: Icon(icon, color: iconColor, size: 18),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF00C6FF)),
        ),
      ),
    );
  }

  Widget _buildNotesField() {
    return TextFormField(
      controller: _notesCtrl,
      maxLines: 3,
      style: const TextStyle(color: Colors.white, fontSize: 14),
      decoration: InputDecoration(
        filled: true,
        fillColor: const Color(0xFF1A1A2E),
        hintText: 'e.g. Good milk production, clean hygiene maintained',
        hintStyle: const TextStyle(color: Colors.white38, fontSize: 14),
        prefixIcon: const Padding(
          padding: EdgeInsets.only(bottom: 40),
          child: Icon(Icons.notes_rounded, color: Colors.white38, size: 18),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF00C6FF)),
        ),
      ),
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _submit,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF00C6FF),
          foregroundColor: const Color(0xFF0F0F1A),
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: _isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Color(0xFF0F0F1A),
                ),
              )
            : Text(
                _isEditMode ? 'Update Milk Record' : 'Save Milk Record',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.3,
                ),
              ),
      ),
    );
  }
}
