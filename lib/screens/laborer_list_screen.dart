import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import 'laborer_register_screen.dart';
import 'labor_salary_register_screen.dart';
import 'labor_report_screen.dart';

class LaborerListScreen extends StatefulWidget {
  final Map<String, dynamic>? farm;

  const LaborerListScreen({super.key, this.farm});

  @override
  State<LaborerListScreen> createState() => _LaborerListScreenState();
}

class _LaborerListScreenState extends State<LaborerListScreen>
    with SingleTickerProviderStateMixin {
  // ── Design tokens ──────────────────────────────────────────
  static const Color _primaryGreen = Color(0xFF0C3823);
  static const Color _accent = Color(0xFF22C55E);
  static const Color _bg = Color(0xFFEFF6F1);
  static const Color _cardBg = Colors.white;
  static const Color _textDark = Color(0xFF1F2937);
  static const Color _textGrey = Color(0xFF6B7280);
  static const Color _divider = Color(0xFFE5E7EB);

  late TabController _tabController;

  // Laborers State
  List<dynamic> _laborers = [];
  List<dynamic> _filteredLaborers = [];
  bool _isLoadingLaborers = true;
  String? _laborersError;
  String _searchLaborers = '';
  final _searchCtrl = TextEditingController();

  // Attendance State
  List<dynamic> _attendanceRecords = [];
  bool _isLoadingAttendance = true;
  String? _attendanceError;
  DateTime _selectedDate = DateTime.now();

  // Salaries State
  List<dynamic> _salaries = [];
  bool _isLoadingSalaries = true;
  String? _salariesError;
  String _selectedSalaryFilter = 'all';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    _loadLaborers();
    _loadAttendance();
    _loadSalaries();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  String _formatDate(DateTime dt) {
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }

  String _formatDisplayDate(DateTime dt) {
    const months = [
      'Jan','Feb','Mar','Apr','May','Jun',
      'Jul','Aug','Sep','Oct','Nov','Dec'
    ];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }

  // ──────────────────────────────────────────────
  // Laborers Data
  // ──────────────────────────────────────────────
  Future<void> _loadLaborers() async {
    setState(() {
      _isLoadingLaborers = true;
      _laborersError = null;
    });

    final farmId = widget.farm != null
        ? (widget.farm!['id'] is int
            ? widget.farm!['id'] as int
            : int.tryParse(widget.farm!['id'].toString()))
        : null;

    final result = await AuthService.getLaborers(farmId: farmId);
    if (!mounted) return;

    if (result['success'] == true && result['data'] is List) {
      setState(() {
        _laborers = result['data'];
        _isLoadingLaborers = false;
      });
      _applyLaborerFilters();
    } else {
      setState(() {
        _laborersError = result['message'] ?? 'Failed to load laborers.';
        _isLoadingLaborers = false;
      });
    }
  }

  void _applyLaborerFilters() {
    setState(() {
      _filteredLaborers = _laborers.where((l) {
        final q = _searchLaborers.toLowerCase();
        final name = (l['name'] ?? '').toString().toLowerCase();
        final phone = (l['phone'] ?? '').toString().toLowerCase();
        final email = (l['email'] ?? '').toString().toLowerCase();
        final empType = (l['employment_type'] ?? '').toString().toLowerCase();
        return q.isEmpty ||
            name.contains(q) ||
            phone.contains(q) ||
            email.contains(q) ||
            empType.contains(q);
      }).toList();
    });
  }

  Future<void> _deleteLaborer(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Delete Laborer',
            style: TextStyle(color: _textDark, fontWeight: FontWeight.w700)),
        content: const Text(
            'Are you sure you want to delete this laborer and related records?',
            style: TextStyle(color: _textGrey)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: _textGrey)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Color(0xFFDC2626))),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final result = await AuthService.deleteLaborer(id);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result['message'] ?? 'Deleted.'),
        backgroundColor:
            result['success'] == true ? _accent : const Color(0xFFDC2626),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );

    if (result['success'] == true) _loadLaborers();
  }

  // ──────────────────────────────────────────────
  // Attendance Data
  // ──────────────────────────────────────────────
  Future<void> _loadAttendance() async {
    setState(() {
      _isLoadingAttendance = true;
      _attendanceError = null;
    });

    final farmId = widget.farm != null
        ? (widget.farm!['id'] is int
            ? widget.farm!['id'] as int
            : int.tryParse(widget.farm!['id'].toString()))
        : null;

    final result = await AuthService.getLaborAttendance(
      farmId: farmId,
      date: _formatDate(_selectedDate),
    );

    if (!mounted) return;

    if (result['success'] == true && result['data'] is List) {
      setState(() {
        _attendanceRecords = result['data'];
        _isLoadingAttendance = false;
      });
    } else {
      setState(() {
        _attendanceError = result['message'] ?? 'Failed to load attendance.';
        _isLoadingAttendance = false;
      });
    }
  }

  Future<void> _deleteAttendance(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Remove Attendance',
            style: TextStyle(color: _textDark, fontWeight: FontWeight.w700)),
        content: const Text('Delete this attendance entry?',
            style: TextStyle(color: _textGrey)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: _textGrey)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Color(0xFFDC2626))),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final result = await AuthService.deleteLaborAttendance(id);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result['message'] ?? 'Attendance deleted.'),
        backgroundColor:
            result['success'] == true ? _accent : const Color(0xFFDC2626),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );

    if (result['success'] == true) _loadAttendance();
  }

  // ──────────────────────────────────────────────
  // Mark Attendance Modal
  // ──────────────────────────────────────────────
  Future<void> _showMarkAttendanceDialog({Map<String, dynamic>? preselectedLaborer}) async {
    int? selectedLaborerId = preselectedLaborer != null
        ? (preselectedLaborer['id'] is int
            ? preselectedLaborer['id'] as int
            : int.tryParse(preselectedLaborer['id'].toString()))
        : (_laborers.isNotEmpty
            ? (_laborers.first['id'] is int
                ? _laborers.first['id'] as int
                : int.tryParse(_laborers.first['id'].toString()))
            : null);

    int? farmId = preselectedLaborer != null && preselectedLaborer['farm_id'] != null
        ? (preselectedLaborer['farm_id'] is int
            ? preselectedLaborer['farm_id'] as int
            : int.tryParse(preselectedLaborer['farm_id'].toString()))
        : (widget.farm != null
            ? (widget.farm!['id'] is int
                ? widget.farm!['id'] as int
                : int.tryParse(widget.farm!['id'].toString()))
            : (_laborers.isNotEmpty && _laborers.first['farm_id'] != null
                ? (_laborers.first['farm_id'] is int
                    ? _laborers.first['farm_id'] as int
                    : int.tryParse(_laborers.first['farm_id'].toString()))
                : 1));

    String status = 'present';
    final hoursCtrl = TextEditingController(text: '8');
    final notesCtrl = TextEditingController();
    DateTime attendanceDate = _selectedDate;
    bool isSubmitting = false;

    final messenger = ScaffoldMessenger.of(context);

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (modalCtx, setModalState) {
          return Container(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              top: 24,
              left: 20,
              right: 20,
            ),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Handle bar
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 20),
                      decoration: BoxDecoration(
                        color: _divider,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: _accent.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.how_to_reg_rounded,
                                color: _primaryGreen, size: 20),
                          ),
                          const SizedBox(width: 10),
                          const Text(
                            'Mark Attendance',
                            style: TextStyle(
                              color: _textDark,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: _textGrey),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Divider(color: _divider, height: 24),

                  // Laborer Selector
                  _modalLabel('Laborer *'),
                  const SizedBox(height: 6),
                  _modalDropdownBox(
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<int>(
                        value: selectedLaborerId,
                        isExpanded: true,
                        dropdownColor: Colors.white,
                        icon: const Icon(Icons.arrow_drop_down, color: _primaryGreen),
                        items: _laborers.map<DropdownMenuItem<int>>((lab) {
                          final id = lab['id'] is int
                              ? lab['id'] as int
                              : int.parse(lab['id'].toString());
                          return DropdownMenuItem<int>(
                            value: id,
                            child: Text(
                              '${lab['name']} (${lab['employment_type'] ?? 'Staff'})',
                              style: const TextStyle(color: _textDark, fontSize: 14),
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setModalState(() {
                              selectedLaborerId = val;
                              final match = _laborers.firstWhere(
                                (x) => x['id'] == val,
                                orElse: () => null,
                              );
                              if (match != null && match['farm_id'] != null) {
                                farmId = match['farm_id'] is int
                                    ? match['farm_id'] as int
                                    : int.tryParse(match['farm_id'].toString());
                              }
                            });
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Attendance Date
                  _modalLabel('Date *'),
                  const SizedBox(height: 6),
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: attendanceDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now().add(const Duration(days: 30)),
                        builder: (ctx, child) => Theme(
                          data: Theme.of(ctx).copyWith(
                            colorScheme: const ColorScheme.light(
                              primary: _primaryGreen,
                              onPrimary: Colors.white,
                            ),
                          ),
                          child: child!,
                        ),
                      );
                      if (picked != null) {
                        setModalState(() => attendanceDate = picked);
                      }
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: _modalDropdownBox(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _formatDisplayDate(attendanceDate),
                            style: const TextStyle(color: _textDark, fontSize: 14),
                          ),
                          const Icon(Icons.calendar_today_rounded,
                              color: _primaryGreen, size: 18),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Status Chips
                  _modalLabel('Status *'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _buildStatusSelectChip('present', 'Present',
                          const Color(0xFF16A34A), status, (v) {
                        setModalState(() {
                          status = v;
                          hoursCtrl.text = '8';
                        });
                      }),
                      _buildStatusSelectChip('half_day', 'Half Day',
                          const Color(0xFFD97706), status, (v) {
                        setModalState(() {
                          status = v;
                          hoursCtrl.text = '4';
                        });
                      }),
                      _buildStatusSelectChip(
                          'absent', 'Absent', const Color(0xFFDC2626), status,
                          (v) {
                        setModalState(() {
                          status = v;
                          hoursCtrl.text = '0';
                        });
                      }),
                      _buildStatusSelectChip(
                          'leave', 'Leave', const Color(0xFF0284C7), status,
                          (v) {
                        setModalState(() {
                          status = v;
                          hoursCtrl.text = '0';
                        });
                      }),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Hours
                  _modalLabel('Hours Worked *'),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: hoursCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    style: const TextStyle(color: _textDark, fontSize: 14),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: const Color(0xFFF9FAFB),
                      hintText: 'e.g. 8',
                      hintStyle: const TextStyle(color: _textGrey, fontSize: 14),
                      prefixIcon: const Icon(Icons.schedule_rounded,
                          color: _primaryGreen, size: 18),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: _divider),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: _divider),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: _primaryGreen, width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Notes
                  _modalLabel('Notes (Optional)'),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: notesCtrl,
                    style: const TextStyle(color: _textDark, fontSize: 14),
                    maxLines: 2,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: const Color(0xFFF9FAFB),
                      hintText: 'Optional remarks...',
                      hintStyle: const TextStyle(color: _textGrey, fontSize: 14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: _divider),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: _divider),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: _primaryGreen, width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Submit
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: isSubmitting
                          ? null
                          : () async {
                              if (selectedLaborerId == null || farmId == null) return;
                              setModalState(() => isSubmitting = true);

                              final hours =
                                  double.tryParse(hoursCtrl.text.trim()) ?? 8.0;
                              final nav = Navigator.of(ctx);
                              final res = await AuthService.markLaborAttendance(
                                farmId: farmId!,
                                laborerId: selectedLaborerId!,
                                attendanceDate: _formatDate(attendanceDate),
                                status: status,
                                hoursWorked: hours,
                                notes: notesCtrl.text.trim().isNotEmpty
                                    ? notesCtrl.text.trim()
                                    : null,
                              );

                              if (!mounted) return;
                              setModalState(() => isSubmitting = false);

                              if (res['success'] == true) {
                                nav.pop();
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(res['message'] ??
                                        'Attendance marked!'),
                                    backgroundColor: _accent,
                                    behavior: SnackBarBehavior.floating,
                                    shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10)),
                                  ),
                                );
                                _loadAttendance();
                              } else {
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(res['message'] ??
                                        'Failed to mark attendance.'),
                                    backgroundColor: const Color(0xFFDC2626),
                                    behavior: SnackBarBehavior.floating,
                                    shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10)),
                                  ),
                                );
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _primaryGreen,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      child: isSubmitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Submit Attendance',
                              style: TextStyle(
                                  fontSize: 15, fontWeight: FontWeight.w700),
                            ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _modalLabel(String text) => Text(
        text,
        style: const TextStyle(
            color: _textDark, fontSize: 13, fontWeight: FontWeight.w600),
      );

  Widget _modalDropdownBox({required Widget child}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFF9FAFB),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _divider),
        ),
        child: child,
      );

  Widget _buildStatusSelectChip(String val, String label, Color color,
      String current, void Function(String) onSelect) {
    final isSelected = current == val;
    return GestureDetector(
      onTap: () => onSelect(val),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.12) : const Color(0xFFF9FAFB),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: isSelected ? color : _divider,
              width: isSelected ? 1.5 : 1),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? color : _textGrey,
            fontSize: 12.5,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _primaryGreen,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Labor & Attendance',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              widget.farm != null
                  ? 'Farm: ${widget.farm!['name']}'
                  : 'All Farms Staff',
              style: const TextStyle(color: Colors.white60, fontSize: 11),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.bar_chart_rounded, color: Colors.white70),
            tooltip: 'Labor Expense Report',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => LaborReportScreen(farm: widget.farm),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white70),
            onPressed: () {
              _loadLaborers();
              _loadAttendance();
              _loadSalaries();
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: _accent,
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white54,
          labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          tabs: const [
            Tab(icon: Icon(Icons.people_alt_rounded, size: 20), text: 'Staff'),
            Tab(icon: Icon(Icons.today_rounded, size: 20), text: 'Attendance'),
            Tab(icon: Icon(Icons.payments_rounded, size: 20), text: 'Salaries'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          if (_tabController.index == 0) {
            Navigator.of(context)
                .push<bool>(
                  MaterialPageRoute(
                    builder: (_) => LaborerRegisterScreen(farm: widget.farm),
                  ),
                )
                .then((updated) {
              if (updated == true) _loadLaborers();
            });
          } else if (_tabController.index == 1) {
            _showMarkAttendanceDialog();
          } else {
            Navigator.of(context)
                .push<bool>(
                  MaterialPageRoute(
                    builder: (_) =>
                        LaborSalaryRegisterScreen(farm: widget.farm),
                  ),
                )
                .then((updated) {
              if (updated == true) _loadSalaries();
            });
          }
        },
        backgroundColor: _primaryGreen,
        foregroundColor: Colors.white,
        elevation: 4,
        icon: Icon(
            _tabController.index == 0
                ? Icons.person_add_rounded
                : _tabController.index == 1
                    ? Icons.how_to_reg_rounded
                    : Icons.receipt_long_rounded,
            size: 20),
        label: Text(
          _tabController.index == 0
              ? 'Add Laborer'
              : _tabController.index == 1
                  ? 'Mark Attendance'
                  : 'Create Salary Slip',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildLaborersTab(),
          _buildAttendanceTab(),
          _buildSalariesTab(),
        ],
      ),
    );
  }

  // ──────────────────────────────────────────────
  // TAB 1: LABORERS DIRECTORY
  // ──────────────────────────────────────────────
  Widget _buildLaborersTab() {
    if (_isLoadingLaborers) {
      return const Center(
          child: CircularProgressIndicator(color: _primaryGreen));
    }
    if (_laborersError != null) {
      return _buildErrorView(_laborersError!, _loadLaborers);
    }

    return RefreshIndicator(
      onRefresh: _loadLaborers,
      color: _primaryGreen,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        children: [
          // Summary banner
          _buildLabSummaryBanner(),
          const SizedBox(height: 14),

          // Search Bar
          _buildLaborerSearchBar(),
          const SizedBox(height: 14),

          // Count + Add
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${_filteredLaborers.length} Staff Members',
                style: const TextStyle(
                    color: _textGrey,
                    fontSize: 13,
                    fontWeight: FontWeight.w600),
              ),
              GestureDetector(
                onTap: () {
                  Navigator.of(context)
                      .push<bool>(
                        MaterialPageRoute(
                          builder: (_) =>
                              LaborerRegisterScreen(farm: widget.farm),
                        ),
                      )
                      .then((v) {
                    if (v == true) _loadLaborers();
                  });
                },
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: _accent.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.add_rounded,
                          color: _primaryGreen, size: 14),
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'Add New',
                      style: TextStyle(
                          color: _primaryGreen,
                          fontSize: 13,
                          fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (_filteredLaborers.isEmpty)
            _buildEmptyLaborersView()
          else
            ..._filteredLaborers.map((l) => _buildLaborerCard(l)),
        ],
      ),
    );
  }

  Widget _buildLabSummaryBanner() {
    final total = _laborers.length;
    final active = _laborers
        .where((l) => (l['status'] ?? 'active').toString().toLowerCase() == 'active')
        .length;
    final fullTime = _laborers
        .where((l) =>
            (l['employment_type'] ?? '').toString().toLowerCase() == 'full_time')
        .length;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0C3823), Color(0xFF165B36)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0C3823).withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildSummaryKpi('Total', '$total', Icons.people_alt_rounded),
          Container(width: 1, height: 36, color: Colors.white24),
          _buildSummaryKpi('Active', '$active', Icons.check_circle_outline_rounded),
          Container(width: 1, height: 36, color: Colors.white24),
          _buildSummaryKpi('Full Time', '$fullTime', Icons.work_outline_rounded),
        ],
      ),
    );
  }

  Widget _buildSummaryKpi(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white70, size: 18),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 2),
        Text(label,
            style: const TextStyle(color: Colors.white60, fontSize: 11)),
      ],
    );
  }

  Widget _buildLaborerSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: _searchCtrl,
        onChanged: (val) {
          _searchLaborers = val;
          _applyLaborerFilters();
        },
        style: const TextStyle(color: _textDark, fontSize: 14),
        decoration: InputDecoration(
          hintText: 'Search by name, phone, role...',
          hintStyle: const TextStyle(color: _textGrey, fontSize: 13),
          prefixIcon: const Icon(Icons.search_rounded,
              color: _primaryGreen, size: 20),
          suffixIcon: _searchLaborers.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear, color: _textGrey, size: 18),
                  onPressed: () {
                    _searchCtrl.clear();
                    _searchLaborers = '';
                    _applyLaborerFilters();
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        ),
      ),
    );
  }

  Widget _buildLaborerCard(Map<String, dynamic> l) {
    final id = l['id'] is int
        ? l['id'] as int
        : int.tryParse(l['id']?.toString() ?? '0') ?? 0;
    final name = l['name'] ?? 'Unnamed';
    final phone = l['phone'] ?? '';
    final status = (l['status'] ?? 'active').toString().toLowerCase();
    final empType = (l['employment_type'] ?? 'full_time')
        .toString()
        .replaceAll('_', ' ');
    final dailyWage = l['daily_wage'];
    final monthlySalary = l['monthly_salary'];
    final address = l['address'];
    final notes = l['notes'];
    final isActive = status == 'active';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: _accent.withValues(alpha: 0.15),
                          child: Text(
                            name.isNotEmpty ? name[0].toUpperCase() : 'L',
                            style: const TextStyle(
                              color: _primaryGreen,
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: const TextStyle(
                                color: _textDark,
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
                                    color: isActive
                                        ? const Color(0xFFDCFCE7)
                                        : const Color(0xFFF3F4F6),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    status.toUpperCase(),
                                    style: TextStyle(
                                      color: isActive
                                          ? const Color(0xFF16A34A)
                                          : _textGrey,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  empType,
                                  style: const TextStyle(
                                      color: _textGrey, fontSize: 11),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                    PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert_rounded,
                          color: _textGrey, size: 20),
                      color: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      onSelected: (val) {
                        if (val == 'attendance') {
                          _showMarkAttendanceDialog(preselectedLaborer: l);
                        } else if (val == 'advance') {
                          _showAdvanceSummaryDialog(l);
                        } else if (val == 'edit') {
                          Navigator.of(context)
                              .push<bool>(
                                MaterialPageRoute(
                                  builder: (_) => LaborerRegisterScreen(
                                    farm: widget.farm,
                                    existingLaborer: l,
                                  ),
                                ),
                              )
                              .then((v) {
                            if (v == true) _loadLaborers();
                          });
                        } else if (val == 'delete') {
                          _deleteLaborer(id);
                        }
                      },
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'attendance',
                          child: Row(
                            children: [
                              Icon(Icons.how_to_reg_rounded,
                                  color: _primaryGreen, size: 18),
                              SizedBox(width: 10),
                              Text('Mark Attendance',
                                  style: TextStyle(color: _textDark)),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'advance',
                          child: Row(
                            children: [
                              Icon(Icons.account_balance_wallet_rounded,
                                  color: Color(0xFF16A34A), size: 18),
                              SizedBox(width: 10),
                              Text('Advance Summary',
                                  style: TextStyle(color: _textDark)),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(Icons.edit_rounded,
                                  color: Color(0xFF0284C7), size: 18),
                              SizedBox(width: 10),
                              Text('Edit',
                                  style: TextStyle(color: _textDark)),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(Icons.delete_rounded,
                                  color: Color(0xFFDC2626), size: 18),
                              SizedBox(width: 10),
                              Text('Delete',
                                  style: TextStyle(color: _textDark)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                // Divider
                Divider(color: _divider, height: 24),

                // Compensation & Contact
                Wrap(
                  spacing: 12,
                  runSpacing: 6,
                  children: [
                    if (dailyWage != null)
                      _buildInfoChip(
                          Icons.payments_outlined,
                          '₹$dailyWage/day',
                          const Color(0xFF16A34A),
                          const Color(0xFFDCFCE7)),
                    if (monthlySalary != null)
                      _buildInfoChip(
                          Icons.account_balance_wallet_outlined,
                          '₹$monthlySalary/mo',
                          const Color(0xFFD97706),
                          const Color(0xFFFEF3C7)),
                    if (phone.isNotEmpty)
                      _buildInfoChip(
                          Icons.phone_outlined,
                          phone,
                          _textGrey,
                          const Color(0xFFF3F4F6)),
                  ],
                ),

                if (address != null && address.toString().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined,
                          color: _textGrey, size: 14),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          address.toString(),
                          style: const TextStyle(
                              color: _textGrey, fontSize: 11),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
                if (notes != null && notes.toString().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    notes.toString(),
                    style: const TextStyle(
                        color: _textGrey,
                        fontSize: 11,
                        fontStyle: FontStyle.italic),
                  ),
                ],
              ],
            ),
          ),

          // Quick action bar
          Container(
            decoration: BoxDecoration(
              color: _bg,
              borderRadius:
                  const BorderRadius.vertical(bottom: Radius.circular(18)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                _buildCardAction(Icons.how_to_reg_rounded, 'Attendance',
                    () => _showMarkAttendanceDialog(preselectedLaborer: l)),
                _buildCardAction(
                    Icons.account_balance_wallet_outlined,
                    'Advance',
                    () => _showAdvanceSummaryDialog(l)),
                _buildCardAction(Icons.edit_rounded, 'Edit', () {
                  Navigator.of(context)
                      .push<bool>(
                        MaterialPageRoute(
                          builder: (_) => LaborerRegisterScreen(
                            farm: widget.farm,
                            existingLaborer: l,
                          ),
                        ),
                      )
                      .then((v) {
                    if (v == true) _loadLaborers();
                  });
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoChip(
      IconData icon, String label, Color iconColor, Color bg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: iconColor, size: 13),
          const SizedBox(width: 4),
          Text(label,
              style: TextStyle(
                  color: iconColor, fontSize: 11.5, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _buildCardAction(IconData icon, String label, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              Icon(icon, size: 16, color: _primaryGreen),
              const SizedBox(height: 2),
              Text(label,
                  style: const TextStyle(
                      fontSize: 10, color: _primaryGreen, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyLaborersView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: _accent.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.people_outline_rounded,
                  color: _primaryGreen, size: 40),
            ),
            const SizedBox(height: 16),
            const Text(
              'No Laborers Found',
              style: TextStyle(
                  color: _textDark,
                  fontSize: 16,
                  fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            const Text(
              'Register your farm workers and staff to manage attendance and wages.',
              textAlign: TextAlign.center,
              style: TextStyle(color: _textGrey, fontSize: 13),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context)
                    .push<bool>(
                      MaterialPageRoute(
                        builder: (_) =>
                            LaborerRegisterScreen(farm: widget.farm),
                      ),
                    )
                    .then((v) {
                  if (v == true) _loadLaborers();
                });
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryGreen,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                    horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add Laborer',
                  style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }

  // ──────────────────────────────────────────────
  // TAB 2: DAILY ATTENDANCE
  // ──────────────────────────────────────────────
  Widget _buildAttendanceTab() {
    if (_attendanceError != null) {
      return _buildErrorView(_attendanceError!, _loadAttendance);
    }

    int presentCount = 0;
    int halfDayCount = 0;
    int absentCount = 0;
    int leaveCount = 0;
    double totalHours = 0.0;

    for (final a in _attendanceRecords) {
      final st = (a['status'] ?? '').toString().toLowerCase();
      final hrs = double.tryParse(a['hours_worked']?.toString() ?? '0') ?? 0.0;
      totalHours += hrs;
      if (st == 'present') presentCount++;
      if (st == 'half_day') halfDayCount++;
      if (st == 'absent') absentCount++;
      if (st == 'leave') leaveCount++;
    }

    return RefreshIndicator(
      onRefresh: _loadAttendance,
      color: _primaryGreen,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        children: [
          // Date Selector
          _buildAttendanceDateBar(),
          const SizedBox(height: 14),

          // KPI Stats Cards
          Row(
            children: [
              Expanded(
                  child: _buildAttendanceStatCard(
                      'Present', presentCount, const Color(0xFF16A34A),
                      const Color(0xFFDCFCE7))),
              const SizedBox(width: 8),
              Expanded(
                  child: _buildAttendanceStatCard(
                      'Half Day', halfDayCount, const Color(0xFFD97706),
                      const Color(0xFFFEF3C7))),
              const SizedBox(width: 8),
              Expanded(
                  child: _buildAttendanceStatCard(
                      'Absent', absentCount, const Color(0xFFDC2626),
                      const Color(0xFFFEE2E2))),
              const SizedBox(width: 8),
              Expanded(
                  child: _buildAttendanceStatCard(
                      'Leave', leaveCount, const Color(0xFF0284C7),
                      const Color(0xFFE0F2FE))),
            ],
          ),
          const SizedBox(height: 10),

          // Hours Banner
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0C3823), Color(0xFF165B36)],
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.schedule_rounded,
                    color: Colors.white70, size: 16),
                const SizedBox(width: 8),
                Text(
                  'Total Hours Today: ${totalHours.toStringAsFixed(1)} hrs',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Logs — ${_formatDisplayDate(_selectedDate)}',
                style: const TextStyle(
                  color: _textDark,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              GestureDetector(
                onTap: _showMarkAttendanceDialog,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: _accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.add_rounded,
                          color: _primaryGreen, size: 14),
                      SizedBox(width: 4),
                      Text(
                        'Mark',
                        style: TextStyle(
                            color: _primaryGreen,
                            fontSize: 12,
                            fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (_isLoadingAttendance)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: CircularProgressIndicator(color: _primaryGreen),
              ),
            )
          else if (_attendanceRecords.isEmpty)
            _buildEmptyAttendanceView()
          else
            ..._attendanceRecords.map((a) => _buildAttendanceCard(a)),
        ],
      ),
    );
  }

  Widget _buildAttendanceStatCard(
      String label, int count, Color textColor, Color bg) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            '$count',
            style: TextStyle(
              color: textColor,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
                color: _textGrey, fontSize: 10, fontWeight: FontWeight.w600),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildAttendanceDateBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left_rounded, color: _primaryGreen),
            onPressed: () {
              setState(() {
                _selectedDate = _selectedDate.subtract(const Duration(days: 1));
              });
              _loadAttendance();
            },
          ),
          GestureDetector(
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _selectedDate,
                firstDate: DateTime(2020),
                lastDate: DateTime.now().add(const Duration(days: 30)),
                builder: (ctx, child) => Theme(
                  data: Theme.of(ctx).copyWith(
                    colorScheme: const ColorScheme.light(
                      primary: _primaryGreen,
                      onPrimary: Colors.white,
                    ),
                  ),
                  child: child!,
                ),
              );
              if (picked != null) {
                setState(() => _selectedDate = picked);
                _loadAttendance();
              }
            },
            child: Row(
              children: [
                const Icon(Icons.calendar_today_rounded,
                    color: _primaryGreen, size: 16),
                const SizedBox(width: 8),
                Text(
                  _formatDisplayDate(_selectedDate),
                  style: const TextStyle(
                    color: _textDark,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right_rounded, color: _primaryGreen),
            onPressed: () {
              setState(() {
                _selectedDate = _selectedDate.add(const Duration(days: 1));
              });
              _loadAttendance();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAttendanceCard(Map<String, dynamic> a) {
    final id = a['id'] is int
        ? a['id'] as int
        : int.tryParse(a['id']?.toString() ?? '0') ?? 0;
    final laborer = a['laborer'] as Map<String, dynamic>?;
    final name = laborer?['name'] ?? 'Laborer #${a['laborer_id']}';
    final status = (a['status'] ?? 'present').toString().toLowerCase();
    final hours = a['hours_worked'] ?? '8';
    final notes = a['notes'];

    Color statusColor;
    String statusLabel;
    IconData statusIcon;

    switch (status) {
      case 'present':
        statusColor = const Color(0xFF16A34A);
        statusLabel = 'PRESENT';
        statusIcon = Icons.check_circle_rounded;
        break;
      case 'half_day':
        statusColor = const Color(0xFFD97706);
        statusLabel = 'HALF DAY';
        statusIcon = Icons.timelapse_rounded;
        break;
      case 'absent':
        statusColor = const Color(0xFFDC2626);
        statusLabel = 'ABSENT';
        statusIcon = Icons.cancel_rounded;
        break;
      case 'leave':
        statusColor = const Color(0xFF0284C7);
        statusLabel = 'LEAVE';
        statusIcon = Icons.beach_access_rounded;
        break;
      default:
        statusColor = _textGrey;
        statusLabel = status.toUpperCase();
        statusIcon = Icons.person_rounded;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(statusIcon, color: statusColor, size: 20),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      color: _textDark,
                      fontSize: 14,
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
                          color: statusColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          statusLabel,
                          style: TextStyle(
                            color: statusColor,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$hours hrs',
                        style: const TextStyle(
                            color: _textGrey, fontSize: 12),
                      ),
                    ],
                  ),
                  if (notes != null && notes.toString().isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      notes.toString(),
                      style: const TextStyle(
                          color: _textGrey,
                          fontSize: 11,
                          fontStyle: FontStyle.italic),
                    ),
                  ],
                ],
              ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded,
                color: Color(0xFFDC2626), size: 18),
            onPressed: () => _deleteAttendance(id),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyAttendanceView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: _accent.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.event_note_rounded,
                  color: _primaryGreen, size: 40),
            ),
            const SizedBox(height: 16),
            const Text(
              'No Attendance Logged',
              style: TextStyle(
                  color: _textDark,
                  fontSize: 16,
                  fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            const Text(
              'Mark attendance for your workers to keep track of working hours and wages.',
              textAlign: TextAlign.center,
              style: TextStyle(color: _textGrey, fontSize: 13),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _showMarkAttendanceDialog,
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryGreen,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                    horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.how_to_reg_rounded, size: 18),
              label: const Text('Mark Attendance Now',
                  style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }

  // ──────────────────────────────────────────────
  // TAB 3: SALARIES & PAYROLL
  // ──────────────────────────────────────────────
  Future<void> _loadSalaries() async {
    setState(() {
      _isLoadingSalaries = true;
      _salariesError = null;
    });

    final farmId = widget.farm != null
        ? (widget.farm!['id'] is int
            ? widget.farm!['id'] as int
            : int.tryParse(widget.farm!['id'].toString()))
        : null;

    final status =
        _selectedSalaryFilter == 'all' ? null : _selectedSalaryFilter;

    final result = await AuthService.getLaborSalaries(
      farmId: farmId,
      paymentStatus: status,
    );

    if (!mounted) return;

    if (result['success'] == true && result['data'] is List) {
      setState(() {
        _salaries = result['data'];
        _isLoadingSalaries = false;
      });
    } else {
      setState(() {
        _salariesError = result['message'] ?? 'Failed to load labor salaries.';
        _isLoadingSalaries = false;
      });
    }
  }

  Future<void> _deleteSalary(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Delete Salary Slip',
            style: TextStyle(color: _textDark, fontWeight: FontWeight.w700)),
        content: const Text('Delete this salary slip record?',
            style: TextStyle(color: _textGrey)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: _textGrey)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete',
                style: TextStyle(color: Color(0xFFDC2626))),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final result = await AuthService.deleteLaborSalary(id);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result['message'] ?? 'Deleted.'),
        backgroundColor:
            result['success'] == true ? _accent : const Color(0xFFDC2626),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );

    if (result['success'] == true) _loadSalaries();
  }

  Future<void> _markSalaryAsPaid(Map<String, dynamic> s) async {
    final id = s['id'] is int ? s['id'] as int : int.parse(s['id'].toString());
    final now = DateTime.now();
    final today = _formatDate(now);

    final res = await AuthService.updateLaborSalary(
      id: id,
      paymentStatus: 'paid',
      paymentDate: today,
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res['message'] ?? 'Salary marked as paid!'),
        backgroundColor:
            res['success'] == true ? _accent : const Color(0xFFDC2626),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );

    if (res['success'] == true) _loadSalaries();
  }

  Widget _buildSalariesTab() {
    if (_isLoadingSalaries) {
      return const Center(
          child: CircularProgressIndicator(color: _primaryGreen));
    }
    if (_salariesError != null) {
      return _buildErrorView(_salariesError!, _loadSalaries);
    }

    double totalPayroll = 0.0;
    double paidTotal = 0.0;
    double pendingTotal = 0.0;

    for (final s in _salaries) {
      final net = double.tryParse(s['net_salary']?.toString() ?? '0') ?? 0.0;
      final st = (s['payment_status'] ?? '').toString().toLowerCase();
      totalPayroll += net;
      if (st == 'paid') {
        paidTotal += net;
      } else {
        pendingTotal += net;
      }
    }

    return RefreshIndicator(
      onRefresh: _loadSalaries,
      color: _primaryGreen,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        children: [
          // Payroll KPI
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0C3823), Color(0xFF165B36)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0C3823).withValues(alpha: 0.3),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              children: [
                const Text('Total Payroll',
                    style: TextStyle(color: Colors.white60, fontSize: 12)),
                const SizedBox(height: 4),
                Text(
                  '₹${totalPayroll.toStringAsFixed(0)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          children: [
                            const Icon(Icons.check_circle_rounded,
                                color: Color(0xFF4ADE80), size: 16),
                            const SizedBox(height: 4),
                            Text(
                              '₹${paidTotal.toStringAsFixed(0)}',
                              style: const TextStyle(
                                color: Color(0xFF4ADE80),
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const Text('Paid',
                                style: TextStyle(
                                    color: Colors.white60, fontSize: 11)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          children: [
                            const Icon(Icons.pending_actions_rounded,
                                color: Color(0xFFFBBF24), size: 16),
                            const SizedBox(height: 4),
                            Text(
                              '₹${pendingTotal.toStringAsFixed(0)}',
                              style: const TextStyle(
                                color: Color(0xFFFBBF24),
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const Text('Pending',
                                style: TextStyle(
                                    color: Colors.white60, fontSize: 11)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Report Link
          InkWell(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => LaborReportScreen(farm: widget.farm),
                ),
              );
            },
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: _accent.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: _accent.withValues(alpha: 0.3)),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.bar_chart_rounded, color: _primaryGreen, size: 18),
                  SizedBox(width: 8),
                  Text(
                    'View Full Labor Expense Report',
                    style: TextStyle(
                      color: _primaryGreen,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(width: 6),
                  Icon(Icons.arrow_forward_ios_rounded,
                      color: _primaryGreen, size: 12),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Filter Chips
          Row(
            children: [
              _buildSalaryFilterChip('all', 'All (${_salaries.length})'),
              const SizedBox(width: 8),
              _buildSalaryFilterChip('pending', 'Pending'),
              const SizedBox(width: 8),
              _buildSalaryFilterChip('paid', 'Paid'),
            ],
          ),
          const SizedBox(height: 14),

          // List Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Salary Slips (${_salaries.length})',
                style: const TextStyle(
                  color: _textDark,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              GestureDetector(
                onTap: () {
                  Navigator.of(context)
                      .push<bool>(
                        MaterialPageRoute(
                          builder: (_) =>
                              LaborSalaryRegisterScreen(farm: widget.farm),
                        ),
                      )
                      .then((v) {
                    if (v == true) _loadSalaries();
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: _accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.add_rounded, color: _primaryGreen, size: 14),
                      SizedBox(width: 4),
                      Text(
                        'Create Slip',
                        style: TextStyle(
                            color: _primaryGreen,
                            fontSize: 12,
                            fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (_salaries.isEmpty)
            _buildEmptySalariesView()
          else
            ..._salaries.map((s) => _buildSalaryCard(s)),
        ],
      ),
    );
  }

  Widget _buildSalaryFilterChip(String val, String label) {
    final isSelected = _selectedSalaryFilter == val;
    return GestureDetector(
      onTap: () {
        setState(() => _selectedSalaryFilter = val);
        _loadSalaries();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? _primaryGreen : Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            if (isSelected)
              BoxShadow(
                color: _primaryGreen.withValues(alpha: 0.3),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
          ],
          border: Border.all(
              color: isSelected ? _primaryGreen : _divider),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : _textGrey,
            fontSize: 12.5,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildSalaryCard(Map<String, dynamic> s) {
    final id = s['id'] is int
        ? s['id'] as int
        : int.tryParse(s['id']?.toString() ?? '0') ?? 0;
    final laborer = s['laborer'] as Map<String, dynamic>?;
    final workerName = laborer?['name'] ?? 'Worker #${s['laborer_id']}';
    final month = s['salary_month'] ?? '';
    final net = s['net_salary'] ?? s['basic_salary'] ?? '0.00';
    final basic = s['basic_salary'] ?? '0.00';
    final ot = s['overtime_amount'] ?? '0.00';
    final bonus = s['bonus'] ?? '0.00';
    final deduction = s['deduction'] ?? '0.00';
    final advance = s['advance_deduction'] ?? '0.00';
    final status =
        (s['payment_status'] ?? 'pending').toString().toLowerCase();
    final paymentDate = s['payment_date'];
    final paymentMethod =
        (s['payment_method'] ?? 'UPI').toString().toUpperCase();
    final ref = s['reference_number'];
    final notes = s['notes'];

    final isPaid = status == 'paid';
    final statusColor =
        isPaid ? const Color(0xFF16A34A) : const Color(0xFFD97706);
    final statusBg =
        isPaid ? const Color(0xFFDCFCE7) : const Color(0xFFFEF3C7);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 22,
                          backgroundColor: _accent.withValues(alpha: 0.15),
                          child: Text(
                            workerName.isNotEmpty
                                ? workerName[0].toUpperCase()
                                : 'W',
                            style: const TextStyle(
                              color: _primaryGreen,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              workerName,
                              style: const TextStyle(
                                color: _textDark,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'Month: $month',
                              style: const TextStyle(
                                  color: _textGrey, fontSize: 12),
                            ),
                          ],
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: statusBg,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            isPaid ? 'PAID' : 'PENDING',
                            style: TextStyle(
                              color: statusColor,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        PopupMenuButton<String>(
                          icon: const Icon(Icons.more_vert_rounded,
                              color: _textGrey, size: 20),
                          color: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          onSelected: (val) {
                            if (val == 'pay') {
                              _markSalaryAsPaid(s);
                            } else if (val == 'edit') {
                              Navigator.of(context)
                                  .push<bool>(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          LaborSalaryRegisterScreen(
                                        farm: widget.farm,
                                        existingSalary: s,
                                      ),
                                    ),
                                  )
                                  .then((v) {
                                if (v == true) _loadSalaries();
                              });
                            } else if (val == 'delete') {
                              _deleteSalary(id);
                            }
                          },
                          itemBuilder: (context) => [
                            if (!isPaid)
                              const PopupMenuItem(
                                value: 'pay',
                                child: Row(
                                  children: [
                                    Icon(Icons.check_circle_outline_rounded,
                                        color: Color(0xFF16A34A), size: 18),
                                    SizedBox(width: 10),
                                    Text('Mark as Paid',
                                        style: TextStyle(color: _textDark)),
                                  ],
                                ),
                              ),
                            const PopupMenuItem(
                              value: 'edit',
                              child: Row(
                                children: [
                                  Icon(Icons.edit_rounded,
                                      color: Color(0xFF0284C7), size: 18),
                                  SizedBox(width: 10),
                                  Text('Edit',
                                      style: TextStyle(color: _textDark)),
                                ],
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'delete',
                              child: Row(
                                children: [
                                  Icon(Icons.delete_rounded,
                                      color: Color(0xFFDC2626), size: 18),
                                  SizedBox(width: 10),
                                  Text('Delete',
                                      style: TextStyle(color: _textDark)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),

                Divider(color: _divider, height: 24),

                // Net salary highlight
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    const Text(
                      'Net: ',
                      style: TextStyle(color: _textGrey, fontSize: 13),
                    ),
                    Text(
                      '₹$net',
                      style: const TextStyle(
                        color: Color(0xFF16A34A),
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    if (isPaid && paymentMethod.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDCFCE7),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'via $paymentMethod',
                          style: const TextStyle(
                              color: Color(0xFF16A34A), fontSize: 10, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 6),

                // Breakdown
                Text(
                  'Basic ₹$basic • OT ₹$ot • Bonus ₹$bonus • Deduct ₹$deduction • Adv ₹$advance',
                  style: const TextStyle(color: _textGrey, fontSize: 11),
                ),

                if (paymentDate != null || ref != null) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      if (paymentDate != null)
                        Text(
                          'Paid on: $paymentDate',
                          style: const TextStyle(
                              color: _textGrey, fontSize: 11),
                        ),
                      if (paymentDate != null && ref != null)
                        const Text(' • ',
                            style: TextStyle(color: _textGrey)),
                      if (ref != null)
                        Text(
                          'Ref: $ref',
                          style: const TextStyle(
                              color: _textGrey, fontSize: 11),
                        ),
                    ],
                  ),
                ],
                if (notes != null && notes.toString().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    notes.toString(),
                    style: const TextStyle(
                      color: _textGrey,
                      fontSize: 11,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Quick mark paid bar (if pending)
          if (!isPaid)
            GestureDetector(
              onTap: () => _markSalaryAsPaid(s),
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFDCFCE7),
                  borderRadius:
                      const BorderRadius.vertical(bottom: Radius.circular(18)),
                ),
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.check_circle_outline_rounded,
                        color: Color(0xFF16A34A), size: 16),
                    SizedBox(width: 6),
                    Text(
                      'Tap to Mark as Paid',
                      style: TextStyle(
                        color: Color(0xFF16A34A),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEmptySalariesView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: _accent.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.payments_outlined,
                  color: _primaryGreen, size: 40),
            ),
            const SizedBox(height: 16),
            const Text(
              'No Salary Records Found',
              style: TextStyle(
                  color: _textDark,
                  fontSize: 16,
                  fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            const Text(
              'Create monthly salary slips for your staff with earnings and deduction details.',
              textAlign: TextAlign.center,
              style: TextStyle(color: _textGrey, fontSize: 13),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(context)
                    .push<bool>(
                      MaterialPageRoute(
                        builder: (_) =>
                            LaborSalaryRegisterScreen(farm: widget.farm),
                      ),
                    )
                    .then((v) {
                  if (v == true) _loadSalaries();
                });
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryGreen,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                    horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Create Salary Slip',
                  style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }

  // ──────────────────────────────────────────────
  // Shared Widgets
  // ──────────────────────────────────────────────
  Widget _buildErrorView(String message, VoidCallback onRetry) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                color: const Color(0xFFFEE2E2),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.error_outline_rounded,
                  color: Color(0xFFDC2626), size: 36),
            ),
            const SizedBox(height: 16),
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: _textGrey, fontSize: 13)),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: onRetry,
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryGreen,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  // ──────────────────────────────────────────────
  // Advance Summary Dialog
  // ──────────────────────────────────────────────
  Future<void> _showAdvanceSummaryDialog(Map<String, dynamic> laborer) async {
    final id = laborer['id'] is int
        ? laborer['id'] as int
        : int.parse(laborer['id'].toString());
    final name = laborer['name'] ?? 'Worker';

    showDialog(
      context: context,
      builder: (ctx) => FutureBuilder<Map<String, dynamic>>(
        future: AuthService.getLaborerAdvanceSummary(id),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const AlertDialog(
              backgroundColor: Colors.white,
              content: SizedBox(
                height: 100,
                child: Center(
                  child: CircularProgressIndicator(color: _primaryGreen),
                ),
              ),
            );
          }

          final data = snapshot.data?['data'];
          final totalAdvance = data?['total_advance'] ?? '0.00';
          final count = data?['advance_count'] ?? 0;

          return AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20)),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _accent.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.account_balance_wallet_rounded,
                      color: _primaryGreen, size: 22),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name,
                          style: const TextStyle(
                              color: _textDark,
                              fontSize: 16,
                              fontWeight: FontWeight.w700)),
                      const Text('Advance Summary',
                          style: TextStyle(
                              color: _textGrey, fontSize: 11)),
                    ],
                  ),
                ),
              ],
            ),
            content: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _bg,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Total Outstanding Advance',
                      style: TextStyle(color: _textGrey, fontSize: 12)),
                  const SizedBox(height: 6),
                  Text('₹$totalAdvance',
                      style: const TextStyle(
                          color: _primaryGreen,
                          fontSize: 32,
                          fontWeight: FontWeight.w900)),
                  const SizedBox(height: 8),
                  Text('$count advance record(s) on file',
                      style: const TextStyle(
                          color: _textGrey, fontSize: 12)),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close',
                    style: TextStyle(color: _textGrey)),
              ),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.of(context)
                      .push(
                    MaterialPageRoute(
                      builder: (_) => LaborSalaryRegisterScreen(
                        farm: widget.farm,
                        preselectedLaborer: laborer,
                      ),
                    ),
                  )
                      .then((v) {
                    if (v == true) _loadSalaries();
                  });
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primaryGreen,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                icon: const Icon(Icons.receipt_long_rounded, size: 16),
                label: const Text('Create Salary Slip'),
              ),
            ],
          );
        },
      ),
    );
  }
}
