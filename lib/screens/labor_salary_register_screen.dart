import 'package:flutter/material.dart';
import '../services/auth_service.dart';

class LaborSalaryRegisterScreen extends StatefulWidget {
  final Map<String, dynamic>? farm;
  final Map<String, dynamic>? preselectedLaborer;
  final Map<String, dynamic>? existingSalary;

  const LaborSalaryRegisterScreen({
    super.key,
    this.farm,
    this.preselectedLaborer,
    this.existingSalary,
  });

  @override
  State<LaborSalaryRegisterScreen> createState() =>
      _LaborSalaryRegisterScreenState();
}

class _LaborSalaryRegisterScreenState extends State<LaborSalaryRegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _isFetchingData = true;

  List<dynamic> _farms = [];
  List<dynamic> _laborers = [];

  int? _selectedFarmId;
  int? _selectedLaborerId;

  // Controllers
  final _monthCtrl = TextEditingController();
  final _basicSalaryCtrl = TextEditingController();
  final _attendanceDaysCtrl = TextEditingController(text: '26');
  final _overtimeCtrl = TextEditingController(text: '0');
  final _bonusCtrl = TextEditingController(text: '0');
  final _deductionCtrl = TextEditingController(text: '0');
  final _advanceDeductionCtrl = TextEditingController(text: '0');
  final _paymentDateCtrl = TextEditingController();
  final _referenceNumberCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  String _paymentStatus = 'paid';
  String _paymentMethod = 'upi';
  double _netSalary = 0.0;

  Map<String, dynamic>? _advanceSummary;
  bool _isFetchingAdvance = false;

  static const _paymentMethods = [
    {'value': 'upi', 'label': 'UPI / Online'},
    {'value': 'cash', 'label': 'Cash'},
    {'value': 'bank_transfer', 'label': 'Bank Transfer'},
    {'value': 'cheque', 'label': 'Cheque'},
  ];

  bool get _isEditMode => widget.existingSalary != null;

  @override
  void initState() {
    super.initState();
    _basicSalaryCtrl.addListener(_calculateNetSalary);
    _overtimeCtrl.addListener(_calculateNetSalary);
    _bonusCtrl.addListener(_calculateNetSalary);
    _deductionCtrl.addListener(_calculateNetSalary);
    _advanceDeductionCtrl.addListener(_calculateNetSalary);

    _loadInitialData();
  }

  void _calculateNetSalary() {
    final basic = double.tryParse(_basicSalaryCtrl.text.trim()) ?? 0.0;
    final ot = double.tryParse(_overtimeCtrl.text.trim()) ?? 0.0;
    final bonus = double.tryParse(_bonusCtrl.text.trim()) ?? 0.0;
    final deduction = double.tryParse(_deductionCtrl.text.trim()) ?? 0.0;
    final advance = double.tryParse(_advanceDeductionCtrl.text.trim()) ?? 0.0;

    setState(() {
      _netSalary = basic + ot + bonus - deduction - advance;
    });
  }

  @override
  void dispose() {
    _basicSalaryCtrl.removeListener(_calculateNetSalary);
    _overtimeCtrl.removeListener(_calculateNetSalary);
    _bonusCtrl.removeListener(_calculateNetSalary);
    _deductionCtrl.removeListener(_calculateNetSalary);
    _advanceDeductionCtrl.removeListener(_calculateNetSalary);

    _monthCtrl.dispose();
    _basicSalaryCtrl.dispose();
    _attendanceDaysCtrl.dispose();
    _overtimeCtrl.dispose();
    _bonusCtrl.dispose();
    _deductionCtrl.dispose();
    _advanceDeductionCtrl.dispose();
    _paymentDateCtrl.dispose();
    _referenceNumberCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    setState(() => _isFetchingData = true);

    final farmsRes = await AuthService.getFarms();
    if (farmsRes['success'] == true && farmsRes['data'] is List) {
      _farms = farmsRes['data'];
    }

    if (widget.farm != null) {
      _selectedFarmId = widget.farm!['id'] is int
          ? widget.farm!['id'] as int
          : int.tryParse(widget.farm!['id'].toString());
    } else if (_isEditMode) {
      final s = widget.existingSalary!;
      _selectedFarmId = s['farm_id'] is int
          ? s['farm_id'] as int
          : int.tryParse(s['farm_id']?.toString() ?? '');
    } else if (_farms.isNotEmpty) {
      _selectedFarmId = _farms.first['id'] is int
          ? _farms.first['id'] as int
          : int.tryParse(_farms.first['id'].toString());
    }

    if (_selectedFarmId != null) {
      await _loadLaborers(_selectedFarmId!);
    }

    if (_isEditMode) {
      final s = widget.existingSalary!;
      _selectedLaborerId = s['laborer_id'] is int
          ? s['laborer_id'] as int
          : int.tryParse(s['laborer_id']?.toString() ?? '');

      _monthCtrl.text = s['salary_month']?.toString() ?? '';
      _basicSalaryCtrl.text = s['basic_salary']?.toString() ?? '';
      _attendanceDaysCtrl.text = s['attendance_days']?.toString() ?? '';
      _overtimeCtrl.text = s['overtime_amount']?.toString() ?? '0';
      _bonusCtrl.text = s['bonus']?.toString() ?? '0';
      _deductionCtrl.text = s['deduction']?.toString() ?? '0';
      _advanceDeductionCtrl.text = s['advance_deduction']?.toString() ?? '0';
      _paymentDateCtrl.text = s['payment_date']?.toString() ?? '';
      _paymentStatus = (s['payment_status'] ?? 'paid').toString().toLowerCase();
      _paymentMethod = (s['payment_method'] ?? 'upi').toString().toLowerCase();
      _referenceNumberCtrl.text = s['reference_number']?.toString() ?? '';
      _notesCtrl.text = s['notes']?.toString() ?? '';
    } else {
      final now = DateTime.now();
      _monthCtrl.text =
          '${now.year}-${now.month.toString().padLeft(2, '0')}';
      _paymentDateCtrl.text =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      if (widget.preselectedLaborer != null) {
        _selectedLaborerId = widget.preselectedLaborer!['id'] is int
            ? widget.preselectedLaborer!['id'] as int
            : int.tryParse(widget.preselectedLaborer!['id'].toString());
        _onLaborerChanged(_selectedLaborerId);
      }
    }

    if (_selectedLaborerId != null) {
      _fetchAdvanceSummary(_selectedLaborerId!);
    }

    _calculateNetSalary();
    setState(() => _isFetchingData = false);
  }

  Future<void> _loadLaborers(int farmId) async {
    final res = await AuthService.getLaborers(farmId: farmId);
    if (!mounted) return;
    if (res['success'] == true && res['data'] is List) {
      setState(() {
        _laborers = res['data'];
        if (_selectedLaborerId != null &&
            !_laborers.any((l) => l['id'] == _selectedLaborerId)) {
          _selectedLaborerId = null;
        }
      });
    }
  }

  void _onLaborerChanged(int? laborerId) {
    setState(() => _selectedLaborerId = laborerId);
    if (laborerId == null) {
      setState(() => _advanceSummary = null);
      return;
    }

    final match = _laborers.firstWhere(
      (l) => l['id'] == laborerId,
      orElse: () => null,
    );
    if (match != null) {
      if (!_isEditMode && match['monthly_salary'] != null) {
        _basicSalaryCtrl.text = match['monthly_salary'].toString();
      }
    }

    _fetchAdvanceSummary(laborerId);
  }

  Future<void> _fetchAdvanceSummary(int laborerId) async {
    setState(() => _isFetchingAdvance = true);
    final res = await AuthService.getLaborerAdvanceSummary(laborerId);
    if (!mounted) return;
    setState(() {
      _isFetchingAdvance = false;
      if (res['success'] == true && res['data'] != null) {
        _advanceSummary = res['data'] as Map<String, dynamic>;
      } else {
        _advanceSummary = null;
      }
    });
  }

  Future<void> _selectPaymentDate() async {
    DateTime initial = DateTime.now();
    if (_paymentDateCtrl.text.isNotEmpty) {
      try {
        initial = DateTime.parse(_paymentDateCtrl.text);
      } catch (_) {}
    }

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFF43E97B),
              onPrimary: Color(0xFF0F0F1A),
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
        _paymentDateCtrl.text =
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
    if (_selectedLaborerId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a laborer.'),
          backgroundColor: Color(0xFFFC8181),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    final basic = double.parse(_basicSalaryCtrl.text.trim());
    final attendanceDays = _attendanceDaysCtrl.text.trim().isNotEmpty
        ? double.tryParse(_attendanceDaysCtrl.text.trim())
        : null;
    final ot = double.tryParse(_overtimeCtrl.text.trim()) ?? 0.0;
    final bonus = double.tryParse(_bonusCtrl.text.trim()) ?? 0.0;
    final deduction = double.tryParse(_deductionCtrl.text.trim()) ?? 0.0;
    final advance = double.tryParse(_advanceDeductionCtrl.text.trim()) ?? 0.0;

    Map<String, dynamic> result;

    if (_isEditMode) {
      final salaryId = widget.existingSalary!['id'] is int
          ? widget.existingSalary!['id'] as int
          : int.parse(widget.existingSalary!['id'].toString());

      result = await AuthService.updateLaborSalary(
        id: salaryId,
        farmId: _selectedFarmId,
        laborerId: _selectedLaborerId,
        salaryMonth: _monthCtrl.text.trim(),
        basicSalary: basic,
        attendanceDays: attendanceDays,
        overtimeAmount: ot,
        bonus: bonus,
        deduction: deduction,
        advanceDeduction: advance,
        paymentStatus: _paymentStatus,
        paymentDate: _paymentDateCtrl.text.trim().isNotEmpty
            ? _paymentDateCtrl.text.trim()
            : null,
        paymentMethod: _paymentMethod,
        referenceNumber: _referenceNumberCtrl.text.trim().isNotEmpty
            ? _referenceNumberCtrl.text.trim()
            : null,
        notes: _notesCtrl.text.trim().isNotEmpty ? _notesCtrl.text.trim() : null,
      );
    } else {
      result = await AuthService.createLaborSalary(
        farmId: _selectedFarmId!,
        laborerId: _selectedLaborerId!,
        salaryMonth: _monthCtrl.text.trim(),
        basicSalary: basic,
        attendanceDays: attendanceDays,
        overtimeAmount: ot,
        bonus: bonus,
        deduction: deduction,
        advanceDeduction: advance,
        paymentStatus: _paymentStatus,
        paymentDate: _paymentDateCtrl.text.trim().isNotEmpty
            ? _paymentDateCtrl.text.trim()
            : null,
        paymentMethod: _paymentMethod,
        referenceNumber: _referenceNumberCtrl.text.trim().isNotEmpty
            ? _referenceNumberCtrl.text.trim()
            : null,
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
                    ? 'Salary slip updated successfully!'
                    : 'Salary slip created successfully!'),
          ),
          backgroundColor: const Color(0xFF43E97B),
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.of(context).pop(true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result['message'] ?? 'Failed to save salary slip.'),
          backgroundColor: const Color(0xFFFC8181),
          behavior: SnackBarBehavior.floating,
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
          _isEditMode ? 'Edit Salary Slip' : 'Create Salary Slip',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: _isFetchingData
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF43E97B)),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Net Salary Hero Display
                    _buildNetSalaryHero(),
                    const SizedBox(height: 22),

                    // Farm & Laborer
                    _buildLabel('Farm *'),
                    _buildFarmDropdown(),
                    const SizedBox(height: 16),

                    _buildLabel('Laborer *'),
                    _buildLaborerDropdown(),
                    const SizedBox(height: 16),

                    // Salary Month & Attendance Days
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabel('Salary Month *'),
                              _buildTextField(
                                controller: _monthCtrl,
                                hint: 'YYYY-MM (e.g. 2026-09)',
                                icon: Icons.calendar_month_rounded,
                                validator: (v) => (v == null || v.trim().isEmpty)
                                    ? 'Month required'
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
                              _buildLabel('Attendance Days'),
                              _buildTextField(
                                controller: _attendanceDaysCtrl,
                                hint: 'e.g. 26',
                                icon: Icons.how_to_reg_rounded,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // Earnings Section Header
                    const Text(
                      'Earnings & Additions',
                      style: TextStyle(
                        color: Color(0xFF43E97B),
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Basic Salary
                    _buildLabel('Basic Salary (₹) *'),
                    _buildTextField(
                      controller: _basicSalaryCtrl,
                      hint: 'e.g. 15000',
                      icon: Icons.currency_rupee_rounded,
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Basic salary is required'
                          : null,
                    ),
                    const SizedBox(height: 14),

                    // Overtime & Bonus
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabel('Overtime (₹)'),
                              _buildTextField(
                                controller: _overtimeCtrl,
                                hint: 'e.g. 1000',
                                icon: Icons.more_time_rounded,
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
                              _buildLabel('Bonus (₹)'),
                              _buildTextField(
                                controller: _bonusCtrl,
                                hint: 'e.g. 500',
                                icon: Icons.card_giftcard_rounded,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Deductions Section Header
                    const Text(
                      'Deductions & Advances',
                      style: TextStyle(
                        color: Color(0xFFFC8181),
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),

                    if (_isFetchingAdvance) ...[
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xFFFFA726),
                              ),
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Checking advance balance...',
                              style: TextStyle(
                                  color: Colors.white54, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ] else if (_advanceSummary != null) ...[
                      _buildAdvanceSummaryBanner(),
                      const SizedBox(height: 12),
                    ],

                    // Deductions & Advance Deductions
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabel('Deduction (₹)'),
                              _buildTextField(
                                controller: _deductionCtrl,
                                hint: 'e.g. 200',
                                icon: Icons.remove_circle_outline_rounded,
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
                              _buildLabel('Advance Deduction (₹)'),
                              _buildTextField(
                                controller: _advanceDeductionCtrl,
                                hint: 'e.g. 1000',
                                icon: Icons.money_off_rounded,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),

                    // Payment Status & Method Header
                    const Text(
                      'Disbursement Details',
                      style: TextStyle(
                        color: Color(0xFF00C6FF),
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Payment Status & Method
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabel('Payment Status'),
                              _buildDropdownField<String>(
                                value: _paymentStatus,
                                items: const [
                                  DropdownMenuItem(
                                      value: 'paid', child: Text('Paid')),
                                  DropdownMenuItem(
                                      value: 'pending', child: Text('Pending')),
                                ],
                                onChanged: (v) =>
                                    setState(() => _paymentStatus = v!),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabel('Payment Method'),
                              _buildDropdownField<String>(
                                value: _paymentMethod,
                                items: _paymentMethods
                                    .map((m) => DropdownMenuItem(
                                          value: m['value'],
                                          child: Text(m['label']!),
                                        ))
                                    .toList(),
                                onChanged: (v) =>
                                    setState(() => _paymentMethod = v!),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Payment Date & Reference Number
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabel('Payment Date'),
                              GestureDetector(
                                onTap: _selectPaymentDate,
                                child: AbsorbPointer(
                                  child: _buildTextField(
                                    controller: _paymentDateCtrl,
                                    hint: 'YYYY-MM-DD',
                                    icon: Icons.calendar_today_rounded,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabel('Ref / Txn Number'),
                              _buildTextField(
                                controller: _referenceNumberCtrl,
                                hint: 'e.g. UPI-SEP-001',
                                icon: Icons.tag_rounded,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Notes
                    _buildLabel('Notes / Remarks'),
                    TextFormField(
                      controller: _notesCtrl,
                      maxLines: 2,
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFF1A1A2E),
                        hintText: 'e.g. September salary with festive bonus',
                        hintStyle:
                            const TextStyle(color: Colors.white38, fontSize: 13),
                        prefixIcon: const Padding(
                          padding: EdgeInsets.only(bottom: 24),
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
                          borderSide:
                              const BorderSide(color: Color(0xFF43E97B)),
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
                          backgroundColor: const Color(0xFF43E97B),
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
                                _isEditMode
                                    ? 'Update Salary Slip'
                                    : 'Save & Disburse Salary',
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

  Widget _buildNetSalaryHero() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF11998E), Color(0xFF38EF7D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF38EF7D).withValues(alpha: 0.25),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Net Payable Salary',
            style: TextStyle(
              color: Colors.black54,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              const Text(
                '₹ ',
                style: TextStyle(
                  color: Color(0xFF0F0F1A),
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                _netSalary.toStringAsFixed(2),
                style: const TextStyle(
                  color: Color(0xFF0F0F1A),
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Basic + OT + Bonus - Deductions - Advance',
            style: TextStyle(
              color: Colors.black54,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdvanceSummaryBanner() {
    final total = _advanceSummary!['total_advance'] ?? '0.00';
    final count = _advanceSummary!['advance_count'] ?? 0;
    final totalNum = double.tryParse(total.toString()) ?? 0.0;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFA726).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border:
            Border.all(color: const Color(0xFFFFA726).withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFFFA726).withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.account_balance_wallet_rounded,
                color: Color(0xFFFFA726), size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Outstanding Advance: ₹$total',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '$count advance ${count == 1 ? 'entry' : 'entries'} on record',
                  style: const TextStyle(color: Colors.white54, fontSize: 11),
                ),
              ],
            ),
          ),
          if (totalNum > 0)
            ElevatedButton(
              onPressed: () {
                _advanceDeductionCtrl.text = total.toString();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFFA726),
                foregroundColor: const Color(0xFF0F0F1A),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('Apply All',
                  style:
                      TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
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
          icon: const Icon(Icons.arrow_drop_down, color: Color(0xFF43E97B)),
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
            if (val != null) {
              setState(() {
                _selectedFarmId = val;
                _selectedLaborerId = null;
              });
              _loadLaborers(val);
            }
          },
        ),
      ),
    );
  }

  Widget _buildLaborerDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A2E),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: _selectedLaborerId,
          isExpanded: true,
          dropdownColor: const Color(0xFF1A1A2E),
          icon: const Icon(Icons.arrow_drop_down, color: Color(0xFF43E97B)),
          hint: Text(
            _laborers.isEmpty ? 'No laborers found for farm' : 'Select Laborer',
            style: const TextStyle(color: Colors.white38, fontSize: 14),
          ),
          items: _laborers.map<DropdownMenuItem<int>>((lab) {
            final id = lab['id'] is int
                ? lab['id'] as int
                : int.parse(lab['id'].toString());
            return DropdownMenuItem<int>(
              value: id,
              child: Text(
                '${lab['name']} (${lab['phone'] ?? 'ID #$id'})',
                style: const TextStyle(color: Colors.white, fontSize: 14),
              ),
            );
          }).toList(),
          onChanged: _laborers.isEmpty ? null : _onLaborerChanged,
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
        prefixIcon: Icon(icon, color: const Color(0xFF43E97B), size: 18),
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
          borderSide: const BorderSide(color: Color(0xFF43E97B)),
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
          icon: const Icon(Icons.arrow_drop_down, color: Color(0xFF43E97B)),
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }
}
