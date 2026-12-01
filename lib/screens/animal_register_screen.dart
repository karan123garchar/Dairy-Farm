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
  // ── Colors ──────────────────────────────────────────────
  static const Color _primaryGreen = Color(0xFF0C3823);
  static const Color _accentGreen = Color(0xFF2D6A4F);
  static const Color _bg = Color(0xFFEFF6F1);
  static const Color _border = Color(0xFFE5E7EB);

  static const Color _textDark = Color(0xFF111827);
  static const Color _textLabel = Color(0xFF374151);
  static const Color _textBody = Color(0xFF4B5563);
  static const Color _textMuted = Color(0xFF6B7280);
  static const Color _textHint = Color(0xFF9CA3AF);
  static const Color _fieldFill = Color(0xFFF9FAFB);
  static const Color _red = Color(0xFFDC2626);
  static const Color _greenSoft = Color(0xFFDCFCE7);
  static const Color _greenStrong = Color(0xFF15803D);
  static const Color _blueSoft = Color(0xFFE0F2FE);
  static const Color _blueStrong = Color(0xFF0284C7);
  static const Color _greySoft = Color(0xFFF3F4F6);

  // ── Shared text styles ──────────────────────────────────
  static const TextStyle _labelStyle = TextStyle(
    color: _textLabel,
    fontSize: 12,
    fontWeight: FontWeight.w600,
  );
  static const TextStyle _cardTitleStyle = TextStyle(
    color: _textDark,
    fontSize: 15.5,
    fontWeight: FontWeight.w700,
  );
  static const TextStyle _emptyTitleStyle = TextStyle(
    color: _textBody,
    fontSize: 15,
    fontWeight: FontWeight.w600,
  );

  late TabController _tabController;

  List<dynamic> _animalTypes = [];
  List<dynamic> _breeds = [];
  List<dynamic> _filteredBreeds = [];

  bool _isLoadingTypes = true;
  bool _isLoadingBreeds = true;

  int? _selectedTypeFilter; // null = all

  // ──────────────────────────────────────────────
  // Lifecycle
  // ──────────────────────────────────────────────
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

  // ──────────────────────────────────────────────
  // Helpers
  // ──────────────────────────────────────────────
  static int _toInt(dynamic value) =>
      value is int ? value : int.parse(value.toString());

  void _onAddPressed() {
    if (_tabController.index == 0) {
      _showAnimalTypeDialog();
    } else {
      _showBreedDialog();
    }
  }

  // ──────────────────────────────────────────────
  // Data loading
  // ──────────────────────────────────────────────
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
  // Reusable dialog widgets
  // ──────────────────────────────────────────────
  InputDecoration _inputDecoration(String hint) {
    OutlineInputBorder outline(Color color, [double width = 1.0]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: color, width: width),
        );

    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: _textHint),
      filled: true,
      fillColor: _fieldFill,
      border: outline(_border),
      enabledBorder: outline(_border),
      focusedBorder: outline(_accentGreen, 1.5),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      style: const TextStyle(color: _textDark),
      decoration: _inputDecoration(hint),
    );
  }

  Widget _buildActiveCheckbox({
    required bool value,
    required ValueChanged<bool?> onChanged,
  }) {
    return Row(
      children: [
        Checkbox(
          value: value,
          activeColor: _primaryGreen,
          checkColor: Colors.white,
          onChanged: onChanged,
        ),
        const Text(
          'Active',
          style: TextStyle(color: _textLabel, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }

  List<Widget> _buildDialogActions({
    required BuildContext ctx,
    required bool isEdit,
    required bool isSaving,
    required VoidCallback onSave,
  }) {
    return [
      TextButton(
        onPressed: () => Navigator.of(ctx).pop(),
        child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
      ),
      ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: _primaryGreen,
          foregroundColor: Colors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        onPressed: isSaving ? null : onSave,
        child: isSaving
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white),
              )
            : Text(isEdit ? 'Update' : 'Create'),
      ),
    ];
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
                  const Text('Name *', style: _labelStyle),
                  const SizedBox(height: 6),
                  _buildTextField(
                    controller: nameCtrl,
                    hint: 'e.g. Cow, Buffalo, Goat',
                  ),
                  const SizedBox(height: 14),
                  const Text('Description', style: _labelStyle),
                  const SizedBox(height: 6),
                  _buildTextField(
                    controller: descCtrl,
                    hint: 'e.g. Dairy cow',
                    maxLines: 2,
                  ),
                  const SizedBox(height: 10),
                  _buildActiveCheckbox(
                    value: status,
                    onChanged: (val) => setDlgState(() => status = val ?? true),
                  ),
                ],
              ),
            ),
            actions: _buildDialogActions(
              ctx: ctx,
              isEdit: isEdit,
              isSaving: isSaving,
              onSave: () async {
                final name = nameCtrl.text.trim();
                if (name.isEmpty) return;

                setDlgState(() => isSaving = true);

                Map<String, dynamic> res;
                if (isEdit) {
                  res = await AuthService.updateAnimalType(
                    id: _toInt(existing['id']),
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
                  _showSnackBar(res['message'] ?? 'Saved successfully!',
                      isError: false);
                  _loadTypes();
                } else {
                  _showSnackBar(res['message'] ?? 'Failed to save.',
                      isError: true);
                }
              },
            ),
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
                  const Text('Animal Type *', style: _labelStyle),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: _fieldFill,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _border),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<int>(
                        value: typeId,
                        isExpanded: true,
                        dropdownColor: Colors.white,
                        items: _animalTypes.map((t) {
                          final tid = _toInt(t['id']);
                          return DropdownMenuItem<int>(
                            value: tid,
                            child: Text(
                              t['name'] ?? 'Type #$tid',
                              style: const TextStyle(color: _textDark),
                            ),
                          );
                        }).toList(),
                        onChanged: (val) => setDlgState(() => typeId = val),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text('Breed Name *', style: _labelStyle),
                  const SizedBox(height: 6),
                  _buildTextField(
                    controller: nameCtrl,
                    hint: 'e.g. Gir, Murrah, Jersey',
                  ),
                  const SizedBox(height: 14),
                  const Text('Description', style: _labelStyle),
                  const SizedBox(height: 6),
                  _buildTextField(
                    controller: descCtrl,
                    hint: 'e.g. Indian Gir cattle breed',
                    maxLines: 2,
                  ),
                  const SizedBox(height: 10),
                  _buildActiveCheckbox(
                    value: status,
                    onChanged: (val) => setDlgState(() => status = val ?? true),
                  ),
                ],
              ),
            ),
            actions: _buildDialogActions(
              ctx: ctx,
              isEdit: isEdit,
              isSaving: isSaving,
              onSave: () async {
                final name = nameCtrl.text.trim();
                if (name.isEmpty || typeId == null) return;

                setDlgState(() => isSaving = true);

                Map<String, dynamic> res;
                if (isEdit) {
                  res = await AuthService.updateBreed(
                    id: _toInt(existing['id']),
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
                  _showSnackBar(res['message'] ?? 'Saved successfully!',
                      isError: false);
                  _loadBreeds();
                } else {
                  _showSnackBar(res['message'] ?? 'Failed to save breed.',
                      isError: true);
                }
              },
            ),
          );
        },
      ),
    );
  }

  // ──────────────────────────────────────────────
  // Delete actions
  // ──────────────────────────────────────────────
  Future<bool> _confirmDelete({
    required String title,
    required String message,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          title,
          style:
              const TextStyle(color: _textDark, fontWeight: FontWeight.w700),
        ),
        content: Text(message, style: const TextStyle(color: _textBody)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  Future<void> _deleteAnimalType(int id, String name) async {
    final confirmed = await _confirmDelete(
      title: 'Delete Animal Type',
      message: 'Are you sure you want to delete "$name"?',
    );
    if (!confirmed) return;

    final res = await AuthService.deleteAnimalType(id);
    if (res['success'] == true) {
      _showSnackBar('Animal type deleted successfully.', isError: false);
      _loadTypes();
    } else {
      _showSnackBar(res['message'] ?? 'Failed to delete animal type.',
          isError: true);
    }
  }

  Future<void> _deleteBreed(int id, String name) async {
    final confirmed = await _confirmDelete(
      title: 'Delete Breed',
      message: 'Are you sure you want to delete breed "$name"?',
    );
    if (!confirmed) return;

    final res = await AuthService.deleteBreed(id);
    if (res['success'] == true) {
      _showSnackBar('Breed deleted successfully.', isError: false);
      _loadBreeds();
    } else {
      _showSnackBar(res['message'] ?? 'Failed to delete breed.',
          isError: true);
    }
  }

  void _showSnackBar(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(color: Colors.white)),
        backgroundColor: isError ? _red : _greenStrong,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  // ──────────────────────────────────────────────
  // Build
  // ──────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: _buildAppBar(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _onAddPressed,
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
          _buildHeader(),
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

  AppBar _buildAppBar() {
    return AppBar(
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
          onPressed: _onAddPressed,
          tooltip: 'Add New',
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  Widget _buildHeader() {
    return Container(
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
            style: TextStyle(fontSize: 12, color: _textMuted),
          ),
          const SizedBox(height: 14),
          _buildTabBar(),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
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
        unselectedLabelColor: _textBody,
        labelStyle:
            const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
        tabs: [
          _buildTab(Icons.category_rounded, 'Types (${_animalTypes.length})'),
          _buildTab(Icons.auto_awesome_rounded, 'Breeds (${_breeds.length})'),
        ],
      ),
    );
  }

  Tab _buildTab(IconData icon, String label) {
    return Tab(
      height: 38,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 16),
          const SizedBox(width: 6),
          Text(label),
        ],
      ),
    );
  }

  // ──────────────────────────────────────────────
  // Shared list widgets
  // ──────────────────────────────────────────────
  Widget _buildEmptyState({
    required IconData icon,
    required String message,
    required String buttonLabel,
    required VoidCallback onPressed,
  }) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: _textHint, size: 52),
          const SizedBox(height: 12),
          Text(message, style: _emptyTitleStyle),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: onPressed,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: Text(buttonLabel),
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryGreen,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(bool status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: status ? _greenSoft : _greySoft,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        status ? 'ACTIVE' : 'INACTIVE',
        style: TextStyle(
          color: status ? _greenStrong : _textMuted,
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _buildListCard({
    required Color iconBg,
    required Color iconColor,
    required IconData icon,
    required Widget title,
    required String desc,
    required VoidCallback onEdit,
    required VoidCallback onDelete,
  }) {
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
              color: iconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                title,
                if (desc.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    desc,
                    style: const TextStyle(color: _textMuted, fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.edit_rounded, color: _accentGreen, size: 19),
            onPressed: onEdit,
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded,
                color: _red, size: 19),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }

  // ──────────────────────────────────────────────
  // Types tab
  // ──────────────────────────────────────────────
  Widget _buildTypesTab() {
    if (_isLoadingTypes) {
      return const Center(
        child: CircularProgressIndicator(color: _primaryGreen),
      );
    }

    if (_animalTypes.isEmpty) {
      return _buildEmptyState(
        icon: Icons.category_outlined,
        message: 'No animal types found',
        buttonLabel: 'Add Animal Type',
        onPressed: () => _showAnimalTypeDialog(),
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
          final id = _toInt(t['id']);
          final name = t['name']?.toString() ?? 'Unnamed';
          final desc = t['description']?.toString() ?? '';
          final status = t['status'] == true;

          return _buildListCard(
            iconBg: _greenSoft,
            iconColor: _greenStrong,
            icon: Icons.category_rounded,
            title: Row(
              children: [
                Text(name, style: _cardTitleStyle),
                const SizedBox(width: 8),
                _buildStatusBadge(status),
              ],
            ),
            desc: desc,
            onEdit: () => _showAnimalTypeDialog(t),
            onDelete: () => _deleteAnimalType(id, name),
          );
        },
      ),
    );
  }

  // ──────────────────────────────────────────────
  // Breeds tab
  // ──────────────────────────────────────────────
  Widget _buildBreedsTab() {
    if (_isLoadingBreeds) {
      return const Center(
        child: CircularProgressIndicator(color: _primaryGreen),
      );
    }

    return Column(
      children: [
        if (_animalTypes.isNotEmpty) _buildTypeFilterBar(),
        Expanded(
          child: _filteredBreeds.isEmpty
              ? _buildEmptyState(
                  icon: Icons.auto_awesome_outlined,
                  message: 'No breeds found',
                  buttonLabel: 'Add Breed',
                  onPressed: () => _showBreedDialog(),
                )
              : _buildBreedList(),
        ),
      ],
    );
  }

  Widget _buildTypeFilterBar() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _buildTypeFilterChip(null, 'All Types'),
            ..._animalTypes.map((t) {
              return Padding(
                padding: const EdgeInsets.only(left: 8),
                child: _buildTypeFilterChip(_toInt(t['id']), t['name'] ?? ''),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildBreedList() {
    return RefreshIndicator(
      onRefresh: _loadBreeds,
      color: _primaryGreen,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 90),
        itemCount: _filteredBreeds.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, i) {
          final b = _filteredBreeds[i] as Map<String, dynamic>;
          final id = _toInt(b['id']);
          final name = b['name']?.toString() ?? 'Unnamed';
          final desc = b['description']?.toString() ?? '';
          final type = b['animal_type'] is Map
              ? b['animal_type']['name']?.toString()
              : null;
          final status = b['status'] == true;

          return _buildListCard(
            iconBg: _blueSoft,
            iconColor: _blueStrong,
            icon: Icons.auto_awesome_rounded,
            title: Wrap(
              spacing: 6,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(name, style: _cardTitleStyle),
                if (type != null) _buildTypeTag(type),
                _buildStatusBadge(status),
              ],
            ),
            desc: desc,
            onEdit: () => _showBreedDialog(b),
            onDelete: () => _deleteBreed(id, name),
          );
        },
      ),
    );
  }

  Widget _buildTypeTag(String type) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: _blueSoft,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        type,
        style: const TextStyle(
          color: _blueStrong,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
        ),
      ),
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
          border: Border.all(color: isSelected ? _primaryGreen : _border),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : _textBody,
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}