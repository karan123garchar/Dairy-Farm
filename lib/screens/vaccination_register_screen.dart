import 'package:flutter/material.dart';
import '../services/auth_service.dart';

class VaccinationRegisterScreen extends StatefulWidget {
  final Map<String, dynamic>? farm;
  final Map<String, dynamic>? existingRecord;

  const VaccinationRegisterScreen({super.key, this.farm, this.existingRecord});

  @override
  State<VaccinationRegisterScreen> createState() =>
      _VaccinationRegisterScreenState();
}

class _VaccinationRegisterScreenState extends State<VaccinationRegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _isFetchingData = true;

  // Dropdowns
  List<dynamic> _farms = [];
  List<dynamic> _animals = [];

  int? _selectedFarmId;
  int? _selectedAnimalId;

  // Controllers
  final _vaccineNameCtrl = TextEditingController();
  final _vaccinationDateCtrl = TextEditingController();
  final _nextDueDateCtrl = TextEditingController();
  final _doseCtrl = TextEditingController();
  final _batchNumberCtrl = TextEditingController();
  final _vetNameCtrl = TextEditingController();
  final _costCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  static const _commonVaccines = [
    'FMD Vaccine',
    'Brucellosis',
    'HS (Haemorrhagic Septicaemia)',
    'Blackleg (BQ)',
    'Anthrax',
    'Theileriosis',
    'Rabies',
    'Deworming',
  ];

  static const _commonDoses = ['1 ml', '2 ml', '3 ml', '5 ml', '10 ml'];

  bool get _isEditMode => widget.existingRecord != null;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  @override
  void dispose() {
    _vaccineNameCtrl.dispose();
    _vaccinationDateCtrl.dispose();
    _nextDueDateCtrl.dispose();
    _doseCtrl.dispose();
    _batchNumberCtrl.dispose();
    _vetNameCtrl.dispose();
    _costCtrl.dispose();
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

    // Pre-select farm from widget or existing record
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

    // Fill fields for edit mode
    if (_isEditMode) {
      final rec = widget.existingRecord!;
      _vaccineNameCtrl.text = rec['vaccine_name'] ?? '';
      _vaccinationDateCtrl.text = rec['vaccination_date'] ?? '';
      _nextDueDateCtrl.text = rec['next_due_date'] ?? '';
      _doseCtrl.text = rec['dose'] ?? '';
      _batchNumberCtrl.text = rec['batch_number'] ?? '';
      _vetNameCtrl.text = rec['veterinarian_name'] ?? '';
      _costCtrl.text = rec['cost']?.toString() ?? '';
      _notesCtrl.text = rec['notes'] ?? '';

      final animalId = rec['animal_id'] is int
          ? rec['animal_id'] as int
          : int.tryParse(rec['animal_id']?.toString() ?? '');
      if (_animals.any((a) => a['id'] == animalId)) {
        _selectedAnimalId = animalId;
      }
    } else {
      // Default vaccination date to today
      final now = DateTime.now();
      _vaccinationDateCtrl.text =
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
              primary: Color(0xFF38F9D7),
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
    if (_selectedAnimalId == null) {
      _showSnackBar('Please select an animal', isError: true);
      return;
    }

    setState(() => _isLoading = true);

    Map<String, dynamic> result;

    if (_isEditMode) {
      final id = widget.existingRecord!['id'] is int
          ? widget.existingRecord!['id'] as int
          : int.parse(widget.existingRecord!['id'].toString());

      result = await AuthService.updateVaccination(
        id: id,
        farmId: _selectedFarmId,
        animalId: _selectedAnimalId,
        vaccineName: _vaccineNameCtrl.text.trim(),
        vaccinationDate: _vaccinationDateCtrl.text.trim(),
        nextDueDate: _nextDueDateCtrl.text.trim().isNotEmpty
            ? _nextDueDateCtrl.text.trim()
            : null,
        dose: _doseCtrl.text.trim().isNotEmpty ? _doseCtrl.text.trim() : null,
        batchNumber: _batchNumberCtrl.text.trim().isNotEmpty
            ? _batchNumberCtrl.text.trim()
            : null,
        veterinarianName: _vetNameCtrl.text.trim().isNotEmpty
            ? _vetNameCtrl.text.trim()
            : null,
        cost: _costCtrl.text.trim().isNotEmpty ? _costCtrl.text.trim() : null,
        notes: _notesCtrl.text.trim().isNotEmpty
            ? _notesCtrl.text.trim()
            : null,
      );
    } else {
      result = await AuthService.createVaccination(
        farmId: _selectedFarmId!,
        animalId: _selectedAnimalId!,
        vaccineName: _vaccineNameCtrl.text.trim(),
        vaccinationDate: _vaccinationDateCtrl.text.trim(),
        nextDueDate: _nextDueDateCtrl.text.trim().isNotEmpty
            ? _nextDueDateCtrl.text.trim()
            : null,
        dose: _doseCtrl.text.trim().isNotEmpty ? _doseCtrl.text.trim() : null,
        batchNumber: _batchNumberCtrl.text.trim().isNotEmpty
            ? _batchNumberCtrl.text.trim()
            : null,
        veterinarianName: _vetNameCtrl.text.trim().isNotEmpty
            ? _vetNameCtrl.text.trim()
            : null,
        cost: _costCtrl.text.trim().isNotEmpty ? _costCtrl.text.trim() : null,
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
          content: Text(result['message'] ?? 'Saved successfully'),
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
    final title =
        _isEditMode ? 'Edit Vaccination' : 'Add Vaccination Record';

    return Scaffold(
      backgroundColor: const Color(0xFF0F0F1A),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF0F0F1A),
              Color(0xFF0F1A24),
              Color(0xFF140F24),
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
                                ? 'Update vaccine & schedule info'
                                : 'Record new vaccination & immunization',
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
                          color: Color(0xFF38F9D7),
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
                              // ── Section 1: Farm & Animal ──
                              _sectionHeader('Farm & Animal Info',
                                  Icons.pets_rounded, const Color(0xFF38F9D7)),
                              const SizedBox(height: 12),
                              _buildCard([
                                _buildDropdown<int>(
                                  label: 'Select Farm *',
                                  value: _selectedFarmId,
                                  icon: Icons.store_rounded,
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
                                _buildDropdown<int>(
                                  label: 'Select Animal *',
                                  value: _selectedAnimalId,
                                  icon: Icons.cruelty_free_rounded,
                                  hint: _selectedFarmId == null
                                      ? 'Choose farm first'
                                      : (_animals.isEmpty
                                          ? 'No animals found'
                                          : 'Select animal'),
                                  items:
                                      _animals.map<DropdownMenuItem<int>>((a) {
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
                                            color: Colors.white, fontSize: 14),
                                      ),
                                    );
                                  }).toList(),
                                  onChanged: (val) =>
                                      setState(() => _selectedAnimalId = val),
                                  validator: (v) => v == null
                                      ? 'Please select an animal'
                                      : null,
                                ),
                              ]),

                              const SizedBox(height: 24),

                              // ── Section 2: Vaccine Details ──
                              _sectionHeader(
                                  'Vaccine Details',
                                  Icons.vaccines_rounded,
                                  const Color(0xFF667EEA)),
                              const SizedBox(height: 12),
                              _buildCard([
                                _buildTextField(
                                  controller: _vaccineNameCtrl,
                                  label: 'Vaccine Name *',
                                  icon: Icons.medication_rounded,
                                  hint: 'e.g. FMD Vaccine, Brucellosis',
                                  validator: (v) => (v == null || v.trim().isEmpty)
                                      ? 'Vaccine name is required'
                                      : null,
                                ),
                                const SizedBox(height: 10),

                                // Quick suggestion chips for vaccine
                                Text(
                                  'Common Vaccines:',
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
                                  children: _commonVaccines.map((vax) {
                                    final isSelected =
                                        _vaccineNameCtrl.text.trim() == vax;
                                    return GestureDetector(
                                      onTap: () {
                                        setState(() {
                                          _vaccineNameCtrl.text = vax;
                                        });
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 5),
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? const Color(0xFF667EEA)
                                              : Colors.white
                                                  .withValues(alpha: 0.05),
                                          borderRadius:
                                              BorderRadius.circular(20),
                                          border: Border.all(
                                            color: isSelected
                                                ? const Color(0xFF667EEA)
                                                : Colors.white
                                                    .withValues(alpha: 0.12),
                                          ),
                                        ),
                                        child: Text(
                                          vax,
                                          style: TextStyle(
                                            color: isSelected
                                                ? Colors.white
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

                                const SizedBox(height: 16),

                                // Dose & Batch Number in a row
                                Row(
                                  children: [
                                    Expanded(
                                      child: _buildTextField(
                                        controller: _doseCtrl,
                                        label: 'Dose',
                                        icon: Icons.science_rounded,
                                        hint: 'e.g. 2 ml',
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: _buildTextField(
                                        controller: _batchNumberCtrl,
                                        label: 'Batch No.',
                                        icon: Icons.qr_code_rounded,
                                        hint: 'e.g. FMD-2026-001',
                                      ),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 8),

                                // Quick dose chips
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: _commonDoses.map((dose) {
                                    final isSelected =
                                        _doseCtrl.text.trim() == dose;
                                    return GestureDetector(
                                      onTap: () {
                                        setState(() => _doseCtrl.text = dose);
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 9, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? const Color(0xFF38F9D7)
                                                  .withValues(alpha: 0.2)
                                              : Colors.white
                                                  .withValues(alpha: 0.05),
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          border: Border.all(
                                            color: isSelected
                                                ? const Color(0xFF38F9D7)
                                                : Colors.white
                                                    .withValues(alpha: 0.1),
                                          ),
                                        ),
                                        child: Text(
                                          dose,
                                          style: TextStyle(
                                            color: isSelected
                                                ? const Color(0xFF38F9D7)
                                                : Colors.white60,
                                            fontSize: 11,
                                            fontWeight: isSelected
                                                ? FontWeight.w700
                                                : FontWeight.normal,
                                          ),
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ]),

                              const SizedBox(height: 24),

                              // ── Section 3: Dates & Schedule ──
                              _sectionHeader(
                                  'Dates & Schedule',
                                  Icons.calendar_month_rounded,
                                  const Color(0xFFED8936)),
                              const SizedBox(height: 12),
                              _buildCard([
                                Row(
                                  children: [
                                    Expanded(
                                      child: _buildDateField(
                                        controller: _vaccinationDateCtrl,
                                        label: 'Vaccination Date *',
                                        icon: Icons.event_available_rounded,
                                        validator: (v) =>
                                            (v == null || v.trim().isEmpty)
                                                ? 'Date is required'
                                                : null,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: _buildDateField(
                                        controller: _nextDueDateCtrl,
                                        label: 'Next Due Date',
                                        icon: Icons.event_repeat_rounded,
                                      ),
                                    ),
                                  ],
                                ),
                              ]),

                              const SizedBox(height: 24),

                              // ── Section 4: Vet, Cost & Notes ──
                              _sectionHeader(
                                  'Veterinarian & Details',
                                  Icons.person_pin_rounded,
                                  const Color(0xFF43E97B)),
                              const SizedBox(height: 12),
                              _buildCard([
                                _buildTextField(
                                  controller: _vetNameCtrl,
                                  label: 'Veterinarian Name',
                                  icon: Icons.medical_services_rounded,
                                  hint: 'e.g. Dr. Patel',
                                ),
                                const SizedBox(height: 16),
                                _buildTextField(
                                  controller: _costCtrl,
                                  label: 'Cost (₹)',
                                  icon: Icons.currency_rupee_rounded,
                                  hint: 'e.g. 250.00',
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                          decimal: true),
                                ),
                                const SizedBox(height: 16),
                                _buildTextField(
                                  controller: _notesCtrl,
                                  label: 'Notes / Remarks',
                                  icon: Icons.notes_rounded,
                                  hint: 'Add any specific reaction or advice...',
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
                                      Color(0xFF38F9D7),
                                      Color(0xFF43E97B),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFF38F9D7)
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
                                              ? 'Update Vaccination Record'
                                              : 'Save Vaccination Record',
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
            prefixIcon: Icon(icon, color: const Color(0xFF38F9D7), size: 18),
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
              borderSide: const BorderSide(color: Color(0xFF38F9D7)),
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
              child: Icon(icon, color: const Color(0xFF667EEA), size: 18),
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
              borderSide: const BorderSide(color: Color(0xFF667EEA)),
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
            prefixIcon: Icon(icon, color: const Color(0xFFED8936), size: 18),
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
              borderSide: const BorderSide(color: Color(0xFFED8936)),
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          ),
        ),
      ],
    );
  }
}
