import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import 'breeding_register_screen.dart';
import 'home_screen.dart';
import 'animal_list_screen.dart';
import 'milk_list_screen.dart';
import 'health_list_screen.dart';
import 'profile_screen.dart';
import 'farm_list_screen.dart';

// ─────────────────────────────────────────────
// Breeding Screen
// ─────────────────────────────────────────────
typedef BreedingScreen = BreedingListScreen;

class BreedingListScreen extends StatefulWidget {
  final Map<String, dynamic>? farm;

  const BreedingListScreen({super.key, this.farm});

  @override
  State<BreedingListScreen> createState() => _BreedingListScreenState();
}

class _BreedingListScreenState extends State<BreedingListScreen> {
  static const Color _primaryGreen = Color(0xFF0C3823);
  static const Color _bg = Color(0xFFEFF6F1);

  List<dynamic> _records = [];
  List<dynamic> _filteredRecords = [];
  bool _isLoading = true;

  String _searchQuery = '';
  String _selectedResultFilter = 'all'; // 'all', 'pending', 'successful', 'unsuccessful'
  final TextEditingController _searchController = TextEditingController();

  Map<String, dynamic>? _user;

  @override
  void initState() {
    super.initState();
    _loadUser();
    _loadRecords();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadUser() async {
    final u = await AuthService.getUser();
    if (mounted) setState(() => _user = u);
  }

  Future<void> _loadRecords() async {
    setState(() {
      _isLoading = true;
    });

    final farmId = widget.farm != null
        ? (widget.farm!['id'] is int
            ? widget.farm!['id'] as int
            : int.tryParse(widget.farm!['id']?.toString() ?? ''))
        : null;

    final result = await AuthService.getBreedingRecords(farmId: farmId);

    if (!mounted) return;

    if (result['success'] == true && result['data'] is List) {
      setState(() {
        _records = result['data'];
        _isLoading = false;
      });
      _applyFilters();
    } else {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _applyFilters() {
    setState(() {
      _filteredRecords = _records.where((item) {
        final r = item as Map<String, dynamic>;
        final female =
            r['female_animal'] is Map ? r['female_animal'] as Map : null;
        final femaleTag =
            (female?['tag_number'] ?? r['female_animal_id'] ?? '')
                .toString()
                .toLowerCase();
        final femaleName =
            (female?['name'] ?? '').toString().toLowerCase();
        final technician =
            (r['technician_name'] ?? '').toString().toLowerCase();
        final semen = (r['semen_code'] ?? '').toString().toLowerCase();
        final result =
            (r['result'] ?? 'pending').toString().toLowerCase();

        final matchesSearch = _searchQuery.isEmpty ||
            femaleTag.contains(_searchQuery.toLowerCase()) ||
            femaleName.contains(_searchQuery.toLowerCase()) ||
            technician.contains(_searchQuery.toLowerCase()) ||
            semen.contains(_searchQuery.toLowerCase());

        final matchesResult = _selectedResultFilter == 'all' ||
            result == _selectedResultFilter.toLowerCase();

        return matchesSearch && matchesResult;
      }).toList();
    });
  }

  Future<void> _deleteRecord(int id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Breeding Record',
            style: TextStyle(
                fontWeight: FontWeight.bold, color: Color(0xFF111827))),
        content: const Text(
          'Are you sure you want to remove this breeding record?',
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
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final res = await AuthService.deleteBreedingRecord(id);
      if (!mounted) return;
      if (res['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Breeding record deleted.')),
        );
        _loadRecords();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalCount = _records.length;
    final successCount = _records
        .where((r) => (r['result'] ?? '').toString().toLowerCase() == 'successful')
        .length;
    final pendingCount = _records
        .where((r) =>
            (r['result'] ?? '').toString().toLowerCase() == 'pending' ||
            r['result'] == null)
        .length;
    final successRate = totalCount > 0
        ? ((successCount / totalCount) * 100).toStringAsFixed(0)
        : '0';

    return Scaffold(
      drawer: _buildDrawer(context),
      backgroundColor: _bg,
      appBar: _buildAppBar(),
      body: RefreshIndicator(
        onRefresh: _loadRecords,
        color: _primaryGreen,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header Section ──
              _buildHeaderSection(),

              const SizedBox(height: 14),

              // ── Stats Summary Grid ──
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildMetricCard(
                        title: 'Total AI',
                        value: '$totalCount',
                        icon: Icons.favorite_border_rounded,
                        iconColor: const Color(0xFF9333EA),
                        iconBg: const Color(0xFFF3E8FF),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildMetricCard(
                        title: 'Pregnant',
                        value: '$successCount',
                        icon: Icons.check_circle_outline_rounded,
                        iconColor: const Color(0xFF15803D),
                        iconBg: const Color(0xFFDCFCE7),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildMetricCard(
                        title: 'Pending',
                        value: '$pendingCount',
                        icon: Icons.hourglass_empty_rounded,
                        iconColor: const Color(0xFFB45309),
                        iconBg: const Color(0xFFFEF3C7),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildMetricCard(
                        title: 'Rate',
                        value: '$successRate%',
                        icon: Icons.trending_up_rounded,
                        iconColor: const Color(0xFF0284C7),
                        iconBg: const Color(0xFFE0F2FE),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // ── Search & Filter Section ──
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    // Search bar
                    Container(
                      height: 42,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE5E7EB)),
                      ),
                      child: TextField(
                        controller: _searchController,
                        onChanged: (val) {
                          _searchQuery = val.trim();
                          _applyFilters();
                        },
                        style: const TextStyle(fontSize: 13),
                        decoration: InputDecoration(
                          hintText: 'Search by cow tag, sire code, or tech...',
                          hintStyle: const TextStyle(
                              fontSize: 12, color: Color(0xFF9CA3AF)),
                          prefixIcon: const Icon(Icons.search,
                              size: 18, color: Color(0xFF9CA3AF)),
                          suffixIcon: _searchQuery.isNotEmpty
                              ? GestureDetector(
                                  onTap: () {
                                    _searchController.clear();
                                    _searchQuery = '';
                                    _applyFilters();
                                  },
                                  child: const Icon(Icons.close_rounded,
                                      size: 16, color: Color(0xFF9CA3AF)),
                                )
                              : null,
                          border: InputBorder.none,
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Filter chips
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildFilterChip('all', 'All Records'),
                          const SizedBox(width: 8),
                          _buildFilterChip('pending', 'Pending Confirmation'),
                          const SizedBox(width: 8),
                          _buildFilterChip('successful', 'Confirmed Pregnant'),
                          const SizedBox(width: 8),
                          _buildFilterChip('unsuccessful', 'Failed / Repeat'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // ── Records List ──
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Breeding Logs',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF111827),
                          ),
                        ),
                        Text(
                          '${_filteredRecords.length} entries',
                          style: const TextStyle(
                              fontSize: 12, color: Color(0xFF6B7280)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    if (_isLoading)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(32),
                          child:
                              CircularProgressIndicator(color: _primaryGreen),
                        ),
                      )
                    else if (_filteredRecords.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            vertical: 36, horizontal: 20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFE5E7EB)),
                        ),
                        child: Column(
                          children: [
                            const Icon(Icons.favorite_border_rounded,
                                size: 44, color: Color(0xFF9CA3AF)),
                            const SizedBox(height: 10),
                            const Text(
                              'No breeding records found',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF374151),
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Tap "Record Insemination" below to log AI service.',
                              style: TextStyle(
                                  fontSize: 12, color: Color(0xFF6B7280)),
                            ),
                          ],
                        ),
                      )
                    else
                      ListView.separated(
                        physics: const NeverScrollableScrollPhysics(),
                        shrinkWrap: true,
                        itemCount: _filteredRecords.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final item = _filteredRecords[index]
                              as Map<String, dynamic>;
                          return _buildBreedingCard(item);
                        },
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final res = await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) =>
                  BreedingRegisterScreen(preselectedFarm: widget.farm),
            ),
          );
          if (res == true || res != null) _loadRecords();
        },
        backgroundColor: _primaryGreen,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text(
          'Record Insemination',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNavBar(context),
    );
  }

  // ── AppBar ──────────────────────────────────────────────
  PreferredSizeWidget _buildAppBar() {
    final canPop = Navigator.of(context).canPop();
    return AppBar(
      backgroundColor: _primaryGreen,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: canPop
          ? IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded,
                  color: Colors.white, size: 20),
              onPressed: () => Navigator.of(context).pop(),
            )
          : Builder(
              builder: (ctx) => IconButton(
                icon: const Icon(Icons.menu, color: Colors.white, size: 22),
                onPressed: () => Scaffold.of(ctx).openDrawer(),
              ),
            ),
      title: const Text(
        'Breeding & Genetics',
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
      centerTitle: true,
      actions: [
        IconButton(
          icon:
              const Icon(Icons.refresh_rounded, color: Colors.white, size: 22),
          onPressed: _loadRecords,
          tooltip: 'Refresh',
        ),
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: IconButton(
            icon: const Icon(Icons.account_circle_outlined,
                color: Colors.white, size: 26),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProfileScreen()),
              );
            },
            tooltip: 'Profile',
          ),
        ),
      ],
    );
  }

  // ── Header Section ──────────────────────────────────────
  Widget _buildHeaderSection() {
    return Container(
      color: Colors.white,
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Breeding & Artificial Insemination',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: Color(0xFF111827),
              letterSpacing: -0.3,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Track gestation cycles, sire lines & expected calving dates.',
            style: TextStyle(
              fontSize: 12.5,
              color: Color(0xFF6B7280),
            ),
          ),
        ],
      ),
    );
  }

  // ── Metric Card ──────────────────────────────────────────
  Widget _buildMetricCard({
    required String title,
    required String value,
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: iconBg,
            child: Icon(icon, size: 15, color: iconColor),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: Color(0xFF111827),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: const TextStyle(
              fontSize: 10,
              color: Color(0xFF6B7280),
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // ── Filter Chip Widget ───────────────────────────────────
  Widget _buildFilterChip(String value, String label) {
    final isSelected = _selectedResultFilter == value;
    return GestureDetector(
      onTap: () {
        setState(() => _selectedResultFilter = value);
        _applyFilters();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? _primaryGreen : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? _primaryGreen : const Color(0xFFD1D5DB),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? Colors.white : const Color(0xFF4B5563),
          ),
        ),
      ),
    );
  }

  // ── Breeding Card Widget ─────────────────────────────────
  Widget _buildBreedingCard(Map<String, dynamic> record) {
    final id = record['id'] is int ? record['id'] as int : 0;
    final female =
        record['female_animal'] is Map ? record['female_animal'] as Map : null;
    final femaleTag =
        (female?['tag_number'] ?? record['female_animal_id'] ?? 'Dam')
            .toString();
    final femaleName = (female?['name'] ?? '').toString();
    final semen = (record['semen_code'] ?? record['bull_id'] ?? 'Straw Code')
        .toString();
    final date = (record['breeding_date'] ?? '').toString();
    final delivery = (record['expected_delivery_date'] ?? '').toString();
    final tech = (record['technician_name'] ?? 'Veterinarian').toString();
    final result =
        (record['result'] ?? 'pending').toString().toLowerCase();

    Color statusBg = const Color(0xFFFEF3C7);
    Color statusFg = const Color(0xFFB45309);
    String statusText = 'PENDING';

    if (result == 'successful') {
      statusBg = const Color(0xFFDCFCE7);
      statusFg = const Color(0xFF15803D);
      statusText = 'PREGNANT';
    } else if (result == 'unsuccessful') {
      statusBg = const Color(0xFFFEE2E2);
      statusFg = const Color(0xFFDC2626);
      statusText = 'UNSUCCESSFUL';
    }

    // Days remaining to delivery if pregnant
    String? daysRemaining;
    if (delivery.isNotEmpty) {
      final dt = DateTime.tryParse(delivery);
      if (dt != null) {
        final diff = dt.difference(DateTime.now()).inDays;
        if (diff > 0) {
          daysRemaining = '$diff days to calving';
        } else if (diff == 0) {
          daysRemaining = 'Calving expected today!';
        } else {
          daysRemaining = 'Delivery overdue (${diff.abs()}d)';
        }
      }
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFF3E8FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.favorite_rounded,
                    color: Color(0xFF9333EA), size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          femaleName.isNotEmpty
                              ? '$femaleName ($femaleTag)'
                              : femaleTag,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF111827),
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: statusBg,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            statusText,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: statusFg,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Sire / Semen: $semen',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF374151),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Inseminated: ${date.length >= 10 ? date.substring(0, 10) : date} • By $tech',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert,
                    size: 18, color: Color(0xFF9E9E9E)),
                onSelected: (val) async {
                  if (val == 'edit') {
                    final res = await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => BreedingRegisterScreen(
                          preselectedFarm: widget.farm,
                          preselectedFemaleAnimal:
                              record['female_animal'] is Map<String, dynamic>
                                  ? record['female_animal']
                                  : null,
                        ),
                      ),
                    );
                    if (res == true || res != null) _loadRecords();
                  } else if (val == 'delete' && id > 0) {
                    _deleteRecord(id);
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(value: 'edit', child: Text('Edit / Update')),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Text('Delete',
                        style: TextStyle(color: Color(0xFFDC2626))),
                  ),
                ],
              ),
            ],
          ),

          if (delivery.isNotEmpty || daysRemaining != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFF9FAFB),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFF3F4F6)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.event_rounded,
                      size: 15, color: Color(0xFF15803D)),
                  const SizedBox(width: 8),
                  Text(
                    'Expected Calving: ${delivery.length >= 10 ? delivery.substring(0, 10) : delivery}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF374151),
                    ),
                  ),
                  const Spacer(),
                  if (daysRemaining != null)
                    Text(
                      daysRemaining,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF15803D),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ── Built-in Farm Drawer ─────────────────────────────────
  Widget _buildDrawer(BuildContext context) {
    final name = _user?['name']?.toString() ?? 'User';
    final email = _user?['email']?.toString() ?? '';

    return Drawer(
      backgroundColor: Colors.white,
      child: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              color: _primaryGreen,
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: Colors.white.withValues(alpha: 0.2),
                    child: Text(
                      name.isNotEmpty ? name[0].toUpperCase() : 'U',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (email.isNotEmpty)
                          Text(
                            email,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.white70,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  _buildDrawerTile(
                    icon: Icons.dashboard_rounded,
                    title: 'Home Dashboard',
                    onTap: () => Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (_) => const HomeScreen()),
                    ),
                  ),
                  _buildDrawerTile(
                    icon: Icons.pets_rounded,
                    title: 'Animal Herd',
                    onTap: () => Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const AnimalListScreen()),
                    ),
                  ),
                  _buildDrawerTile(
                    icon: Icons.water_drop_rounded,
                    title: 'Milk Production',
                    onTap: () => Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (_) => const MilkListScreen()),
                    ),
                  ),
                  _buildDrawerTile(
                    icon: Icons.health_and_safety_rounded,
                    title: 'Health & Vaccination',
                    onTap: () => Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const HealthListScreen()),
                    ),
                  ),
                  _buildDrawerTile(
                    icon: Icons.favorite_rounded,
                    title: 'Breeding Records',
                    isSelected: true,
                    onTap: () => Navigator.pop(context),
                  ),
                  _buildDrawerTile(
                    icon: Icons.agriculture_rounded,
                    title: 'My Farms',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const FarmListScreen()),
                    ),
                  ),
                  _buildDrawerTile(
                    icon: Icons.person_rounded,
                    title: 'Profile Settings',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ProfileScreen()),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawerTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    bool isSelected = false,
  }) {
    return ListTile(
      leading: Icon(
        icon,
        color: isSelected ? _primaryGreen : const Color(0xFF6B7280),
        size: 22,
      ),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
          color: isSelected ? _primaryGreen : const Color(0xFF1F2937),
        ),
      ),
      tileColor: isSelected ? const Color(0xFFEFF6F1) : null,
      onTap: onTap,
    );
  }

  // ── Bottom Navigation Bar ────────────────────────────────
  Widget _buildBottomNavBar(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildBottomNavItem(
                icon: Icons.home_rounded,
                label: 'Home',
                isSelected: false,
                onTap: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const HomeScreen()),
                ),
              ),
              _buildBottomNavItem(
                icon: Icons.pets_rounded,
                label: 'Animals',
                isSelected: false,
                onTap: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const AnimalListScreen()),
                ),
              ),
              _buildBottomNavItem(
                icon: Icons.water_drop_rounded,
                label: 'Milk',
                isSelected: false,
                onTap: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const MilkListScreen()),
                ),
              ),
              _buildBottomNavItem(
                icon: Icons.favorite_rounded,
                label: 'Breeding',
                isSelected: true,
                onTap: () {},
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNavItem({
    required IconData icon,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 22,
              color: isSelected ? _primaryGreen : const Color(0xFF9CA3AF),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? _primaryGreen : const Color(0xFF9CA3AF),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
