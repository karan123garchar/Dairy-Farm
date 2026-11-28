import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import 'vaccination_register_screen.dart';

class VaccinationListScreen extends StatefulWidget {
  final Map<String, dynamic>? farm;

  const VaccinationListScreen({super.key, this.farm});

  @override
  State<VaccinationListScreen> createState() => _VaccinationListScreenState();
}

class _VaccinationListScreenState extends State<VaccinationListScreen>
    with SingleTickerProviderStateMixin {
  static const Color _primaryGreen = Color(0xFF0C3823);
  static const Color _accentGreen = Color(0xFF2D6A4F);
  static const Color _bg = Color(0xFFEFF6F1);
  static const Color _border = Color(0xFFE5E7EB);

  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  List<dynamic> _records = [];
  List<dynamic> _filteredRecords = [];
  bool _isLoading = true;
  String? _error;

  String _searchQuery = '';
  String _selectedStatusFilter = 'all'; // 'all', 'due', 'completed'

  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim =
        CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _loadRecords();
  }

  @override
  void dispose() {
    _animController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadRecords() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final farmId = widget.farm != null
        ? (widget.farm!['id'] is int
            ? widget.farm!['id'] as int
            : int.tryParse(widget.farm!['id'].toString()))
        : null;

    final result = await AuthService.getVaccinations(farmId: farmId);

    if (!mounted) return;

    if (result['success'] == true && result['data'] is List) {
      setState(() {
        _records = result['data'];
        _isLoading = false;
      });
      _applyFilters();
      _animController.forward(from: 0);
    } else {
      setState(() {
        _error = result['message'] ?? 'Failed to load vaccination records.';
        _isLoading = false;
      });
    }
  }

  void _applyFilters() {
    setState(() {
      _filteredRecords = _records.where((r) {
        final vaccineName = (r['vaccine_name'] ?? '').toString().toLowerCase();
        final animalTag =
            (r['animal']?['tag_number'] ?? '').toString().toLowerCase();
        final animalName =
            (r['animal']?['name'] ?? '').toString().toLowerCase();
        final vet = (r['veterinarian_name'] ?? '').toString().toLowerCase();
        final batch = (r['batch_number'] ?? '').toString().toLowerCase();
        final query = _searchQuery.toLowerCase();

        final matchesSearch = query.isEmpty ||
            vaccineName.contains(query) ||
            animalTag.contains(query) ||
            animalName.contains(query) ||
            vet.contains(query) ||
            batch.contains(query);

        bool matchesStatus = true;
        if (_selectedStatusFilter != 'all') {
          final nextDue = r['next_due_date']?.toString();
          if (_selectedStatusFilter == 'due') {
            matchesStatus = nextDue != null && nextDue.isNotEmpty;
          } else if (_selectedStatusFilter == 'completed') {
            matchesStatus = nextDue == null || nextDue.isEmpty;
          }
        }

        return matchesSearch && matchesStatus;
      }).toList();
    });
  }

  Future<void> _deleteRecord(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Vaccination',
            style: TextStyle(
                color: Color(0xFF111827), fontWeight: FontWeight.w700)),
        content: const Text(
          'Are you sure you want to delete this vaccination record?',
          style: TextStyle(color: Color(0xFF4B5563)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final result = await AuthService.deleteVaccination(id);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result['message'] ?? ''),
        backgroundColor: result['success'] == true
            ? const Color(0xFF15803D)
            : const Color(0xFFDC2626),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );

    if (result['success'] == true) {
      _loadRecords();
    }
  }

  Map<String, dynamic> _computeDueDateInfo(String? nextDueDateStr) {
    if (nextDueDateStr == null || nextDueDateStr.isEmpty) {
      return {
        'label': 'No booster due',
        'color': const Color(0xFF6B7280),
        'bg': const Color(0xFFF3F4F6),
        'isDue': false
      };
    }

    try {
      final dueDate = DateTime.parse(nextDueDateStr);
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final target = DateTime(dueDate.year, dueDate.month, dueDate.day);
      final diff = target.difference(today).inDays;

      if (diff < 0) {
        return {
          'label': 'Overdue by ${diff.abs()}d',
          'color': const Color(0xFFDC2626),
          'bg': const Color(0xFFFEE2E2),
          'isDue': true
        };
      } else if (diff == 0) {
        return {
          'label': 'Due Today',
          'color': const Color(0xFFD97706),
          'bg': const Color(0xFFFEF3C7),
          'isDue': true
        };
      } else if (diff <= 14) {
        return {
          'label': 'Due in ${diff}d',
          'color': const Color(0xFFD97706),
          'bg': const Color(0xFFFEF3C7),
          'isDue': true
        };
      } else {
        return {
          'label': 'Due: $nextDueDateStr',
          'color': const Color(0xFF15803D),
          'bg': const Color(0xFFDCFCE7),
          'isDue': false
        };
      }
    } catch (_) {
      return {
        'label': nextDueDateStr,
        'color': const Color(0xFF4B5563),
        'bg': const Color(0xFFF3F4F6),
        'isDue': false
      };
    }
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
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.farm != null
              ? '${widget.farm!['name']} Vaccinations'
              : 'Vaccination Schedule',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded,
                color: Colors.white, size: 22),
            onPressed: _loadRecords,
            tooltip: 'Refresh',
          ),
          const SizedBox(width: 4),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final res = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => VaccinationRegisterScreen(farm: widget.farm),
            ),
          );
          if (res == true) _loadRecords();
        },
        backgroundColor: _primaryGreen,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text(
          'Add Vaccination',
          style: TextStyle(
              color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14),
        ),
      ),
      body: Column(
        children: [
          // Subheader
          Container(
            color: Colors.white,
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Immunization Logs',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: _primaryGreen,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.farm != null
                          ? 'Managing doses for ${widget.farm!['name']}'
                          : 'Track herd vaccinations, doses & booster dates',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.vaccines_rounded,
                          size: 14, color: Color(0xFF15803D)),
                      const SizedBox(width: 4),
                      Text(
                        '${_filteredRecords.length}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF15803D),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Search & Filter Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Column(
              children: [
                Container(
                  height: 46,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _border),
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (val) {
                      _searchQuery = val;
                      _applyFilters();
                    },
                    style: const TextStyle(
                        color: Color(0xFF111827), fontSize: 13.5),
                    decoration: InputDecoration(
                      hintText: 'Search vaccine, tag, vet, batch...',
                      hintStyle: const TextStyle(
                          color: Color(0xFF9CA3AF), fontSize: 13),
                      prefixIcon: const Icon(Icons.search_rounded,
                          color: Color(0xFF9CA3AF), size: 20),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear,
                                  color: Color(0xFF9CA3AF), size: 18),
                              onPressed: () {
                                _searchController.clear();
                                _searchQuery = '';
                                _applyFilters();
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _filterChip('all', 'All Records'),
                      const SizedBox(width: 8),
                      _filterChip('due', 'Scheduled Booster'),
                      const SizedBox(width: 8),
                      _filterChip('completed', 'Single / Completed'),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // List of records
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: _primaryGreen),
                  )
                : _error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.error_outline_rounded,
                                  color: Color(0xFFDC2626), size: 48),
                              const SizedBox(height: 12),
                              Text(
                                _error!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    color: Color(0xFF374151), fontSize: 14),
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton.icon(
                                onPressed: _loadRecords,
                                icon:
                                    const Icon(Icons.refresh_rounded, size: 16),
                                label: const Text('Try Again'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _primaryGreen,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10)),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : _filteredRecords.isEmpty
                        ? _buildEmptyState()
                        : FadeTransition(
                            opacity: _fadeAnim,
                            child: RefreshIndicator(
                              onRefresh: _loadRecords,
                              color: _primaryGreen,
                              backgroundColor: Colors.white,
                              child: ListView.separated(
                                padding:
                                    const EdgeInsets.fromLTRB(16, 4, 16, 90),
                                itemCount: _filteredRecords.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (context, index) {
                                  final item = _filteredRecords[index];
                                  return _buildVaccinationCard(item);
                                },
                              ),
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String key, String label) {
    final isSelected = _selectedStatusFilter == key;
    return GestureDetector(
      onTap: () {
        setState(() => _selectedStatusFilter = key);
        _applyFilters();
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

  Widget _buildVaccinationCard(Map<String, dynamic> record) {
    final id = record['id'] is int
        ? record['id'] as int
        : int.tryParse(record['id']?.toString() ?? '') ?? 0;

    final vaccineName = record['vaccine_name'] ?? 'Vaccine';
    final animal = record['animal'] is Map ? record['animal'] : null;
    final farm = record['farm'] is Map ? record['farm'] : null;
    final tagNumber =
        animal?['tag_number'] ?? 'Animal #${record['animal_id']}';
    final animalName = animal?['name'];
    final farmName = farm?['name'] ?? '';

    final dose = record['dose'] ?? '';
    final batch = record['batch_number'] ?? '';
    final vet = record['veterinarian_name'] ?? '';
    final cost = record['cost']?.toString() ?? '';
    final date = record['vaccination_date'] ?? '';
    final nextDate = record['next_due_date']?.toString();
    final notes = record['notes'] ?? '';

    final dueInfo = _computeDueDateInfo(nextDate);

    return Container(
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Card Header
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Center(
                    child: Icon(Icons.vaccines_rounded,
                        color: Color(0xFF15803D), size: 22),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        vaccineName,
                        style: const TextStyle(
                          color: Color(0xFF111827),
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          const Icon(Icons.cruelty_free_rounded,
                              color: _accentGreen, size: 13),
                          const SizedBox(width: 4),
                          Text(
                            '$tagNumber${animalName != null && animalName.isNotEmpty ? ' ($animalName)' : ''}',
                            style: const TextStyle(
                              color: _accentGreen,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (farmName.isNotEmpty) ...[
                            const Text(' • ',
                                style: TextStyle(color: Color(0xFF9CA3AF))),
                            Expanded(
                              child: Text(
                                farmName,
                                style: const TextStyle(
                                  color: Color(0xFF6B7280),
                                  fontSize: 11.5,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                if (nextDate != null && nextDate.isNotEmpty)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: dueInfo['bg'] as Color,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.event_repeat_rounded,
                            color: dueInfo['color'] as Color, size: 11),
                        const SizedBox(width: 4),
                        Text(
                          dueInfo['label'] as String,
                          style: TextStyle(
                            color: dueInfo['color'] as Color,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          const Divider(color: Color(0xFFF3F4F6), height: 1),

          // Details grid
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _infoPill(
                        icon: Icons.event_available_rounded,
                        label: 'Given Date',
                        value: date,
                        color: const Color(0xFF15803D),
                      ),
                    ),
                    if (dose.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Expanded(
                        child: _infoPill(
                          icon: Icons.science_rounded,
                          label: 'Dose',
                          value: dose,
                          color: const Color(0xFF0284C7),
                        ),
                      ),
                    ],
                  ],
                ),
                if (vet.isNotEmpty || batch.isNotEmpty || cost.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      if (vet.isNotEmpty)
                        Expanded(
                          child: _infoPill(
                            icon: Icons.medical_services_rounded,
                            label: 'Veterinarian',
                            value: vet,
                            color: const Color(0xFFD97706),
                          ),
                        ),
                      if (vet.isNotEmpty &&
                          (batch.isNotEmpty || cost.isNotEmpty))
                        const SizedBox(width: 8),
                      if (batch.isNotEmpty)
                        Expanded(
                          child: _infoPill(
                            icon: Icons.qr_code_rounded,
                            label: 'Batch',
                            value: batch,
                            color: const Color(0xFF4B5563),
                          ),
                        ),
                      if (batch.isEmpty && cost.isNotEmpty)
                        Expanded(
                          child: _infoPill(
                            icon: Icons.currency_rupee_rounded,
                            label: 'Cost',
                            value: '₹$cost',
                            color: const Color(0xFF15803D),
                          ),
                        ),
                    ],
                  ),
                ],
                if (cost.isNotEmpty && batch.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _infoPill(
                    icon: Icons.currency_rupee_rounded,
                    label: 'Cost',
                    value: '₹$cost',
                    color: const Color(0xFF15803D),
                  ),
                ],
                if (notes.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF9FAFB),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _border),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.notes_rounded,
                            color: Color(0xFF9CA3AF), size: 14),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            notes,
                            style: const TextStyle(
                              color: Color(0xFF4B5563),
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Actions Row (Edit & Delete)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () async {
                      final updated = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => VaccinationRegisterScreen(
                            farm: widget.farm,
                            existingRecord: record,
                          ),
                        ),
                      );
                      if (updated == true) _loadRecords();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6F1),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: _accentGreen.withValues(alpha: 0.3)),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.edit_rounded,
                              color: _accentGreen, size: 14),
                          SizedBox(width: 6),
                          Text('Edit',
                              style: TextStyle(
                                  color: _accentGreen,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GestureDetector(
                    onTap: () => _deleteRecord(id),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEE2E2),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFFCA5A5)),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.delete_outline_rounded,
                              color: Color(0xFFDC2626), size: 14),
                          SizedBox(width: 6),
                          Text('Delete',
                              style: TextStyle(
                                  color: Color(0xFFDC2626),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoPill({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _border),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: Color(0xFF6B7280),
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    color: Color(0xFF111827),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: Color(0xFFDCFCE7),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.vaccines_outlined,
                  color: Color(0xFF15803D), size: 36),
            ),
            const SizedBox(height: 18),
            const Text(
              'No Vaccination Records Found',
              style: TextStyle(
                color: Color(0xFF111827),
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _searchQuery.isNotEmpty
                  ? 'No results match "$_searchQuery"'
                  : 'Start tracking cattle vaccinations, doses, and booster dates.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF6B7280),
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () async {
                final res = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        VaccinationRegisterScreen(farm: widget.farm),
                  ),
                );
                if (res == true) _loadRecords();
              },
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add First Vaccination'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryGreen,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
