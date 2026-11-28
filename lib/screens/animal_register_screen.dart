import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import 'animal_types_breeds_screen.dart';

class AnimalRegisterScreen extends StatefulWidget {
  final Map<String, dynamic>? preselectedFarm;

  const AnimalRegisterScreen({super.key, this.preselectedFarm});

  @override
  State<AnimalRegisterScreen> createState() => _AnimalRegisterScreenState();
}

class _AnimalRegisterScreenState extends State<AnimalRegisterScreen>
    with SingleTickerProviderStateMixin {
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

    if (widget.preselectedFarm != null) {
      _selectedFarmId = widget.preselectedFarm!['id'] is int
          ? widget.preselectedFarm!['id']
          : int.tryParse(widget.preselectedFarm!['id'].toString());
      _selectedFarmName = widget.preselectedFarm!['name']?.toString();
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

  Future<void> _loadInitialData() async {
    setState(() => _isLoadingData = true);

    try {
      // 1. Load Farms if not pre-selected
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
                ? _farms.first['id']
                : int.tryParse(_farms.first['id'].toString());
            _selectedFarmName = _farms.first['name']?.toString();
          }
        }
      }

      // 2. Load Animal Types
      final typesRes = await AuthService.getAnimalTypes();
      if (typesRes['success'] == true &&
          typesRes['data'] is List &&
          (typesRes['data'] as List).isNotEmpty) {
        _animalTypes = typesRes['data'];
      } else {
        // Fallback default animal types
        _animalTypes = [
          {'id': 1, 'name': 'Cow'},
          {'id': 2, 'name': 'Buffalo'},
          {'id': 3, 'name': 'Goat'},
          {'id': 4, 'name': 'Sheep'},
        ];
      }

      // Select first animal type by default
      if (_animalTypes.isNotEmpty) {
        _selectedAnimalTypeId = _animalTypes.first['id'] is int
            ? _animalTypes.first['id']
            : int.tryParse(_animalTypes.first['id'].toString());
      }

      // 3. Load Breeds
      final breedsRes = await AuthService.getBreeds();
      if (breedsRes['success'] == true &&
          breedsRes['data'] is List &&
          (breedsRes['data'] as List).isNotEmpty) {
        _allBreeds = breedsRes['data'];
      } else {
        // Fallback breeds
        _allBreeds = [
          {'id': 1, 'animal_type_id': 1, 'name': 'Gir'},
          {'id': 2, 'animal_type_id': 1, 'name': 'Kankrej'},
          {'id': 3, 'animal_type_id': 1, 'name': 'Holstein Friesian (HF)'},
          {'id': 4, 'animal_type_id': 1, 'name': 'Jersey'},
          {'id': 5, 'animal_type_id': 2, 'name': 'Murrah'},
          {'id': 6, 'animal_type_id': 2, 'name': 'Jaffarabadi'},
          {'id': 7, 'animal_type_id': 2, 'name': 'Mehsana'},
        ];
      }

      _filterBreeds();
    } catch (_) {
      // In case of error, set fallback safe defaults
      _animalTypes = [
        {'id': 1, 'name': 'Cow'},
        {'id': 2, 'name': 'Buffalo'},
      ];
      _selectedAnimalTypeId = 1;
      _allBreeds = [
        {'id': 1, 'animal_type_id': 1, 'name': 'Gir'},
        {'id': 2, 'animal_type_id': 1, 'name': 'Kankrej'},
      ];
      _filterBreeds();
    } finally {
      if (mounted) setState(() => _isLoadingData = false);
    }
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
        _selectedBreedId = _filteredBreeds.first['id'] is int
            ? _filteredBreeds.first['id']
            : int.tryParse(_filteredBreeds.first['id'].toString());
      }
    } else {
      _selectedBreedId = null;
    }
  }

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
        if (isDob) {
          _dateOfBirth = picked;
        } else {
          _purchaseDate = picked;
        }
      });
    }
  }

  String _formatDate(DateTime dt) {
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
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

      // Give a tiny delay for snackbar, then pop or navigate
      await Future.delayed(const Duration(milliseconds: 600));
      if (!mounted) return;

      // Offer choice or pop back with created data
      Navigator.of(context).pop(createdAnimal);
    } else {
      String errMsg = result['message'] ?? 'Failed to create animal.';
      if (result['errors'] != null && result['errors'] is Map) {
        final errors = result['errors'] as Map;
        if (errors.isNotEmpty) {
          final firstVal = errors.values.first;
          if (firstVal is List && firstVal.isNotEmpty) {
            errMsg = firstVal.first.toString();
          } else {
            errMsg = firstVal.toString();
          }
        }
      }
      _showSnackBar(errMsg, isError: true);
    }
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
        backgroundColor:
            isError ? const Color(0xFFE53E3E) : const Color(0xFF38A169),
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final farmTitle = _selectedFarmName ??
        (widget.preselectedFarm != null
            ? widget.preselectedFarm!['name']
            : 'Farm');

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

                // ── Body ──
                Expanded(
                  child: _isLoadingData
                      ? const Center(
                          child: CircularProgressIndicator(
                            color: Color(0xFF43E97B),
                            strokeWidth: 2.5,
                          ),
                        )
                      : SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // ── Farm Info Banner ──
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        const Color(0xFF43E97B)
                                            .withValues(alpha: 0.15),
                                        const Color(0xFF38F9D7)
                                            .withValues(alpha: 0.08),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: const Color(0xFF43E97B)
                                          .withValues(alpha: 0.3),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF43E97B)
                                              .withValues(alpha: 0.2),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                            Icons.agriculture_rounded,
                                            color: Color(0xFF43E97B),
                                            size: 22),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'TARGET FARM',
                                              style: TextStyle(
                                                color: Color(0xFF43E97B),
                                                fontSize: 10,
                                                fontWeight: FontWeight.w700,
                                                letterSpacing: 0.8,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              farmTitle ?? 'My Farm',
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
                                              color: Color(0xFF43E97B)),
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

                                // ── Basic Identity Section ──
                                _sectionHeader('Animal Identity',
                                    const Color(0xFF43E97B)),
                                const SizedBox(height: 12),
                                _buildCard([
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

                                  // Name
                                  _buildField(
                                    controller: _nameCtrl,
                                    label: 'Animal Name (e.g. Gauri)',
                                    icon: Icons.pets_rounded,
                                  ),
                                  const SizedBox(height: 14),

                                  // Animal Type Dropdown
                                  _buildDropdown(
                                    label: 'Animal Type *',
                                    icon: Icons.category_rounded,
                                    trailingAction: GestureDetector(
                                      onTap: () async {
                                        await Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                const AnimalTypesBreedsScreen(
                                                    initialTabIndex: 0),
                                          ),
                                        );
                                        _loadInitialData();
                                      },
                                      child: const Row(
                                        children: [
                                          Icon(Icons.add_circle_outline_rounded,
                                              color: Color(0xFF43E97B),
                                              size: 13),
                                          SizedBox(width: 4),
                                          Text('Manage / Add',
                                              style: TextStyle(
                                                  color: Color(0xFF43E97B),
                                                  fontSize: 11,
                                                  fontWeight:
                                                      FontWeight.w600)),
                                        ],
                                      ),
                                    ),
                                    value: _selectedAnimalTypeId,
                                    items: _animalTypes.map((t) {
                                      final id = t['id'] is int
                                          ? t['id'] as int
                                          : int.parse(t['id'].toString());
                                      return DropdownMenuItem<int>(
                                        value: id,
                                        child: Text(
                                          t['name'] ?? 'Unknown',
                                          style: const TextStyle(
                                              color: Colors.white),
                                        ),
                                      );
                                    }).toList(),
                                    onChanged: (val) {
                                      setState(() {
                                        _selectedAnimalTypeId = val;
                                        _filterBreeds();
                                      });
                                    },
                                  ),
                                  const SizedBox(height: 14),

                                  // Breed Dropdown
                                  _buildDropdown(
                                    label: 'Breed',
                                    icon: Icons.auto_awesome_rounded,
                                    trailingAction: GestureDetector(
                                      onTap: () async {
                                        await Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                const AnimalTypesBreedsScreen(
                                                    initialTabIndex: 1),
                                          ),
                                        );
                                        _loadInitialData();
                                      },
                                      child: const Row(
                                        children: [
                                          Icon(Icons.add_circle_outline_rounded,
                                              color: Color(0xFF38F9D7),
                                              size: 13),
                                          SizedBox(width: 4),
                                          Text('Manage / Add',
                                              style: TextStyle(
                                                  color: Color(0xFF38F9D7),
                                                  fontSize: 11,
                                                  fontWeight:
                                                      FontWeight.w600)),
                                        ],
                                      ),
                                    ),
                                    value: _selectedBreedId,
                                    items: _filteredBreeds.map((b) {
                                      final id = b['id'] is int
                                          ? b['id'] as int
                                          : int.parse(b['id'].toString());
                                      return DropdownMenuItem<int>(
                                        value: id,
                                        child: Text(
                                          b['name'] ?? 'Unknown',
                                          style: const TextStyle(
                                              color: Colors.white),
                                        ),
                                      );
                                    }).toList(),
                                    onChanged: (val) {
                                      setState(() => _selectedBreedId = val);
                                    },
                                  ),
                                ]),
                                const SizedBox(height: 20),

                                // ── Physical Attributes & Gender ──
                                _sectionHeader('Characteristics',
                                    const Color(0xFF38F9D7)),
                                const SizedBox(height: 12),
                                _buildCard([
                                  // Gender Pill Selector
                                  const Text(
                                    'Gender *',
                                    style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500),
                                  ),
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
                                          keyboardType: const TextInputType
                                              .numberWithOptions(
                                              decimal: true),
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
                                ]),
                                const SizedBox(height: 20),

                                // ── Dates & Financials ──
                                _sectionHeader(
                                    'Dates & Purchase', const Color(0xFF667EEA)),
                                const SizedBox(height: 12),
                                _buildCard([
                                  Row(
                                    children: [
                                      // Date of Birth
                                      Expanded(
                                        child: _buildDateTile(
                                          label: 'Date of Birth',
                                          date: _dateOfBirth,
                                          icon: Icons.cake_outlined,
                                          onTap: () =>
                                              _pickDate(isDob: true),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      // Purchase Date
                                      Expanded(
                                        child: _buildDateTile(
                                          label: 'Purchase Date',
                                          date: _purchaseDate,
                                          icon: Icons.calendar_today_rounded,
                                          onTap: () =>
                                              _pickDate(isDob: false),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),

                                  // Purchase Price
                                  _buildField(
                                    controller: _priceCtrl,
                                    label: 'Purchase Price (₹)',
                                    icon: Icons.currency_rupee_rounded,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                            decimal: true),
                                  ),
                                  const SizedBox(height: 14),

                                  // Status Pills
                                  const Text(
                                    'Status',
                                    style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      _buildStatusPill(
                                          'active', 'Active', const Color(0xFF43E97B)),
                                      const SizedBox(width: 8),
                                      _buildStatusPill(
                                          'sold', 'Sold', const Color(0xFFED8936)),
                                      const SizedBox(width: 8),
                                      _buildStatusPill('deceased', 'Deceased',
                                          const Color(0xFFE53E3E)),
                                    ],
                                  ),
                                ]),
                                const SizedBox(height: 20),

                                // ── Additional Notes ──
                                _sectionHeader('Notes & Remarks',
                                    const Color(0xFFED8936)),
                                const SizedBox(height: 12),
                                _buildCard([
                                  _buildField(
                                    controller: _notesCtrl,
                                    label: 'Notes (e.g. Healthy Gir cow, vaccinated)',
                                    icon: Icons.notes_rounded,
                                    maxLines: 3,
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
                                          : _submitAnimal,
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
                                                  Icon(
                                                    Icons.add_circle_outline_rounded,
                                                    color: Color(0xFF0F1E1A),
                                                    size: 22,
                                                  ),
                                                  SizedBox(width: 8),
                                                  Text(
                                                    'Register Animal',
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
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: 0.2)
              : Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? color
                : Colors.white.withValues(alpha: 0.1),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                color: isSelected ? color : Colors.white60, size: 18),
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
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: 0.25)
              : Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? color
                : Colors.white.withValues(alpha: 0.1),
            width: isSelected ? 1.5 : 1,
          ),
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
            Text(label,
                style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    fontWeight: FontWeight.w500)),
            if (trailingAction != null) trailingAction,
          ],
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<int>(
              value: value,
              isExpanded: true,
              dropdownColor: const Color(0xFF1A1A2E),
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
        Text(label,
            style: const TextStyle(
                color: Colors.white70,
                fontSize: 11,
                fontWeight: FontWeight.w500)),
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
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: const BorderSide(color: Color(0xFFE53E3E)),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide:
                  const BorderSide(color: Color(0xFFE53E3E), width: 1.5),
            ),
            errorStyle:
                const TextStyle(color: Color(0xFFFC8181), fontSize: 11),
          ),
        ),
      ],
    );
  }
}
