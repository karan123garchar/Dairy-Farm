import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import 'feed_register_screen.dart';
import 'home_screen.dart';
import 'animal_list_screen.dart';
import 'milk_list_screen.dart';
import 'health_list_screen.dart';
import 'profile_screen.dart';
import 'farm_list_screen.dart';

// ─────────────────────────────────────────────
// Feed Item Model
// ─────────────────────────────────────────────
class FeedItem {
  final String id;
  final String title;
  final String description;
  final String statusBadge;
  final Color badgeBg;
  final Color badgeTextColor;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  int currentStockKg;
  final int totalCapacityKg;
  final Color progressColor;
  final Color stockTextColor;
  final Map<String, dynamic>? rawRecord;

  FeedItem({
    required this.id,
    required this.title,
    required this.description,
    required this.statusBadge,
    required this.badgeBg,
    required this.badgeTextColor,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.currentStockKg,
    required this.totalCapacityKg,
    required this.progressColor,
    required this.stockTextColor,
    this.rawRecord,
  });

  double get stockRatio => (currentStockKg / totalCapacityKg).clamp(0.0, 1.0);
}

// ─────────────────────────────────────────────
// Feed Management Screen
// ─────────────────────────────────────────────
typedef FeedScreen = FeedListScreen;

class FeedListScreen extends StatefulWidget {
  final Map<String, dynamic>? farm;
  final int initialTabIndex;

  const FeedListScreen({
    super.key,
    this.farm,
    this.initialTabIndex = 0,
  });

  @override
  State<FeedListScreen> createState() => _FeedListScreenState();
}

class _FeedListScreenState extends State<FeedListScreen> {
  static const Color _primaryGreen = Color(0xFF0C3823);
  static const Color _bg = Color(0xFFEFF6F1);

  bool _isLoading = true;
  List<dynamic> _feeds = [];
  List<dynamic> _filteredFeeds = [];
  List<FeedItem> _feedItems = [];

  String _searchQuery = '';
  final TextEditingController _searchCtrl = TextEditingController();

  Map<String, dynamic>? _user;
  String _farmName = 'Krishna Feed & Nutrition';
  int _totalAnimals = 0;
  double _totalFeedAllocatedKg = 0.0;

  @override
  void initState() {
    super.initState();
    _loadUser();
    _loadData();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadUser() async {
    final u = await AuthService.getUser();
    if (mounted) setState(() => _user = u);
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    final farmId = widget.farm != null
        ? (widget.farm!['id'] is int
            ? widget.farm!['id'] as int
            : int.tryParse(widget.farm!['id']?.toString() ?? ''))
        : null;

    if (widget.farm != null && widget.farm!['name'] != null) {
      _farmName = '${widget.farm!['name']} Feed & Nutrition';
    }

    final feedRes = await AuthService.getFeeds(farmId: farmId);
    final animalRes = await AuthService.getAnimals(farmId: farmId);

    if (!mounted) return;

    List<dynamic> fList = [];
    if (feedRes['success'] == true && feedRes['data'] is List) {
      fList = feedRes['data'] as List<dynamic>;
    }

    int animCount = 0;
    if (animalRes['success'] == true && animalRes['data'] != null) {
      final aData = animalRes['data'];
      if (aData is List) {
        animCount = aData.length;
      } else if (aData is Map) {
        final l = aData['animals'] ?? aData['data'];
        if (l is List) animCount = l.length;
      }
    }

    // Calculate total feed allocated from logs
    double sumKg = 0;
    for (final f in fList) {
      final q = double.tryParse(f['quantity']?.toString() ?? '0') ?? 0.0;
      sumKg += q;
    }

    // Build feed inventory items combining core nutritional rations and live logs
    final List<FeedItem> items = [
      FeedItem(
        id: 'f1',
        title: 'Cattle Feed Pellets',
        description: 'High-protein balanced diet for dairy cows.',
        statusBadge: 'Optimal',
        badgeBg: const Color(0xFFDCFCE7),
        badgeTextColor: const Color(0xFF166534),
        icon: Icons.rice_bowl_outlined,
        iconBg: const Color(0xFFDCFCE7),
        iconColor: const Color(0xFF15803D),
        currentStockKg: 850,
        totalCapacityKg: 1000,
        progressColor: const Color(0xFF15803D),
        stockTextColor: const Color(0xFF111827),
      ),
      FeedItem(
        id: 'f2',
        title: 'Green Hydroponic Fodder',
        description: 'Fresh maize & sorghum organic grass.',
        statusBadge: 'Low Stock',
        badgeBg: const Color(0xFFFEE2E2),
        badgeTextColor: const Color(0xFF991B1B),
        icon: Icons.grass,
        iconBg: const Color(0xFFFEF3C7),
        iconColor: const Color(0xFFD97706),
        currentStockKg: 180,
        totalCapacityKg: 1000,
        progressColor: const Color(0xFFDC2626),
        stockTextColor: const Color(0xFFDC2626),
      ),
      FeedItem(
        id: 'f3',
        title: 'Dry Hay Bales',
        description: 'High-fiber sun-cured hay for digestion.',
        statusBadge: 'Moderate',
        badgeBg: const Color(0xFFE0F2FE),
        badgeTextColor: const Color(0xFF0369A1),
        icon: Icons.agriculture_outlined,
        iconBg: const Color(0xFFE0F2FE),
        iconColor: const Color(0xFF0284C7),
        currentStockKg: 460,
        totalCapacityKg: 1000,
        progressColor: const Color(0xFFD97706),
        stockTextColor: const Color(0xFFD97706),
      ),
    ];

    // If there are real backend feed entries, incorporate them into inventory
    for (final f in fList) {
      final name = (f['feed_name'] ?? 'Custom Feed').toString();
      final q = (double.tryParse(f['quantity']?.toString() ?? '0') ?? 0.0).toInt();
      final cat = f['category']?['name']?.toString() ?? 'Dietary Feed';
      final id = f['id']?.toString() ?? 'f_dyn';

      // Check if already in standard list
      final existingIndex = items.indexWhere(
          (it) => it.title.toLowerCase().contains(name.toLowerCase()));
      if (existingIndex >= 0) {
        items[existingIndex].currentStockKg =
            (items[existingIndex].currentStockKg + q).clamp(0, 1000);
      } else if (items.length < 5) {
        final ratio = q / 500.0;
        final isLow = ratio < 0.25;
        items.add(
          FeedItem(
            id: id,
            title: name,
            description: cat,
            statusBadge: isLow ? 'Low Stock' : 'Optimal',
            badgeBg: isLow ? const Color(0xFFFEE2E2) : const Color(0xFFDCFCE7),
            badgeTextColor: isLow ? const Color(0xFF991B1B) : const Color(0xFF166534),
            icon: Icons.grain_outlined,
            iconBg: const Color(0xFFF0FDF4),
            iconColor: const Color(0xFF15803D),
            currentStockKg: q > 0 ? q : 300,
            totalCapacityKg: 500,
            progressColor: isLow ? const Color(0xFFDC2626) : const Color(0xFF15803D),
            stockTextColor: isLow ? const Color(0xFFDC2626) : const Color(0xFF111827),
            rawRecord: f as Map<String, dynamic>?,
          ),
        );
      }
    }

    setState(() {
      _feeds = fList;
      _totalAnimals = animCount > 0 ? animCount : 150;
      _totalFeedAllocatedKg = sumKg > 0 ? sumKg : 1200.0;
      _feedItems = items;
      _isLoading = false;
    });

    _applyFilter();
  }

  void _applyFilter() {
    setState(() {
      _filteredFeeds = _feeds.where((f) {
        final name = (f['feed_name'] ?? '').toString().toLowerCase();
        final cat = (f['category']?['name'] ?? '').toString().toLowerCase();
        final tag = (f['animal']?['tag_number'] ?? f['animal']?['name'] ?? '')
            .toString()
            .toLowerCase();
        final notes = (f['notes'] ?? '').toString().toLowerCase();
        final q = _searchQuery.toLowerCase();
        return q.isEmpty ||
            name.contains(q) ||
            cat.contains(q) ||
            tag.contains(q) ||
            notes.contains(q);
      }).toList();
    });
  }

  Future<void> _deleteFeedRecord(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Feed Log',
            style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF111827))),
        content: const Text('Are you sure you want to remove this feeding entry?'),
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

    if (confirm == true) {
      final res = await AuthService.deleteFeed(id);
      if (!mounted) return;
      if (res['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Feed record deleted successfully.')),
        );
        _loadData();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: _buildDrawer(context),
      backgroundColor: _bg,
      appBar: _buildAppBar(),
      body: RefreshIndicator(
        onRefresh: _loadData,
        color: _primaryGreen,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Top Farm Banner ──
              _buildHeroBanner(),

              const Padding(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 10),
                child: Text(
                  'Feed Inventory & Stock Levels',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: _primaryGreen,
                    letterSpacing: -0.3,
                  ),
                ),
              ),

              // ── Feed Inventory Cards ──
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: ListView.separated(
                  physics: const NeverScrollableScrollPhysics(),
                  shrinkWrap: true,
                  itemCount: _feedItems.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 14),
                  itemBuilder: (context, index) {
                    return _buildFeedCard(_feedItems[index]);
                  },
                ),
              ),
              const SizedBox(height: 16),

              // ── Cost Analysis Card ──
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _buildCostAnalysisCard(),
              ),

              // ── Recent Feeding Logs (API entries) ──
              if (_feeds.isNotEmpty) ...[
                const SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _buildRecentFeedingLogs(),
                ),
              ],

              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final res = await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => FeedRegisterScreen(farm: widget.farm),
            ),
          );
          if (res == true) _loadData();
        },
        backgroundColor: _primaryGreen,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text(
          'Log Feed / Ration',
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
        'Feed Management',
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
      centerTitle: true,
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh_rounded, color: Colors.white, size: 22),
          onPressed: _loadData,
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

  // ── Hero Banner ──────────────────────────────────────────
  Widget _buildHeroBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      color: Colors.white,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _primaryGreen.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.grass_outlined,
                color: _primaryGreen, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _farmName,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF111827),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Daily feed allocation: ${_totalFeedAllocatedKg.toStringAsFixed(0)} kg / day across $_totalAnimals cattle',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF6B7280),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Feed Card Container ──────────────────────────────────
  Widget _buildFeedCard(FeedItem item) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: item.iconBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(item.icon, color: item.iconColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.description,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: item.badgeBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  item.statusBadge,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: item.badgeTextColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Stock Gauge Progress Bar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Stock Gauge',
                style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF6B7280),
                    fontWeight: FontWeight.w500),
              ),
              Text(
                '${item.currentStockKg} / ${item.totalCapacityKg} kg',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: item.stockTextColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: item.stockRatio,
              minHeight: 8,
              backgroundColor: const Color(0xFFF3F4F6),
              valueColor: AlwaysStoppedAnimation<Color>(item.progressColor),
            ),
          ),
        ],
      ),
    );
  }

  // ── Cost Analysis Card ───────────────────────────────────
  Widget _buildCostAnalysisCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.analytics_outlined, color: _primaryGreen, size: 20),
              SizedBox(width: 8),
              Text(
                'Monthly Feed Budget & Cost',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF111827),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Text('Monthly Spent (Est.)',
                  style: TextStyle(fontSize: 13, color: Color(0xFF6B7280))),
              Text('₹ 1,45,000',
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF111827))),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Text('Cost per Litre Milk',
                  style: TextStyle(fontSize: 13, color: Color(0xFF6B7280))),
              Text('₹ 22.4 / L',
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF15803D))),
            ],
          ),
        ],
      ),
    );
  }

  // ── Recent Feeding Logs List ─────────────────────────────
  Widget _buildRecentFeedingLogs() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Recent Feeding Logs',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF111827),
                ),
              ),
              Text(
                '${_filteredFeeds.length} logs',
                style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Search
          Container(
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE5E7EB)),
            ),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) {
                _searchQuery = v.trim();
                _applyFilter();
              },
              style: const TextStyle(fontSize: 13),
              decoration: const InputDecoration(
                hintText: 'Search feed logs...',
                hintStyle: TextStyle(fontSize: 12, color: Color(0xFF9CA3AF)),
                prefixIcon: Icon(Icons.search, size: 18, color: Color(0xFF9CA3AF)),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 9),
              ),
            ),
          ),
          const SizedBox(height: 12),

          if (_isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: CircularProgressIndicator(color: _primaryGreen),
              ),
            )
          else
            ListView.separated(
            physics: const NeverScrollableScrollPhysics(),
            shrinkWrap: true,
            itemCount: _filteredFeeds.length,
            separatorBuilder: (_, __) =>
                const Divider(height: 14, color: Color(0xFFF3F4F6)),
            itemBuilder: (ctx, i) {
              final f = _filteredFeeds[i] as Map<String, dynamic>;
              final id = f['id'] is int ? f['id'] as int : 0;
              final name = (f['feed_name'] ?? 'Feed').toString();
              final q = (f['quantity'] ?? '0').toString();
              final date = (f['feeding_date'] ?? f['created_at'] ?? '').toString();
              final cat = (f['category']?['name'] ?? 'Ration').toString();

              return Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCFCE7),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.grass_rounded,
                        size: 20, color: Color(0xFF15803D)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF111827),
                          ),
                        ),
                        Text(
                          '$cat • ${date.length >= 10 ? date.substring(0, 10) : date}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF6B7280),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '$q kg',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: _primaryGreen,
                    ),
                  ),
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert, size: 18, color: Color(0xFF9E9E9E)),
                    onSelected: (val) async {
                      if (val == 'edit') {
                        final res = await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => FeedRegisterScreen(
                              farm: widget.farm,
                              existingRecord: f,
                            ),
                          ),
                        );
                        if (res == true) _loadData();
                      } else if (val == 'delete' && id > 0) {
                        _deleteFeedRecord(id);
                      }
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(value: 'edit', child: Text('Edit')),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Text('Delete', style: TextStyle(color: Color(0xFFDC2626))),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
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
                      MaterialPageRoute(builder: (_) => const AnimalListScreen()),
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
                      MaterialPageRoute(builder: (_) => const HealthListScreen()),
                    ),
                  ),
                  _buildDrawerTile(
                    icon: Icons.grass_rounded,
                    title: 'Feed Management',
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
                  MaterialPageRoute(builder: (_) => const AnimalListScreen()),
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
                icon: Icons.health_and_safety_rounded,
                label: 'Health',
                isSelected: false,
                onTap: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const HealthListScreen()),
                ),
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
