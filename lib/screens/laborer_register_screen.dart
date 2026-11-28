import 'package:flutter/material.dart';
import '../services/auth_service.dart';

class LaborerRegisterScreen extends StatefulWidget {
  final Map<String, dynamic>? farm;
  final Map<String, dynamic>? existingLaborer;

  const LaborerRegisterScreen({
    super.key,
    this.farm,
    this.existingLaborer,
  });

  @override
  State<LaborerRegisterScreen> createState() => _LaborerRegisterScreenState();
}

class _LaborerRegisterScreenState extends State<LaborerRegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _isFetchingFarms = true;

  List<dynamic> _farms = [];
  int? _selectedFarmId;

  // Controllers
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _joiningDateCtrl = TextEditingController();
  final _dailyWageCtrl = TextEditingController();
  final _monthlySalaryCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  String _gender = 'male';
  String _employmentType = 'full_time';
  String _status = 'active';

  static const _employmentTypes = [
    {'value': 'full_time', 'label': 'Full Time'},
    {'value': 'part_time', 'label': 'Part Time'},
    {'value': 'daily_wages', 'label': 'Daily Wages'},
    {'value': 'contract', 'label': 'Contract'},
  ];

  static const _genders = [
    {'value': 'male', 'label': 'Male'},
    {'value': 'female', 'label': 'Female'},
    {'value': 'other', 'label': 'Other'},
  ];

  bool get _isEditMode => widget.existingLaborer != null;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _joiningDateCtrl.dispose();
    _dailyWageCtrl.dispose();
    _monthlySalaryCtrl.dispose();
    _addressCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    setState(() => _isFetchingFarms = true);

    final farmsResult = await AuthService.getFarms();
    if (!mounted) return;

    if (farmsResult['success'] == true && farmsResult['data'] is List) {
      _farms = farmsResult['data'];
    }

    if (widget.farm != null) {
      _selectedFarmId = widget.farm!['id'] is int
          ? widget.farm!['id'] as int
          : int.tryParse(widget.farm!['id'].toString());
    } else if (_isEditMode) {
      final l = widget.existingLaborer!;
      _selectedFarmId = l['farm_id'] is int
          ? l['farm_id'] as int
          : int.tryParse(l['farm_id']?.toString() ?? '');
    } else if (_farms.isNotEmpty) {
      _selectedFarmId = _farms.first['id'] is int
          ? _farms.first['id'] as int
          : int.tryParse(_farms.first['id'].toString());
    }

    if (_isEditMode) {
      final l = widget.existingLaborer!;
      _nameCtrl.text = l['name']?.toString() ?? '';
      _phoneCtrl.text = l['phone']?.toString() ?? '';
      _emailCtrl.text = l['email']?.toString() ?? '';
      _joiningDateCtrl.text = l['joining_date']?.toString() ?? '';
      _dailyWageCtrl.text = l['daily_wage']?.toString() ?? '';
      _monthlySalaryCtrl.text = l['monthly_salary']?.toString() ?? '';
      _addressCtrl.text = l['address']?.toString() ?? '';
      _notesCtrl.text = l['notes']?.toString() ?? '';

      _gender = l['gender']?.toString().toLowerCase() ?? 'male';
      _employmentType = l['employment_type']?.toString().toLowerCase() ?? 'full_time';
      _status = l['status']?.toString().toLowerCase() ?? 'active';
    } else {
      final now = DateTime.now();
      _joiningDateCtrl.text =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    }

    setState(() => _isFetchingFarms = false);
  }

  Future<void> _selectJoiningDate() async {
    DateTime initial = DateTime.now();
    if (_joiningDateCtrl.text.isNotEmpty) {
      try {
        initial = DateTime.parse(_joiningDateCtrl.text);
      } catch (_) {}
    }

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFFFFA726),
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
        _joiningDateCtrl.text =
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

    setState(() => _isLoading = true);

    final dailyWage = _dailyWageCtrl.text.trim().isNotEmpty
        ? double.tryParse(_dailyWageCtrl.text.trim())
        : null;
    final monthlySalary = _monthlySalaryCtrl.text.trim().isNotEmpty
        ? double.tryParse(_monthlySalaryCtrl.text.trim())
        : null;

    Map<String, dynamic> result;

    if (_isEditMode) {
      final laborerId = widget.existingLaborer!['id'] is int
          ? widget.existingLaborer!['id'] as int
          : int.parse(widget.existingLaborer!['id'].toString());

      result = await AuthService.updateLaborer(
        id: laborerId,
        farmId: _selectedFarmId,
        name: _nameCtrl.text.trim(),
        phone: _phoneCtrl.text.trim().isNotEmpty ? _phoneCtrl.text.trim() : null,
        email: _emailCtrl.text.trim().isNotEmpty ? _emailCtrl.text.trim() : null,
        gender: _gender,
        joiningDate: _joiningDateCtrl.text.trim().isNotEmpty
            ? _joiningDateCtrl.text.trim()
            : null,
        employmentType: _employmentType,
        dailyWage: dailyWage,
        monthlySalary: monthlySalary,
        address: _addressCtrl.text.trim().isNotEmpty ? _addressCtrl.text.trim() : null,
        status: _status,
        notes: _notesCtrl.text.trim().isNotEmpty ? _notesCtrl.text.trim() : null,
      );
    } else {
      result = await AuthService.createLaborer(
        farmId: _selectedFarmId!,
        name: _nameCtrl.text.trim(),
        phone: _phoneCtrl.text.trim().isNotEmpty ? _phoneCtrl.text.trim() : null,
        email: _emailCtrl.text.trim().isNotEmpty ? _emailCtrl.text.trim() : null,
        gender: _gender,
        joiningDate: _joiningDateCtrl.text.trim().isNotEmpty
            ? _joiningDateCtrl.text.trim()
            : null,
        employmentType: _employmentType,
        dailyWage: dailyWage,
        monthlySalary: monthlySalary,
        address: _addressCtrl.text.trim().isNotEmpty ? _addressCtrl.text.trim() : null,
        status: _status,
        notes: _notesCtrl.text.trim().isNotEmpty ? _notesCtrl.text.trim() : null,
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
                    ? 'Laborer updated successfully!'
                    : 'Laborer registered successfully!'),
          ),
          backgroundColor: const Color(0xFF43E97B),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      Navigator.of(context).pop(true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result['message'] ?? 'Failed to save laborer.'),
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
          _isEditMode ? 'Edit Laborer' : 'Register New Laborer',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: _isFetchingFarms
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFFFFA726)),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Farm Selector
                    _buildLabel('Assigned Farm *'),
                    _buildFarmDropdown(),
                    const SizedBox(height: 16),

                    // Full Name
                    _buildLabel('Full Name *'),
                    _buildTextField(
                      controller: _nameCtrl,
                      hint: 'e.g. Ramesh Patel',
                      icon: Icons.person_rounded,
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Name is required' : null,
                    ),
                    const SizedBox(height: 16),

                    // Phone & Email
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabel('Phone Number'),
                              _buildTextField(
                                controller: _phoneCtrl,
                                hint: 'e.g. 9876543210',
                                icon: Icons.phone_rounded,
                                keyboardType: TextInputType.phone,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabel('Email (Optional)'),
                              _buildTextField(
                                controller: _emailCtrl,
                                hint: 'e.g. ramesh@example.com',
                                icon: Icons.email_rounded,
                                keyboardType: TextInputType.emailAddress,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Gender & Status
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabel('Gender'),
                              _buildDropdownField<String>(
                                value: _gender,
                                items: _genders
                                    .map((g) => DropdownMenuItem(
                                          value: g['value'],
                                          child: Text(g['label']!),
                                        ))
                                    .toList(),
                                onChanged: (v) => setState(() => _gender = v!),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabel('Status'),
                              _buildDropdownField<String>(
                                value: _status,
                                items: const [
                                  DropdownMenuItem(
                                      value: 'active', child: Text('Active')),
                                  DropdownMenuItem(
                                      value: 'inactive', child: Text('Inactive')),
                                ],
                                onChanged: (v) => setState(() => _status = v!),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Employment Type & Joining Date
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabel('Employment Type'),
                              _buildDropdownField<String>(
                                value: _employmentType,
                                items: _employmentTypes
                                    .map((e) => DropdownMenuItem(
                                          value: e['value'],
                                          child: Text(e['label']!),
                                        ))
                                    .toList(),
                                onChanged: (v) =>
                                    setState(() => _employmentType = v!),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabel('Joining Date'),
                              _buildDateField(),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Compensation: Daily Wage & Monthly Salary
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabel('Daily Wage (₹)'),
                              _buildTextField(
                                controller: _dailyWageCtrl,
                                hint: 'e.g. 500',
                                icon: Icons.currency_rupee_rounded,
                                keyboardType: const TextInputType.numberWithOptions(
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
                              _buildLabel('Monthly Salary (₹)'),
                              _buildTextField(
                                controller: _monthlySalaryCtrl,
                                hint: 'e.g. 15000',
                                icon: Icons.payments_rounded,
                                keyboardType: const TextInputType.numberWithOptions(
                                    decimal: true),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Address
                    _buildLabel('Residential Address'),
                    _buildTextField(
                      controller: _addressCtrl,
                      hint: 'e.g. Ahmedabad, Gujarat',
                      icon: Icons.location_on_rounded,
                    ),
                    const SizedBox(height: 16),

                    // Notes
                    _buildLabel('Responsibilities / Notes'),
                    TextFormField(
                      controller: _notesCtrl,
                      maxLines: 3,
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFF1A1A2E),
                        hintText:
                            'e.g. Responsible for cattle feeding, milking, and shed cleaning.',
                        hintStyle:
                            const TextStyle(color: Colors.white38, fontSize: 13),
                        prefixIcon: const Padding(
                          padding: EdgeInsets.only(bottom: 40),
                          child: Icon(Icons.notes_rounded,
                              color: Colors.white38, size: 18),
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(
                              color: Colors.white.withValues(alpha: 0.1)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(
                              color: Colors.white.withValues(alpha: 0.1)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: Color(0xFFFFA726)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Submit Button
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFFA726),
                          foregroundColor: const Color(0xFF0F0F1A),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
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
                                _isEditMode ? 'Update Laborer' : 'Save Laborer',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 30),
                  ],
                ),
              ),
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
          icon: const Icon(Icons.arrow_drop_down, color: Color(0xFFFFA726)),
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
            if (val != null) setState(() => _selectedFarmId = val);
          },
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      style: const TextStyle(color: Colors.white, fontSize: 14),
      decoration: InputDecoration(
        filled: true,
        fillColor: const Color(0xFF1A1A2E),
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white38, fontSize: 13),
        prefixIcon: Icon(icon, color: const Color(0xFFFFA726), size: 18),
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
          borderSide: const BorderSide(color: Color(0xFFFFA726)),
        ),
      ),
    );
  }

  Widget _buildDropdownField<T>({
    required T value,
    required List<DropdownMenuItem<T>> items,
    required void Function(T?) onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A2E),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          dropdownColor: const Color(0xFF1A1A2E),
          style: const TextStyle(color: Colors.white, fontSize: 14),
          icon: const Icon(Icons.arrow_drop_down, color: Color(0xFFFFA726)),
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildDateField() {
    return GestureDetector(
      onTap: _selectJoiningDate,
      child: AbsorbPointer(
        child: TextFormField(
          controller: _joiningDateCtrl,
          style: const TextStyle(color: Colors.white, fontSize: 14),
          decoration: InputDecoration(
            filled: true,
            fillColor: const Color(0xFF1A1A2E),
            hintText: 'YYYY-MM-DD',
            hintStyle: const TextStyle(color: Colors.white38, fontSize: 13),
            prefixIcon: const Icon(Icons.calendar_today_rounded,
                color: Color(0xFFFFA726), size: 18),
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
              borderSide: const BorderSide(color: Color(0xFFFFA726)),
            ),
          ),
        ),
      ),
    );
  }
}
