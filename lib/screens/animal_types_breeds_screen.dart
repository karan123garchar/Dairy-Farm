import 'package:flutter/material.dart';
import '../services/auth_service.dart';

class AnimalTypesBreedsScreen extends StatefulWidget {
  final int initialTabIndex;

  const AnimalTypesBreedsScreen({super.key, this.initialTabIndex = 0});

  @override
  State<AnimalTypesBreedsScreen> createState() =>
      _AnimalTypesBreedsScreenState();
}

class _AnimalTypesBreedsScreenState extends State<AnimalTypesBreedsScreen>
    with SingleTickerProviderStateMixin {
  static const Color _primaryGreen = Color(0xFF0C3823);
  static const Color _accentGreen = Color(0xFF2D6A4F);
  static const Color _bg = Color(0xFFEFF6F1);
  static const Color _border = Color(0xFFE5E7EB);

  late TabController _tabController;

  List<dynamic> _animalTypes = [];
  List<dynamic> _breeds = [];
  List<dynamic> _filteredBreeds = [];

  bool _isLoadingTypes = true;
  bool _isLoadingBreeds = true;

  int? _selectedTypeFilter; // null = all

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTabIndex,
    );
    _loadTypes();
    _loadBreeds();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadTypes() async {
    setState(() => _isLoadingTypes = true);
    final res = await AuthService.getAnimalTypes();
    if (!mounted) return;
    if (res['success'] == true && res['data'] is List) {
      setState(() {
        _animalTypes = res['data'];
        _isLoadingTypes = false;
      });
    } else {
      setState(() => _isLoadingTypes = false);
    }
  }

  Future<void> _loadBreeds() async {
    setState(() => _isLoadingBreeds = true);
    final res = await AuthService.getBreeds();
    if (!mounted) return;
    if (res['success'] == true && res['data'] is List) {
      setState(() {
        _breeds = res['data'];
        _isLoadingBreeds = false;
      });
      _applyBreedFilter();
    } else {
      setState(() => _isLoadingBreeds = false);
    }
  }

  void _applyBreedFilter() {
    setState(() {
      if (_selectedTypeFilter == null) {
        _filteredBreeds = _breeds;
      } else {
        _filteredBreeds = _breeds.where((b) {
          final tid = b['animal_type_id'];
          return tid != null &&
              tid.toString() == _selectedTypeFilter.toString();
        }).toList();
      }
    });
  }

  // ──────────────────────────────────────────────
  // Dialog: Add / Edit Animal Type
  // ──────────────────────────────────────────────
  Future<void> _showAnimalTypeDialog([Map<String, dynamic>? existing]) async {
    final isEdit = existing != null;
    final nameCtrl =
        TextEditingController(text: existing?['name']?.toString() ?? '');
    final descCtrl =
        TextEditingController(text: existing?['description']?.toString() ?? '');
    bool status = existing?['status'] ?? true;
    bool isSaving = false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDlgState) {
          return AlertDialog(
            backgroundColor: Colors.white,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            title: Text(
              isEdit ? 'Edit Animal Type' : 'Add Animal Type',
              style: const TextStyle(
                  color: _primaryGreen, fontWeight: FontWeight.w800),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Name *',
                      style: TextStyle(
                          color: Color(0xFF374151),
                          fontSize: 12,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  TextField(
                    controller: nameCtrl,
                    style: const TextStyle(color: Color(0xFF111827)),
                    decoration: InputDecoration(
                      hintText: 'e.g. Cow, Buffalo, Goat',
                      hintStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                      filled: true,
                      fillColor: const Color(0xFFF9FAFB),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: _border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: _border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide:
                            const BorderSide(color: _accentGreen, width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text('Description',
                      style: TextStyle(
                          color: Color(0xFF374151),
                          fontSize: 12,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  TextField(
                    controller: descCtrl,
                    maxLines: 2,
                    style: const TextStyle(color: Color(0xFF111827)),
                    decoration: InputDecoration(
                      hintText: 'e.g. Dairy cow',
                      hintStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                      filled: true,
                      fillColor: const Color(0xFFF9FAFB),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: _border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: _border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide:
                            const BorderSide(color: _accentGreen, width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Checkbox(
                        value: status,
                        activeColor: _primaryGreen,
                        checkColor: Colors.white,
                        onChanged: (val) =>
                            setDlgState(() => status = val ?? true),
                      ),
                      const Text('Active',
                          style: TextStyle(
                              color: Color(0xFF374151),
                              fontWeight: FontWeight.w500)),
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child:
                    const Text('Cancel', style: TextStyle(color: Colors.grey)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primaryGreen,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: isSaving
                    ? null
                    : () async {
                        final name = nameCtrl.text.trim();
                        if (name.isEmpty) return;

                        setDlgState(() => isSaving = true);

                        Map<String, dynamic> res;
                        if (isEdit) {
                          final id = existing['id'] is int
                              ? existing['id'] as int
                              : int.parse(existing['id'].toString());
                          res = await AuthService.updateAnimalType(
                            id: id,
                            name: name,
                            description: descCtrl.text.trim(),
                            status: status,
                          );
                        } else {
                          res = await AuthService.createAnimalType(
                            name: name,
                            description: descCtrl.text.trim(),
                            status: status,
                          );
                        }

                        if (!ctx.mounted) return;
                        Navigator.of(ctx).pop();

                        if (res['success'] == true) {
                          _showSnackBar(
                              res['message'] ?? 'Saved successfully!',
                              isError: false);
                          _loadTypes();
                        } else {
                          _showSnackBar(res['message'] ?? 'Failed to save.',
                              isError: true);
                        }
                      },
                child: isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : Text(isEdit ? 'Update' : 'Create'),
              ),
            ],
          );
        },
      ),
    );
  }

  // ──────────────────────────────────────────────
  // Dialog: Add / Edit Breed
  // ──────────────────────────────────────────────
  Future<void> _showBreedDialog([Map<String, dynamic>? existing]) async {
    final isEdit = existing != null;
    final nameCtrl =
        TextEditingController(text: existing?['name']?.toString() ?? '');
    final descCtrl =
        TextEditingController(text: existing?['description']?.toString() ?? '');
    bool status = existing?['status'] ?? true;

    int? typeId;
    if (existing != null && existing['animal_type_id'] != null) {
      typeId = existing['animal_type_id'] is int
          ? existing['animal_type_id'] as int
          : int.tryParse(existing['animal_type_id'].toString());
    } else if (_selectedTypeFilter != null) {
      typeId = _selectedTypeFilter;
    } else if (_animalTypes.isNotEmpty) {
      typeId = _animalTypes.first['id'] is int
          ? _animalTypes.first['id'] as int
          : int.tryParse(_animalTypes.first['id'].toString());
    }

    bool isSaving = false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDlgState) {
          return AlertDialog(
            backgroundColor: Colors.white,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            title: Text(
              isEdit ? 'Edit Breed' : 'Add Breed',
              style: const TextStyle(
                  color: _primaryGreen, fontWeight: FontWeight.w800),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Animal Type *',
                      style: TextStyle(
                          color: Color(0xFF374151),
                          fontSize: 12,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF9FAFB),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _border),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<int>(
                        value: typeId,
                        isExpanded: true,
                        dropdownColor: Colors.white,
                        items: _animalTypes.map((t) {
                          final tid = t['id'] is int
                              ? t['id'] as int
                              : int.parse(t['id'].toString());
                          return DropdownMenuItem<int>(
                            value: tid,
                            child: Text(t['name'] ?? 'Type #$tid',
                                style:
                                    const TextStyle(color: Color(0xFF111827))),
                          );
                        }).toList(),
                        onChanged: (val) => setDlgState(() => typeId = val),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text('Breed Name *',
                      style: TextStyle(
                          color: Color(0xFF374151),
                          fontSize: 12,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  TextField(
                    controller: nameCtrl,
                    style: const TextStyle(color: Color(0xFF111827)),
                    decoration: InputDecoration(
                      hintText: 'e.g. Gir, Murrah, Jersey',
                      hintStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                      filled: true,
                      fillColor: const Color(0xFFF9FAFB),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: _border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: _border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide:
                            const BorderSide(color: _accentGreen, width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text('Description',
                      style: TextStyle(
                          color: Color(0xFF374151),
                          fontSize: 12,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  TextField(
                    controller: descCtrl,
                    maxLines: 2,
                    style: const TextStyle(color: Color(0xFF111827)),
                    decoration: InputDecoration(
                      hintText: 'e.g. Indian Gir cattle breed',
                      hintStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                      filled: true,
                      fillColor: const Color(0xFFF9FAFB),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: _border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: _border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide:
                            const BorderSide(color: _accentGreen, width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Checkbox(
                        value: status,
                        activeColor: _primaryGreen,
                        checkColor: Colors.white,
                        onChanged: (val) =>
                            setDlgState(() => status = val ?? true),
                      ),
                      const Text('Active',
                          style: TextStyle(
                              color: Color(0xFF374151),
                              fontWeight: FontWeight.w500)),
                    ],
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child:
                    const Text('Cancel', style: TextStyle(color: Colors.grey)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primaryGreen,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: isSaving
                    ? null
                    : () async {
                        final name = nameCtrl.text.trim();
                        if (name.isEmpty || typeId == null) return;

                        setDlgState(() => isSaving = true);

                        Map<String, dynamic> res;
                        if (isEdit) {
                          final id = existing['id'] is int
                              ? existing['id'] as int
                              : int.parse(existing['id'].toString());
                          res = await AuthService.updateBreed(
                            id: id,
                            animalTypeId: typeId!,
                            name: name,
                            description: descCtrl.text.trim(),
                            status: status,
                          );
                        } else {
                          res = await AuthService.createBreed(
                            animalTypeId: typeId!,
                            name: name,
                            description: descCtrl.text.trim(),
                            status: status,
                          );
                        }

                        if (!ctx.mounted) return;
                        Navigator.of(ctx).pop();

                        if (res['success'] == true) {
                          _showSnackBar(
                              res['message'] ?? 'Saved successfully!',
                              isError: false);
                          _loadBreeds();
                        } else {
                          _showSnackBar(
                              res['message'] ?? 'Failed to save breed.',
                              isError: true);
                        }
                      },
                child: isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : Text(isEdit ? 'Update' : 'Create'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _deleteAnimalType(int id, String name) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Animal Type',
            style: TextStyle(
                color: Color(0xFF111827), fontWeight: FontWeight.w700)),
        content: Text('Are you sure you want to delete "$name"?',
            style: const TextStyle(color: Color(0xFF4B5563))),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final res = await AuthService.deleteAnimalType(id);
      if (res['success'] == true) {
        _showSnackBar('Animal type deleted successfully.', isError: false);
        _loadTypes();
      } else {
        _showSnackBar(res['message'] ?? 'Failed to delete animal type.',
            isError: true);
      }
    }
  }

  Future<void> _deleteBreed(int id, String name) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Breed',
            style: TextStyle(
                color: Color(0xFF111827), fontWeight: FontWeight.w700)),
        content: Text('Are you sure you want to delete breed "$name"?',
            style: const TextStyle(color: Color(0xFF4B5563))),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final res = await AuthService.deleteBreed(id);
      if (res['success'] == true) {
        _showSnackBar('Breed deleted successfully.', isError: false);
        _loadBreeds();
      } else {
        _showSnackBar(res['message'] ?? 'Failed to delete breed.',
            isError: true);
      }
    }
  }

  void _showSnackBar(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(color: Colors.white)),
        backgroundColor:
            isError ? const Color(0xFFDC2626) : const Color(0xFF15803D),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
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
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Types & Breeds',
          style: TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline_rounded,
                color: Colors.white, size: 22),
            onPressed: () {
              if (_tabController.index == 0) {
                _showAnimalTypeDialog();
              } else {
                _showBreedDialog();
              }
            },
            tooltip: 'Add New',
          ),
          const SizedBox(width: 4),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          if (_tabController.index == 0) {
            _showAnimalTypeDialog();
          } else {
            _showBreedDialog();
          }
        },
        backgroundColor: _primaryGreen,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text(
          'Add New',
          style: TextStyle(
              color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14),
        ),
      ),
      body: Column(
        children: [
          // Header Section
          Container(
            color: Colors.white,
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Livestock Classification',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: _primaryGreen,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Manage cattle categories and pure/cross breeds',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF6B7280),
                  ),
                ),
                const SizedBox(height: 14),
                // Tab Bar
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: _bg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _border),
                  ),
                  child: TabBar(
                    controller: _tabController,
                    indicatorSize: TabBarIndicatorSize.tab,
                    dividerColor: Colors.transparent,
                    indicator: BoxDecoration(
                      color: _primaryGreen,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    labelColor: Colors.white,
                    unselectedLabelColor: const Color(0xFF4B5563),
                    labelStyle: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 12.5),
                    tabs: [
                      Tab(
                        height: 38,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.category_rounded, size: 16),
                            const SizedBox(width: 6),
                            Text('Types (${_animalTypes.length})'),
                          ],
                        ),
                      ),
                      Tab(
                        height: 38,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.auto_awesome_rounded, size: 16),
                            const SizedBox(width: 6),
                            Text('Breeds (${_breeds.length})'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Tab Views
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildTypesTab(),
                _buildBreedsTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypesTab() {
    if (_isLoadingTypes) {
      return const Center(
        child: CircularProgressIndicator(color: _primaryGreen),
      );
    }

    if (_animalTypes.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.category_outlined,
                color: Color(0xFF9CA3AF), size: 52),
            const SizedBox(height: 12),
            const Text('No animal types found',
                style: TextStyle(
                    color: Color(0xFF4B5563),
                    fontSize: 15,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => _showAnimalTypeDialog(),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add Animal Type'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryGreen,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadTypes,
      color: _primaryGreen,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 90),
        itemCount: _animalTypes.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, i) {
          final t = _animalTypes[i] as Map<String, dynamic>;
          final id = t['id'] is int
              ? t['id'] as int
              : int.parse(t['id'].toString());
          final name = t['name']?.toString() ?? 'Unnamed';
          final desc = t['description']?.toString() ?? '';
          final status = t['status'] == true;

          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.category_rounded,
                      color: Color(0xFF15803D), size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            name,
                            style: const TextStyle(
                              color: Color(0xFF111827),
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: status
                                  ? const Color(0xFFDCFCE7)
                                  : const Color(0xFFF3F4F6),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              status ? 'ACTIVE' : 'INACTIVE',
                              style: TextStyle(
                                color: status
                                    ? const Color(0xFF15803D)
                                    : const Color(0xFF6B7280),
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (desc.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          desc,
                          style: const TextStyle(
                            color: Color(0xFF6B7280),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_rounded,
                      color: _accentGreen, size: 19),
                  onPressed: () => _showAnimalTypeDialog(t),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded,
                      color: Color(0xFFDC2626), size: 19),
                  onPressed: () => _deleteAnimalType(id, name),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildBreedsTab() {
    if (_isLoadingBreeds) {
      return const Center(
        child: CircularProgressIndicator(color: _primaryGreen),
      );
    }

    return Column(
      children: [
        if (_animalTypes.isNotEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildTypeFilterChip(null, 'All Types'),
                  ..._animalTypes.map((t) {
                    final tid = t['id'] is int
                        ? t['id'] as int
                        : int.parse(t['id'].toString());
                    return Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: _buildTypeFilterChip(tid, t['name'] ?? ''),
                    );
                  }),
                ],
              ),
            ),
          ),
        Expanded(
          child: _filteredBreeds.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.auto_awesome_outlined,
                          color: Color(0xFF9CA3AF), size: 52),
                      const SizedBox(height: 12),
                      const Text('No breeds found',
                          style: TextStyle(
                              color: Color(0xFF4B5563),
                              fontSize: 15,
                              fontWeight: FontWeight.w600)),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: () => _showBreedDialog(),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Add Breed'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _primaryGreen,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadBreeds,
                  color: _primaryGreen,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 90),
                    itemCount: _filteredBreeds.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, i) {
                      final b = _filteredBreeds[i] as Map<String, dynamic>;
                      final id = b['id'] is int
                          ? b['id'] as int
                          : int.parse(b['id'].toString());
                      final name = b['name']?.toString() ?? 'Unnamed';
                      final desc = b['description']?.toString() ?? '';
                      final type = b['animal_type'] is Map
                          ? b['animal_type']['name']?.toString()
                          : null;
                      final status = b['status'] == true;

                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: _border),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.03),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: const Color(0xFFE0F2FE),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.auto_awesome_rounded,
                                  color: Color(0xFF0284C7), size: 22),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Text(
                                        name,
                                        style: const TextStyle(
                                          color: Color(0xFF111827),
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      if (type != null)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFE0F2FE),
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            type,
                                            style: const TextStyle(
                                              color: Color(0xFF0284C7),
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 7, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: status
                                              ? const Color(0xFFDCFCE7)
                                              : const Color(0xFFF3F4F6),
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          status ? 'ACTIVE' : 'INACTIVE',
                                          style: TextStyle(
                                            color: status
                                                ? const Color(0xFF15803D)
                                                : const Color(0xFF6B7280),
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (desc.isNotEmpty) ...[
                                    const SizedBox(height: 3),
                                    Text(
                                      desc,
                                      style: const TextStyle(
                                        color: Color(0xFF6B7280),
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.edit_rounded,
                                  color: _accentGreen, size: 19),
                              onPressed: () => _showBreedDialog(b),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline_rounded,
                                  color: Color(0xFFDC2626), size: 19),
                              onPressed: () => _deleteBreed(id, name),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildTypeFilterChip(int? typeId, String label) {
    final isSelected = _selectedTypeFilter == typeId;
    return GestureDetector(
      onTap: () {
        setState(() => _selectedTypeFilter = typeId);
        _applyBreedFilter();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? _primaryGreen : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? _primaryGreen : _border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : const Color(0xFF4B5563),
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
