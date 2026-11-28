import 'package:flutter/material.dart';
import '../services/auth_service.dart';

class HealthRegisterScreen extends StatefulWidget {
  final Map<String, dynamic>? farm;
  final Map<String, dynamic>? existingRecord;

  const HealthRegisterScreen({super.key, this.farm, this.existingRecord});

  @override
  State<HealthRegisterScreen> createState() => _HealthRegisterScreenState();
}

class _HealthRegisterScreenState extends State<HealthRegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _isFetchingData = true;

  // Dropdowns
  List<dynamic> _farms = [];
  List<dynamic> _animals = [];

  int? _selectedFarmId;
  int? _selectedAnimalId;

  // Controllers
  final _checkupDateCtrl = TextEditingController();
  final _symptomsCtrl = TextEditingController();
  final _diagnosisCtrl = TextEditingController();
  final _treatmentCtrl = TextEditingController();
  final _medicineCtrl = TextEditingController();
  final _vetNameCtrl = TextEditingController();
  final _nextCheckupDateCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  String _healthStatus = 'healthy';

  static const _statusOptions = [
    {'value': 'healthy', 'label': 'Healthy', 'color': Color(0xFF43E97B)},
    {'value': 'sick', 'label': 'Sick', 'color': Color(0xFFFC8181)},
    {'value': 'under_treatment', 'label': 'Under Treatment', 'color': Color(0xFFED8936)},
    {'value': 'critical', 'label': 'Critical', 'color': Color(0xFFE53E3E)},
  ];

  bool get _isEditMode => widget.existingRecord != null;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  @override
  void dispose() {
    _checkupDateCtrl.dispose();
    _symptomsCtrl.dispose();
    _diagnosisCtrl.dispose();
    _treatmentCtrl.dispose();
    _medicineCtrl.dispose();
    _vetNameCtrl.dispose();
    _nextCheckupDateCtrl.dispose();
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
      _healthStatus = rec['health_status'] ?? 'healthy';
      _checkupDateCtrl.text = rec['checkup_date'] ?? '';
      _symptomsCtrl.text = rec['symptoms'] ?? '';
      _diagnosisCtrl.text = rec['diagnosis'] ?? '';
      _treatmentCtrl.text = rec['treatment'] ?? '';
      _medicineCtrl.text = rec['medicine'] ?? '';
      _vetNameCtrl.text = rec['veterinarian_name'] ?? '';
      _nextCheckupDateCtrl.text = rec['next_checkup_date'] ?? '';
      _notesCtrl.text = rec['notes'] ?? '';

      final animalId = rec['animal_id'] is int
          ? rec['animal_id'] as int
          : int.tryParse(rec['animal_id']?.toString() ?? '');
      if (_animals.any((a) => a['id'] == animalId)) {
        _selectedAnimalId = animalId;
      }
    }

    setState(() => _isFetchingData = false);
  }

  Future<void> _loadAnimals(int farmId) async {
    final result = await AuthService.getAnimals(farmId: farmId);
    if (!mounted) return;
    if (result['success'] == true && result['data'] is List) {
      setState(() {
        _animals = result['data'];
        _selectedAnimalId = null;
      });
    }
  }

  Future<void> _pickDate(TextEditingController controller) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (ctx, child) => Theme(
        data: ThemeData.dark().copyWith(
          colorScheme: const ColorScheme.dark(
            primary: Color(0xFF43E97B),
            surface: Color(0xFF1A1A2E),
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      controller.text =
          '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedFarmId == null) {
      _showSnack('Please select a farm.', false);
      return;
    }
    if (_selectedAnimalId == null) {
      _showSnack('Please select an animal.', false);
      return;
    }

    setState(() => _isLoading = true);

    Map<String, dynamic> result;

    if (_isEditMode) {
      result = await AuthService.updateHealthRecord(
        id: widget.existingRecord!['id'] as int,
        checkupDate: _checkupDateCtrl.text.trim(),
        healthStatus: _healthStatus,
        symptoms: _symptomsCtrl.text.trim().isNotEmpty ? _symptomsCtrl.text.trim() : null,
        diagnosis: _diagnosisCtrl.text.trim().isNotEmpty ? _diagnosisCtrl.text.trim() : null,
        treatment: _treatmentCtrl.text.trim().isNotEmpty ? _treatmentCtrl.text.trim() : null,
        medicine: _medicineCtrl.text.trim().isNotEmpty ? _medicineCtrl.text.trim() : null,
        veterinarianName: _vetNameCtrl.text.trim().isNotEmpty ? _vetNameCtrl.text.trim() : null,
        nextCheckupDate: _nextCheckupDateCtrl.text.trim().isNotEmpty ? _nextCheckupDateCtrl.text.trim() : null,
        notes: _notesCtrl.text.trim().isNotEmpty ? _notesCtrl.text.trim() : null,
      );
    } else {
      result = await AuthService.createHealthRecord(
        farmId: _selectedFarmId!,
        animalId: _selectedAnimalId!,
        checkupDate: _checkupDateCtrl.text.trim(),
        healthStatus: _healthStatus,
        symptoms: _symptomsCtrl.text.trim().isNotEmpty ? _symptomsCtrl.text.trim() : null,
        diagnosis: _diagnosisCtrl.text.trim().isNotEmpty ? _diagnosisCtrl.text.trim() : null,
        treatment: _treatmentCtrl.text.trim().isNotEmpty ? _treatmentCtrl.text.trim() : null,
        medicine: _medicineCtrl.text.trim().isNotEmpty ? _medicineCtrl.text.trim() : null,
        veterinarianName: _vetNameCtrl.text.trim().isNotEmpty ? _vetNameCtrl.text.trim() : null,
        nextCheckupDate: _nextCheckupDateCtrl.text.trim().isNotEmpty ? _nextCheckupDateCtrl.text.trim() : null,
        notes: _notesCtrl.text.trim().isNotEmpty ? _notesCtrl.text.trim() : null,
      );
    }

    if (!mounted) return;
    setState(() => _isLoading = false);

    _showSnack(result['message'] ?? '', result['success'] == true);

    if (result['success'] == true) {
      await Future.delayed(const Duration(milliseconds: 800));
      if (mounted) Navigator.pop(context);
    }
  }

  void _showSnack(String msg, bool success) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: success ? const Color(0xFF43E97B) : const Color(0xFFFC8181),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F1A),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0F0F1A), Color(0xFF1A1A2E), Color(0xFF16213E)],
          ),
        ),
        child: SafeArea(
          child: _isFetchingData
              ? const Center(
                  child: CircularProgressIndicator(color: Color(0xFF43E97B)))
              : Column(
                  children: [
                    // App Bar
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: () => Navigator.pop(context),
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.06),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.08)),
                              ),
                              child: const Icon(Icons.arrow_back_ios_new_rounded,
                                  color: Colors.white, size: 18),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Text(
                            _isEditMode ? 'Edit Health Record' : 'Add Health Record',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Form
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Farm Dropdown
                              if (!_isEditMode) ...[
                                _sectionLabel('Farm'),
                                _buildDropdown(
                                  hint: 'Select Farm',
                                  value: _selectedFarmId,
                                  items: _farms.map((f) {
                                    final id = f['id'] is int
                                        ? f['id'] as int
                                        : int.tryParse(f['id'].toString())!;
                                    return DropdownMenuItem<int>(
                                      value: id,
                                      child: Text(f['name'] ?? ''),
                                    );
                                  }).toList(),
                                  onChanged: (v) async {
                                    setState(() => _selectedFarmId = v);
                                    if (v != null) await _loadAnimals(v);
                                  },
                                ),
                                const SizedBox(height: 16),

                                // Animal Dropdown
                                _sectionLabel('Animal'),
                                _buildDropdown(
                                  hint: 'Select Animal',
                                  value: _selectedAnimalId,
                                  items: _animals.map((a) {
                                    final id = a['id'] is int
                                        ? a['id'] as int
                                        : int.tryParse(a['id'].toString())!;
                                    final label = a['name'] != null
                                        ? '${a['name']} (${a['tag_number']})'
                                        : a['tag_number'] ?? 'Unknown';
                                    return DropdownMenuItem<int>(
                                      value: id,
                                      child: Text(label),
                                    );
                                  }).toList(),
                                  onChanged: (v) => setState(() => _selectedAnimalId = v),
                                ),
                                const SizedBox(height: 16),
                              ],

                              // Checkup Date
                              _sectionLabel('Checkup Date *'),
                              _buildDateField(
                                controller: _checkupDateCtrl,
                                hint: 'YYYY-MM-DD',
                                validator: (v) =>
                                    v == null || v.isEmpty ? 'Required' : null,
                              ),
                              const SizedBox(height: 16),

                              // Health Status
                              _sectionLabel('Health Status *'),
                              _buildStatusSelector(),
                              const SizedBox(height: 16),

                              // Vet Name
                              _sectionLabel('Veterinarian Name'),
                              _buildField(
                                controller: _vetNameCtrl,
                                hint: 'e.g. Dr. Patel',
                                icon: Icons.person_rounded,
                              ),
                              const SizedBox(height: 16),

                              // Diagnosis
                              _sectionLabel('Diagnosis'),
                              _buildField(
                                controller: _diagnosisCtrl,
                                hint: 'e.g. Normal health',
                                icon: Icons.biotech_rounded,
                                maxLines: 2,
                              ),
                              const SizedBox(height: 16),

                              // Symptoms
                              _sectionLabel('Symptoms'),
                              _buildField(
                                controller: _symptomsCtrl,
                                hint: 'Describe symptoms if any',
                                icon: Icons.sick_rounded,
                                maxLines: 2,
                              ),
                              const SizedBox(height: 16),

                              // Treatment
                              _sectionLabel('Treatment'),
                              _buildField(
                                controller: _treatmentCtrl,
                                hint: 'Treatment details',
                                icon: Icons.healing_rounded,
                                maxLines: 2,
                              ),
                              const SizedBox(height: 16),

                              // Medicine
                              _sectionLabel('Medicine'),
                              _buildField(
                                controller: _medicineCtrl,
                                hint: 'Medicine prescribed',
                                icon: Icons.medication_rounded,
                              ),
                              const SizedBox(height: 16),

                              // Next Checkup Date
                              _sectionLabel('Next Checkup Date'),
                              _buildDateField(
                                controller: _nextCheckupDateCtrl,
                                hint: 'YYYY-MM-DD',
                              ),
                              const SizedBox(height: 16),

                              // Notes
                              _sectionLabel('Notes'),
                              _buildField(
                                controller: _notesCtrl,
                                hint: 'Additional notes...',
                                icon: Icons.notes_rounded,
                                maxLines: 3,
                              ),
                              const SizedBox(height: 28),

                              // Submit Button
                              GestureDetector(
                                onTap: _isLoading ? null : _submit,
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                  decoration: BoxDecoration(
                                    gradient: _isLoading
                                        ? null
                                        : const LinearGradient(
                                            colors: [
                                              Color(0xFF43E97B),
                                              Color(0xFF38F9D7)
                                            ],
                                          ),
                                    color: _isLoading
                                        ? Colors.white.withValues(alpha: 0.1)
                                        : null,
                                    borderRadius: BorderRadius.circular(16),
                                    boxShadow: _isLoading
                                        ? []
                                        : [
                                            BoxShadow(
                                              color: const Color(0xFF43E97B)
                                                  .withValues(alpha: 0.3),
                                              blurRadius: 20,
                                              offset: const Offset(0, 8),
                                            ),
                                          ],
                                  ),
                                  child: Center(
                                    child: _isLoading
                                        ? const SizedBox(
                                            width: 22,
                                            height: 22,
                                            child: CircularProgressIndicator(
                                              color: Colors.white,
                                              strokeWidth: 2,
                                            ),
                                          )
                                        : Text(
                                            _isEditMode
                                                ? 'Update Record'
                                                : 'Save Health Record',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 16,
                                              fontWeight: FontWeight.w700,
                                            ),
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

  Widget _sectionLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        label,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.7),
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        style: const TextStyle(color: Colors.white, fontSize: 14),
        validator: validator,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(
              color: Colors.white.withValues(alpha: 0.3), fontSize: 13),
          prefixIcon: Padding(
            padding: const EdgeInsets.only(left: 12, right: 8),
            child: Icon(icon,
                color: Colors.white.withValues(alpha: 0.35), size: 18),
          ),
          prefixIconConstraints:
              const BoxConstraints(minWidth: 0, minHeight: 0),
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
    );
  }

  Widget _buildDateField({
    required TextEditingController controller,
    required String hint,
    String? Function(String?)? validator,
  }) {
    return GestureDetector(
      onTap: () => _pickDate(controller),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: TextFormField(
          controller: controller,
          readOnly: true,
          style: const TextStyle(color: Colors.white, fontSize: 14),
          validator: validator,
          onTap: () => _pickDate(controller),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
                color: Colors.white.withValues(alpha: 0.3), fontSize: 13),
            prefixIcon: Padding(
              padding: const EdgeInsets.only(left: 12, right: 8),
              child: Icon(Icons.calendar_today_rounded,
                  color: Colors.white.withValues(alpha: 0.35), size: 18),
            ),
            prefixIconConstraints:
                const BoxConstraints(minWidth: 0, minHeight: 0),
            border: InputBorder.none,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
        ),
      ),
    );
  }

  Widget _buildDropdown({
    required String hint,
    required int? value,
    required List<DropdownMenuItem<int>> items,
    required void Function(int?)? onChanged,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: value,
          hint: Text(hint,
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.3), fontSize: 13)),
          dropdownColor: const Color(0xFF1A1A2E),
          style: const TextStyle(color: Colors.white, fontSize: 14),
          isExpanded: true,
          icon: Icon(Icons.keyboard_arrow_down_rounded,
              color: Colors.white.withValues(alpha: 0.4)),
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildStatusSelector() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _statusOptions.map((opt) {
        final val = opt['value'] as String;
        final label = opt['label'] as String;
        final color = opt['color'] as Color;
        final isSelected = _healthStatus == val;

        return GestureDetector(
          onTap: () => setState(() => _healthStatus = val),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected ? color.withValues(alpha: 0.2) : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected ? color : Colors.white.withValues(alpha: 0.15),
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isSelected)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Icon(Icons.check_circle_rounded,
                        color: color, size: 14),
                  ),
                Text(
                  label,
                  style: TextStyle(
                    color: isSelected ? color : Colors.white.withValues(alpha: 0.5),
                    fontSize: 13,
                    fontWeight:
                        isSelected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}
