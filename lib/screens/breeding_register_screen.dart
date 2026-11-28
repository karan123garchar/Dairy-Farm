import 'package:flutter/material.dart';
import '../services/auth_service.dart';

class BreedingRegisterScreen extends StatefulWidget {
  final Map<String, dynamic>? preselectedFarm;
  final Map<String, dynamic>? preselectedFemaleAnimal;

  const BreedingRegisterScreen({
    super.key,
    this.preselectedFarm,
    this.preselectedFemaleAnimal,
  });

  @override
  State<BreedingRegisterScreen> createState() => _BreedingRegisterScreenState();
}

class _BreedingRegisterScreenState extends State<BreedingRegisterScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();

  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  // Controllers
  final _technicianCtrl = TextEditingController(text: 'Dr. Patel');
  final _semenCodeCtrl = TextEditingController(text: 'GIR-2026-001');
  final _notesCtrl = TextEditingController();

  // Selection state
  int? _selectedFarmId;
  String? _selectedFarmName;
  int? _selectedFemaleId;
  int? _selectedMaleId;
  String _selectedMethod = 'artificial_insemination'; // or 'natural'
  String _selectedResult = 'pending'; // 'pending', 'successful', 'unsuccessful'

  DateTime _breedingDate = DateTime.now();
  DateTime? _expectedHeatDate;
  DateTime? _pregnancyCheckDate;

  // Data lists
  List<dynamic> _farms = [];
  List<dynamic> _femaleAnimals = [];
  List<dynamic> _maleAnimals = [];

  bool _isLoading = true;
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

    // Auto-calculate +21 days for expected heat date, and +25 days for pregnancy check
    _expectedHeatDate = _breedingDate.add(const Duration(days: 21));
    _pregnancyCheckDate = _breedingDate.add(const Duration(days: 25));

    if (widget.preselectedFarm != null) {
      _selectedFarmId = widget.preselectedFarm!['id'] is int
          ? widget.preselectedFarm!['id'] as int
          : int.tryParse(widget.preselectedFarm!['id'].toString());
      _selectedFarmName = widget.preselectedFarm!['name']?.toString();
    }

    if (widget.preselectedFemaleAnimal != null) {
      _selectedFemaleId = widget.preselectedFemaleAnimal!['id'] is int
          ? widget.preselectedFemaleAnimal!['id'] as int
          : int.tryParse(widget.preselectedFemaleAnimal!['id'].toString());
    }

    _loadInitialData();
  }

  @override
  void dispose() {
    _animController.dispose();
    _technicianCtrl.dispose();
    _semenCodeCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    setState(() => _isLoading = true);

    try {
      // 1. Load farms if not provided
      if (_selectedFarmId == null) {
        final farmRes = await AuthService.getFarms();
        if (farmRes['success'] == true && farmRes['data'] != null) {
          final data = farmRes['data'];
          if (data is List) {
            _farms = data;
          } else if (data is Map) {
            _farms = data['farms'] ?? data['data'] ?? [];
          }
          if (_farms.isNotEmpty) {
            _selectedFarmId = _farms.first['id'] is int
                ? _farms.first['id'] as int
                : int.tryParse(_farms.first['id'].toString());
            _selectedFarmName = _farms.first['name']?.toString();
          }
        }
      }

      // 2. Load animals for the farm to filter females & males
      await _loadAnimalsForFarm(_selectedFarmId);
    } catch (_) {
      // Graceful fallback
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadAnimalsForFarm(int? farmId) async {
    if (farmId == null) return;

    final animalRes = await AuthService.getAnimals(farmId: farmId);
    if (animalRes['success'] == true && animalRes['data'] is List) {
      final list = animalRes['data'] as List;

      final females = list.where((a) {
        final g = a['gender']?.toString().toLowerCase();
        return g == 'female';
      }).toList();

      final males = list.where((a) {
        final g = a['gender']?.toString().toLowerCase();
        return g == 'male';
      }).toList();

      setState(() {
        _femaleAnimals = females;
        _maleAnimals = males;

        if (_femaleAnimals.isNotEmpty) {
          final match = _femaleAnimals.any(
            (f) => f['id'].toString() == _selectedFemaleId.toString(),
          );
          if (!match) {
            _selectedFemaleId = _femaleAnimals.first['id'] is int
                ? _femaleAnimals.first['id'] as int
                : int.tryParse(_femaleAnimals.first['id'].toString());
          }
        } else {
          _selectedFemaleId = null;
        }

        if (_maleAnimals.isNotEmpty) {
          _selectedMaleId = _maleAnimals.first['id'] is int
              ? _maleAnimals.first['id'] as int
              : int.tryParse(_maleAnimals.first['id'].toString());
        } else {
          _selectedMaleId = null;
        }
      });
    }
  }

  String _formatDate(DateTime dt) {
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }

  Future<void> _pickDate(int type) async {
    // 0 = breedingDate, 1 = expectedHeatDate, 2 = pregnancyCheckDate
    DateTime initDate = _breedingDate;
    if (type == 1) initDate = _expectedHeatDate ?? _breedingDate.add(const Duration(days: 21));
    if (type == 2) initDate = _pregnancyCheckDate ?? _breedingDate.add(const Duration(days: 25));

    final picked = await showDatePicker(
      context: context,
      initialDate: initDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFF43E97B),
              onPrimary: Colors.black,
              surface: Color(0xFF1A1A2E),
              onSurface: Colors.white,
            ),
            dialogTheme: const DialogThemeData(
              backgroundColor: Color(0xFF16213E),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        if (type == 0) {
          _breedingDate = picked;
          _expectedHeatDate = picked.add(const Duration(days: 21));
          _pregnancyCheckDate = picked.add(const Duration(days: 25));
        } else if (type == 1) {
          _expectedHeatDate = picked;
        } else if (type == 2) {
          _pregnancyCheckDate = picked;
        }
      });
    }
  }

  Future<void> _submitRecord() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedFarmId == null) {
      _showSnackBar('Please select a farm.', isError: true);
      return;
    }

    if (_selectedFemaleId == null) {
      _showSnackBar(
          'Please select a female animal. If none exist, register one first.',
          isError: true);
      return;
    }

    setState(() => _isSubmitting = true);

    final res = await AuthService.createBreedingRecord(
      farmId: _selectedFarmId!,
      femaleAnimalId: _selectedFemaleId!,
      maleAnimalId: _selectedMethod == 'natural' ? _selectedMaleId : null,
      breedingDate: _formatDate(_breedingDate),
      breedingMethod: _selectedMethod,
      technicianName: _selectedMethod == 'artificial_insemination'
          ? _technicianCtrl.text.trim()
          : null,
      semenCode: _selectedMethod == 'artificial_insemination'
          ? _semenCodeCtrl.text.trim()
          : null,
      expectedHeatDate: _expectedHeatDate != null
          ? _formatDate(_expectedHeatDate!)
          : null,
      pregnancyCheckDate: _pregnancyCheckDate != null
          ? _formatDate(_pregnancyCheckDate!)
          : null,
      result: _selectedResult,
      notes: _notesCtrl.text.trim(),
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (res['success'] == true) {
      _showSnackBar(
        res['message'] ?? 'Breeding record created successfully!',
        isError: false,
      );
      await Future.delayed(const Duration(milliseconds: 600));
      if (!mounted) return;
      Navigator.of(context).pop(res['data']);
    } else {
      String msg = res['message'] ?? 'Failed to create breeding record.';
      if (res['errors'] != null && res['errors'] is Map) {
        final errs = res['errors'] as Map;
        if (errs.isNotEmpty) {
          final first = errs.values.first;
          msg = first is List ? first.first.toString() : first.toString();
        }
      }
      _showSnackBar(msg, isError: true);
    }
  }

  void _showSnackBar(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(color: Colors.white)),
        backgroundColor:
            isError ? const Color(0xFFE53E3E) : const Color(0xFF38A169),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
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
            colors: [
              Color(0xFF0F0F1A),
              Color(0xFF0D1F0D),
              Color(0xFF0F1E1A),
            ],
          ),
        ),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnim,
            child: Column(
              children: [
                // ── Top Header ──
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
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
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Record Breeding',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'Insemination & heat cycle log',
                              style: TextStyle(
                                color: Colors.white54,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // ── Body Form ──
                Expanded(
                  child: _isLoading
                      ? const Center(
                          child: CircularProgressIndicator(
                              color: Color(0xFF43E97B)),
                        )
                      : SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // ── Farm Banner ──
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        const Color(0xFF667EEA)
                                            .withValues(alpha: 0.15),
                                        const Color(0xFF764BA2)
                                            .withValues(alpha: 0.08),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: const Color(0xFF667EEA)
                                          .withValues(alpha: 0.3),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF667EEA)
                                              .withValues(alpha: 0.2),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                            Icons.agriculture_rounded,
                                            color: Color(0xFF667EEA),
                                            size: 22),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'FARM',
                                              style: TextStyle(
                                                color: Color(0xFF667EEA),
                                                fontSize: 10,
                                                fontWeight: FontWeight.w700,
                                                letterSpacing: 0.8,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              _selectedFarmName ??
                                                  (widget.preselectedFarm !=
                                                          null
                                                      ? widget.preselectedFarm![
                                                          'name']
                                                      : 'My Farm'),
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 16,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (widget.preselectedFarm == null &&
                                          _farms.length > 1)
                                        PopupMenuButton<int>(
                                          icon: const Icon(
                                              Icons.swap_horiz_rounded,
                                              color: Color(0xFF667EEA)),
                                          color: const Color(0xFF1A1A2E),
                                          onSelected: (id) {
                                            final found = _farms.firstWhere(
                                              (f) =>
                                                  f['id'].toString() ==
                                                  id.toString(),
                                              orElse: () => null,
                                            );
                                            setState(() {
                                              _selectedFarmId = id;
                                              _selectedFarmName =
                                                  found?['name'];
                                            });
                                            _loadAnimalsForFarm(id);
                                          },
                                          itemBuilder: (context) {
                                            return _farms.map((f) {
                                              final fid = f['id'] is int
                                                  ? f['id'] as int
                                                  : int.parse(f['id'].toString());
                                              return PopupMenuItem<int>(
                                                value: fid,
                                                child: Text(
                                                  f['name'] ?? 'Farm #$fid',
                                                  style: const TextStyle(
                                                      color: Colors.white),
                                                ),
                                              );
                                            }).toList();
                                          },
                                        ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 20),

                                // ── Cattle Selection Section ──
                                _sectionHeader('Animal Information',
                                    const Color(0xFF43E97B)),
                                const SizedBox(height: 12),
                                _buildCard([
                                  // Female Animal Dropdown
                                  const Text('Female Animal (Mother) *',
                                      style: TextStyle(
                                          color: Colors.white70,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w500)),
                                  const SizedBox(height: 6),
                                  _femaleAnimals.isEmpty
                                      ? Container(
                                          padding: const EdgeInsets.all(12),
                                          decoration: BoxDecoration(
                                            color: Colors.white
                                                .withValues(alpha: 0.03),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            border: Border.all(
                                                color: Colors.white12),
                                          ),
                                          child: const Row(
                                            children: [
                                              Icon(Icons.info_outline_rounded,
                                                  color: Color(0xFFED8936),
                                                  size: 18),
                                              SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  'No female animals registered on this farm yet. Please add a female cow/buffalo first.',
                                                  style: TextStyle(
                                                      color: Colors.white70,
                                                      fontSize: 12),
                                                ),
                                              ),
                                            ],
                                          ),
                                        )
                                      : Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 12),
                                          decoration: BoxDecoration(
                                            color: Colors.white
                                                .withValues(alpha: 0.05),
                                            borderRadius:
                                                BorderRadius.circular(11),
                                            border: Border.all(
                                                color: Colors.white
                                                    .withValues(alpha: 0.1)),
                                          ),
                                          child: DropdownButtonHideUnderline(
                                            child: DropdownButton<int>(
                                              value: _selectedFemaleId,
                                              isExpanded: true,
                                              dropdownColor:
                                                  const Color(0xFF1A1A2E),
                                              items: _femaleAnimals.map((a) {
                                                final aid = a['id'] is int
                                                    ? a['id'] as int
                                                    : int.parse(
                                                        a['id'].toString());
                                                final tag = a['tag_number'] ??
                                                    'Tag #$aid';
                                                final name = a['name'] ?? '';
                                                return DropdownMenuItem<int>(
                                                  value: aid,
                                                  child: Text(
                                                    name.isNotEmpty
                                                        ? '$tag • $name (Female)'
                                                        : '$tag (Female)',
                                                    style: const TextStyle(
                                                        color: Colors.white),
                                                  ),
                                                );
                                              }).toList(),
                                              onChanged: (val) => setState(
                                                  () => _selectedFemaleId = val),
                                            ),
                                          ),
                                        ),
                                ]),
                                const SizedBox(height: 20),

                                // ── Breeding Method Section ──
                                _sectionHeader('Breeding Method',
                                    const Color(0xFF38F9D7)),
                                const SizedBox(height: 12),
                                _buildCard([
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _buildMethodPill(
                                          'artificial_insemination',
                                          'Artificial (AI)',
                                          Icons.biotech_rounded,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: _buildMethodPill(
                                          'natural',
                                          'Natural Mating',
                                          Icons.favorite_rounded,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),

                                  if (_selectedMethod ==
                                      'artificial_insemination') ...[
                                    _buildField(
                                      controller: _semenCodeCtrl,
                                      label: 'Semen Code (e.g. GIR-2026-001)',
                                      icon: Icons.science_outlined,
                                    ),
                                    const SizedBox(height: 14),
                                    _buildField(
                                      controller: _technicianCtrl,
                                      label: 'Technician Name (e.g. Dr. Patel)',
                                      icon: Icons.medical_services_outlined,
                                    ),
                                  ] else ...[
                                    const Text('Male Animal (Bull / Sire) *',
                                        style: TextStyle(
                                            color: Colors.white70,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w500)),
                                    const SizedBox(height: 6),
                                    _maleAnimals.isEmpty
                                        ? const Text(
                                            'No male animals available on this farm.',
                                            style: TextStyle(
                                                color: Colors.white38,
                                                fontSize: 12),
                                          )
                                        : Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 12),
                                            decoration: BoxDecoration(
                                              color: Colors.white
                                                  .withValues(alpha: 0.05),
                                              borderRadius:
                                                  BorderRadius.circular(11),
                                              border: Border.all(
                                                  color: Colors.white
                                                      .withValues(alpha: 0.1)),
                                            ),
                                            child: DropdownButtonHideUnderline(
                                              child: DropdownButton<int>(
                                                value: _selectedMaleId,
                                                isExpanded: true,
                                                dropdownColor:
                                                    const Color(0xFF1A1A2E),
                                                items: _maleAnimals.map((a) {
                                                  final aid = a['id'] is int
                                                      ? a['id'] as int
                                                      : int.parse(
                                                          a['id'].toString());
                                                  final tag =
                                                      a['tag_number'] ?? 'Sire';
                                                  final name = a['name'] ?? '';
                                                  return DropdownMenuItem<int>(
                                                    value: aid,
                                                    child: Text(
                                                      name.isNotEmpty
                                                          ? '$tag • $name (Male)'
                                                          : '$tag (Male)',
                                                      style: const TextStyle(
                                                          color: Colors.white),
                                                    ),
                                                  );
                                                }).toList(),
                                                onChanged: (val) => setState(
                                                    () => _selectedMaleId = val),
                                              ),
                                            ),
                                          ),
                                  ],
                                ]),
                                const SizedBox(height: 20),

                                // ── Dates & Timeline ──
                                _sectionHeader('Dates & Timeline',
                                    const Color(0xFF667EEA)),
                                const SizedBox(height: 12),
                                _buildCard([
                                  // Breeding Date
                                  _buildDateTile(
                                    label: 'Breeding Date *',
                                    date: _breedingDate,
                                    icon: Icons.calendar_today_rounded,
                                    onTap: () => _pickDate(0),
                                  ),
                                  const SizedBox(height: 14),

                                  Row(
                                    children: [
                                      Expanded(
                                        child: _buildDateTile(
                                          label: 'Expected Heat Date (+21d)',
                                          date: _expectedHeatDate,
                                          icon: Icons.alarm_rounded,
                                          onTap: () => _pickDate(1),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: _buildDateTile(
                                          label: 'Pregnancy Check Date',
                                          date: _pregnancyCheckDate,
                                          icon: Icons.verified_user_outlined,
                                          onTap: () => _pickDate(2),
                                        ),
                                      ),
                                    ],
                                  ),
                                ]),
                                const SizedBox(height: 20),

                                // ── Result & Status ──
                                _sectionHeader(
                                    'Result Status', const Color(0xFFED8936)),
                                const SizedBox(height: 12),
                                _buildCard([
                                  Row(
                                    children: [
                                      _buildResultPill('pending', 'Pending',
                                          const Color(0xFFED8936)),
                                      const SizedBox(width: 8),
                                      _buildResultPill('successful',
                                          'Successful', const Color(0xFF43E97B)),
                                      const SizedBox(width: 8),
                                      _buildResultPill('unsuccessful',
                                          'Unsuccessful', const Color(0xFFE53E3E)),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  _buildField(
                                    controller: _notesCtrl,
                                    label:
                                        'Notes (e.g. Artificial insemination completed)',
                                    icon: Icons.notes_rounded,
                                    maxLines: 2,
                                  ),
                                ]),
                                const SizedBox(height: 28),

                                // ── Submit Button ──
                                Container(
                                  width: double.infinity,
                                  height: 54,
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color(0xFF43E97B),
                                        Color(0xFF38F9D7),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(16),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFF43E97B)
                                            .withValues(alpha: 0.35),
                                        blurRadius: 18,
                                        offset: const Offset(0, 6),
                                      ),
                                    ],
                                  ),
                                  child: Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      onTap: _isSubmitting
                                          ? null
                                          : _submitRecord,
                                      borderRadius: BorderRadius.circular(16),
                                      child: Center(
                                        child: _isSubmitting
                                            ? const SizedBox(
                                                width: 22,
                                                height: 22,
                                                child:
                                                    CircularProgressIndicator(
                                                  color: Colors.black87,
                                                  strokeWidth: 2.5,
                                                ),
                                              )
                                            : const Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                children: [
                                                  Icon(Icons.save_rounded,
                                                      color: Color(0xFF0F1E1A),
                                                      size: 22),
                                                  SizedBox(width: 8),
                                                  Text(
                                                    'Save Breeding Record',
                                                    style: TextStyle(
                                                      color: Color(0xFF0F1E1A),
                                                      fontSize: 16,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      letterSpacing: 0.3,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 40),
                              ],
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Helper Widgets ──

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

  Widget _buildMethodPill(String value, String label, IconData icon) {
    final isSelected = _selectedMethod == value;
    return GestureDetector(
      onTap: () => setState(() => _selectedMethod = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF43E97B).withValues(alpha: 0.2)
              : Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF43E97B)
                : Colors.white.withValues(alpha: 0.1),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                color: isSelected
                    ? const Color(0xFF43E97B)
                    : Colors.white60,
                size: 18),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.white60,
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultPill(String value, String label, Color color) {
    final isSelected = _selectedResult == value;
    return GestureDetector(
      onTap: () => setState(() => _selectedResult = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: 0.25)
              : Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? color : Colors.white.withValues(alpha: 0.1),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? color : Colors.white60,
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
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
          Text(label,
              style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 11,
                  fontWeight: FontWeight.w500)),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(11),
              border:
                  Border.all(color: Colors.white.withValues(alpha: 0.1)),
            ),
            child: Row(
              children: [
                Icon(icon, color: const Color(0xFF43E97B), size: 18),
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

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                color: Colors.white70,
                fontSize: 11,
                fontWeight: FontWeight.w500)),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          style: const TextStyle(color: Colors.white, fontSize: 14),
          decoration: InputDecoration(
            prefixIcon: Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Icon(icon, color: const Color(0xFF43E97B), size: 18),
            ),
            prefixIconConstraints:
                const BoxConstraints(minWidth: 40, minHeight: 40),
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.05),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide:
                  BorderSide(color: Colors.white.withValues(alpha: 0.1)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide:
                  BorderSide(color: Colors.white.withValues(alpha: 0.1)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide:
                  const BorderSide(color: Color(0xFF43E97B), width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}
