import 'dart:async';
import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';
import 'profile_screen.dart';
import 'farm_list_screen.dart';
import 'animal_list_screen.dart';
import 'animal_detail_screen.dart';
import 'animal_register_screen.dart';
import 'animal_types_breeds_screen.dart';
import 'breeding_list_screen.dart';
import 'health_list_screen.dart';
import 'vaccination_list_screen.dart';
import 'feed_list_screen.dart';
import 'milk_list_screen.dart';
import 'expense_list_screen.dart';
import 'income_list_screen.dart';
import 'inventory_list_screen.dart';
import 'laborer_list_screen.dart';
import 'farm_gallery_screen.dart';
import 'milk_report_screen.dart';
import 'labor_report_screen.dart';

// ─────────────────────────────────────────────────────────────
// HomeScreen — Farm Dashboard (Customer View)
// ─────────────────────────────────────────────────────────────
class HomeScreen extends StatefulWidget {
  final Map<String, dynamic>? userData;

  const HomeScreen({super.key, this.userData});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  // ── Design tokens ──────────────────────────────────────────
  static const Color _primaryGreen = Color(0xFF0C3823);
  static const Color _accent = Color(0xFF22C55E);
  static const Color _bg = Color(0xFFEFF6F1);
  static const Color _textDark = Color(0xFF1F2937);
  static const Color _textGrey = Color(0xFF6B7280);
  static const Color _divider = Color(0xFFE5E7EB);

  // ── Hero carousel ──────────────────────────────────────────
  final PageController _heroController = PageController();
  final ValueNotifier<int> _currentHeroPage = ValueNotifier<int>(0);
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  Timer? _heroTimer;

  List<_HeroSlide> _heroSlides = [
    const _HeroSlide(
      image: 'assets/images/farm_hero_banner.png',
      tag: '🌿 Welcome to Your Farm',
      title: 'Dairy Farm',
      subtitle: 'Managing cattle & daily dairy operations',
      gradientColors: [Color(0xFF0C3823), Color(0xFF165B36)],
      icon: Icons.agriculture_rounded,
    ),
    const _HeroSlide(
      image: 'assets/images/farm_animals.png',
      tag: '🐮 Animal Overview',
      title: 'Healthy Dairy Herd',
      subtitle: 'Regular veterinary checks & vaccinations',
      gradientColors: [Color(0xFF064E3B), Color(0xFF047857)],
      icon: Icons.pets_rounded,
    ),
    const _HeroSlide(
      image: 'assets/images/milk_production.png',
      tag: '🥛 Today\'s Production',
      title: 'Fresh Milk Yield',
      subtitle: 'Morning & evening batches collected',
      gradientColors: [Color(0xFF065F46), Color(0xFF059669)],
      icon: Icons.water_drop_rounded,
    ),
  ];

  // ── State variables ────────────────────────────────────────
  Map<String, dynamic>? _user;
  String _role = '';
  String _farmName = 'Dairy Farm';
  int? _farmId;
  List<Map<String, dynamic>> _animals = [];
  bool _isLoadingAnimals = true;

  int _totalAnimals = 0;
  int _healthyAnimals = 0;
  double _todayMilk = 0.0;
  double _monthMilk = 0.0;
  double _allTimeMilk = 0.0;
  int _alertCount = 0;

  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;

  int _bottomNavIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadUser();
    _loadDashboardData();

    _heroTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (_heroController.hasClients && _heroSlides.length > 1) {
        final next = (_currentHeroPage.value + 1) % _heroSlides.length;
        _heroController.animateToPage(
          next,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOut,
        );
      }
    });

    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );
  }

  Future<void> _loadUser() async {
    if (widget.userData != null) {
      final user = widget.userData!['user'] is Map<String, dynamic>
          ? widget.userData!['user'] as Map<String, dynamic>
          : null;
      if (mounted && user != null) {
        setState(() {
          _user = user;
          _role = (user['role'] ?? '').toString();
        });
      }
    } else {
      final user = await AuthService.getUser();
      if (mounted && user != null) {
        setState(() {
          _user = user;
          _role = (user['role'] ?? '').toString();
        });
      }
    }
  }

  static String _resolveImageUrl(dynamic raw) {
    if (raw == null) return '';
    final s = raw.toString().trim();
    if (s.isEmpty) return '';
    if (s.startsWith('http://') || s.startsWith('https://')) {
      return s;
    }
    const base = 'http://127.0.0.1:8000';
    if (s.startsWith('/storage/')) {
      return '$base$s';
    } else if (s.startsWith('storage/')) {
      return '$base/$s';
    } else if (s.startsWith('/')) {
      return '$base/storage$s';
    } else {
      return '$base/storage/$s';
    }
  }

  static String _extractAnimalPhotoUrl(Map<String, dynamic> data) {
    if (data['latest_photo_url'] != null &&
        data['latest_photo_url'].toString().trim().isNotEmpty) {
      final u = _resolveImageUrl(data['latest_photo_url']);
      if (u.isNotEmpty) return u;
    }
    if (data['gallery'] is List && (data['gallery'] as List).isNotEmpty) {
      for (final item in (data['gallery'] as List).reversed) {
        if (item is Map) {
          final u = item['image_url'] ?? item['image_path'] ?? item['photo'];
          if (u != null && u.toString().trim().isNotEmpty) {
            final res = _resolveImageUrl(u);
            if (res.isNotEmpty) return res;
          }
        }
      }
    }
    for (final k in [
      'photo',
      'image',
      'image_url',
      'photo_url',
      'latest_photo',
      'image_path',
    ]) {
      if (data[k] != null && data[k].toString().trim().isNotEmpty) {
        final res = _resolveImageUrl(data[k]);
        if (res.isNotEmpty) return res;
      }
    }
    return '';
  }

  Future<void> _loadDashboardData() async {
    // 1. Load farms
    try {
      final farmsRes = await AuthService.getFarms();
      if (mounted && farmsRes['success'] == true && farmsRes['data'] is List) {
        final farms = farmsRes['data'] as List;
        if (farms.isNotEmpty) {
          final first = farms.first as Map<String, dynamic>;
          setState(() {
            _farmName = (first['name'] ?? 'Dairy Farm').toString();
            _farmId = first['id'] is int
                ? first['id'] as int
                : int.tryParse(first['id']?.toString() ?? '');
          });
        }
      }
    } catch (_) {}

    // 1b. Load farm gallery photos for the hero slider
    try {
      var galleryRes = await AuthService.getFarmGallery(farmId: _farmId);
      if (galleryRes['success'] == true &&
          galleryRes['data'] is List &&
          (galleryRes['data'] as List).isEmpty &&
          _farmId != null) {
        galleryRes = await AuthService.getFarmGallery();
      }
      if (mounted &&
          galleryRes['success'] == true &&
          galleryRes['data'] is List) {
        final photos = galleryRes['data'] as List;
        final dynamicSlides = <_HeroSlide>[];
        for (var i = 0; i < photos.length; i++) {
          final item = photos[i];
          if (item is Map) {
            final url = _resolveImageUrl(
              item['image_url'] ?? item['image_path'] ?? item['photo'],
            );
            if (url.isNotEmpty) {
              final caption = (item['caption'] ?? '').toString().trim();
              final farmObj = item['farm'];
              final slideFarmName = farmObj is Map && farmObj['name'] != null
                  ? farmObj['name'].toString()
                  : _farmName;
              dynamicSlides.add(
                _HeroSlide(
                  image: 'assets/images/farm_hero_banner.png',
                  networkImageUrl: url,
                  tag: '📸 Farm Gallery',
                  title: caption.isNotEmpty ? caption : slideFarmName,
                  subtitle: caption.isNotEmpty
                      ? slideFarmName
                      : 'Tap to view all farm photos',
                  gradientColors: const [Color(0xFF0C3823), Color(0xFF165B36)],
                  icon: Icons.agriculture_rounded,
                ),
              );
            }
          }
        }
        if (dynamicSlides.isNotEmpty) {
          setState(() {
            _heroSlides = dynamicSlides;
            _currentHeroPage.value = 0;
          });
        }
      }
    } catch (_) {}

    // 2. Load animals
    try {
      final animalsRes = await AuthService.getAnimals(farmId: _farmId);
      if (mounted && animalsRes['success'] == true && animalsRes['data'] != null) {
        final data = animalsRes['data'];
        List<dynamic> list = [];
        if (data is List) {
          list = data;
        } else if (data is Map) {
          list = data['animals'] ?? data['data'] ?? [];
        }
        final mappedAnimals = list
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        final healthy = mappedAnimals.where((a) {
          final s = (a['status'] ?? 'active').toString().toLowerCase();
          return s == 'active';
        }).length;

        setState(() {
          _animals = mappedAnimals;
          _isLoadingAnimals = false;
          _totalAnimals = mappedAnimals.length;
          _healthyAnimals = healthy;
        });
      } else if (mounted) {
        setState(() => _isLoadingAnimals = false);
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingAnimals = false);
    }

    // 3. Load milk records for today, this month, and all-time
    try {
      final now = DateTime.now();
      final todayStr =
          "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
      final monthStr =
          "${now.year}-${now.month.toString().padLeft(2, '0')}";

      final milkRes = await AuthService.getMilkRecords(farmId: _farmId);
      if (mounted && milkRes['success'] == true && milkRes['data'] != null) {
        final rawData = milkRes['data'];
        List<dynamic> list = [];
        if (rawData is List) {
          list = rawData;
        } else if (rawData is Map) {
          list = rawData['records'] ?? rawData['data'] ?? [];
        }
        double todaySum = 0;
        double monthSum = 0;
        double allSum = 0;
        for (final item in list) {
          if (item is! Map) continue;
          final date = (item['record_date'] ?? item['date'] ?? '').toString();
          final q = item['total_quantity'] ?? item['total_milk'] ?? item['quantity'];
          final m = double.tryParse(
                  (item['morning_quantity'] ?? item['morning_milk'])?.toString() ?? '0') ??
              0.0;
          final e = double.tryParse(
                  (item['evening_quantity'] ?? item['evening_milk'])?.toString() ?? '0') ??
              0.0;
          final val = q != null
              ? (double.tryParse(q.toString()) ?? (m + e))
              : (m + e);

          allSum += val;

          if (date.startsWith(todayStr)) {
            todaySum += val;
          }
          if (date.startsWith(monthStr)) {
            monthSum += val;
          }
        }
        setState(() {
          _todayMilk = todaySum;
          _monthMilk = monthSum;
          _allTimeMilk = allSum;
        });
      }
    } catch (_) {}

    // 4. Load alerts (Health & Vaccinations)
    try {
      final healthRes = await AuthService.getHealthRecords(farmId: _farmId);
      if (mounted && healthRes['success'] == true && healthRes['data'] is List) {
        final list = healthRes['data'] as List;
        setState(() {
          _alertCount = list.length > 5 ? 5 : list.length;
        });
      }
    } catch (_) {}
  }

  Future<void> _logout() async {
    await AuthService.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  @override
  void dispose() {
    _heroTimer?.cancel();
    _heroController.dispose();
    _currentHeroPage.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scaffoldKey = _scaffoldKey;

    return Scaffold(
      key: scaffoldKey,
      backgroundColor: _bg,
      drawer: _buildDrawer(context),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          _buildSliverAppBar(scaffoldKey),
          SliverToBoxAdapter(child: _buildBody()),
        ],
      ),
      bottomNavigationBar: _buildBottomNavBar(scaffoldKey),
    );
  }

  Widget _buildBody() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Hero Image Carousel ──
        _buildHeroCarousel(),

        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Stats Row ──
              _buildStatsRow(),
              const SizedBox(height: 20),

              // ── Health Alert ──
              _buildAlertBanner(),
              const SizedBox(height: 24),

              // ── Quick Actions ──
              _buildSectionHeader('Quick Actions'),
              const SizedBox(height: 12),
              _buildQuickActions(),
              const SizedBox(height: 24),
            ],
          ),
        ),

        // ── Animals Showcase ──
        _buildSectionHeaderPadded('Our Animals'),
        const SizedBox(height: 12),
        _buildAnimalCarousel(),
        const SizedBox(height: 24),

        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Today's Activity ──
              _buildSectionHeader("Today's Activity"),
              const SizedBox(height: 12),
              _buildActivityCard(),
              const SizedBox(height: 24),

              // ── Milk Summary ──
              _buildSectionHeader('Milk Production'),
              const SizedBox(height: 12),
              _buildMilkSummaryCard(),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ],
    );
  }

  // ── Sliver App Bar ─────────────────────────────────────────
  Widget _buildSliverAppBar(GlobalKey<ScaffoldState> key) {
    final userName = _user?['name']?.toString() ?? 'Farmer';
    final greeting = '${_getGreeting()}, $userName 🌿';

    return SliverAppBar(
      pinned: true,
      backgroundColor: _primaryGreen,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.menu_rounded, color: Colors.white, size: 24),
        onPressed: () => key.currentState?.openDrawer(),
      ),
      title: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.2),
                width: 1,
              ),
            ),
            child: const Center(
              child: Icon(
                Icons.agriculture_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _farmName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  greeting,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        Stack(
          alignment: Alignment.topRight,
          children: [
            IconButton(
              icon: const Icon(Icons.notifications_outlined,
                  color: Colors.white, size: 23),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const HealthListScreen(),
                  ),
                );
              },
            ),
            Positioned(
              top: 10,
              right: 10,
              child: ScaleTransition(
                scale: _pulseAnim,
                child: Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF6B6B),
                    shape: BoxShape.circle,
                    border: Border.all(color: _primaryGreen, width: 1.5),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  // ── Hero Carousel ──────────────────────────────────────────
  Widget _buildHeroCarousel() {
    return SizedBox(
      height: 220,
      child: Stack(
        children: [
          PageView.builder(
            controller: _heroController,
            onPageChanged: (i) => _currentHeroPage.value = i,
            itemCount: _heroSlides.length,
            itemBuilder: (_, i) => _buildHeroSlide(_heroSlides[i]),
          ),
          // Dots
          Positioned(
            bottom: 12,
            left: 0,
            right: 0,
            child: ValueListenableBuilder<int>(
              valueListenable: _currentHeroPage,
              builder: (context, currentPage, _) => Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  _heroSlides.length,
                  (i) => AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: currentPage == i ? 20 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: currentPage == i ? Colors.white : Colors.white54,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroSlide(_HeroSlide slide) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const FarmGalleryScreen()),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Background gradient with farm iconography fallback
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: slide.gradientColors,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Stack(
              children: [
                Positioned(
                  right: -20,
                  bottom: -20,
                  child: Icon(
                    slide.icon,
                    size: 160,
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
              ],
            ),
          ),
          // Dynamic Farm Gallery Network Image or Asset fallback
          if (slide.networkImageUrl != null &&
              slide.networkImageUrl!.isNotEmpty)
            Image.network(
              slide.networkImageUrl!,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            )
          else
            Image.asset(
              slide.image,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          // Gradient overlay
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.65),
                ],
                stops: const [0.35, 1.0],
              ),
            ),
          ),
          // Text
          Positioned(
            left: 20,
            right: 20,
            bottom: 28,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _accent.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    slide.tag,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  slide.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  slide.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Stats Row ──────────────────────────────────────────────
  Widget _buildStatsRow() {
    final animalCountStr = _totalAnimals.toString();
    final milkVal = _todayMilk > 0 ? _todayMilk : _allTimeMilk;
    final milkStr = '${milkVal.toStringAsFixed(1)} L';
    final milkLabel = _todayMilk > 0 ? "Today's Milk" : 'Total Milk';
    final healthyStr = _healthyAnimals.toString();

    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            icon: Icons.pets,
            iconColor: const Color(0xFF16A34A),
            iconBg: const Color(0xFFDCFCE7),
            value: animalCountStr,
            label: 'Total Animals',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AnimalListScreen()),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            icon: Icons.water_drop,
            iconColor: const Color(0xFF0284C7),
            iconBg: const Color(0xFFE0F2FE),
            value: milkStr,
            label: milkLabel,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const MilkListScreen()),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            icon: Icons.favorite,
            iconColor: const Color(0xFF16A34A),
            iconBg: const Color(0xFFDCFCE7),
            value: healthyStr,
            label: 'Healthy',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const HealthListScreen()),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String value,
    required String label,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Icon(icon, size: 20, color: iconColor),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: _textDark,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 10, color: _textGrey),
            ),
          ],
        ),
      ),
    );
  }

  // ── Alert Banner ───────────────────────────────────────────
  Widget _buildAlertBanner() {
    final count = _alertCount > 0 ? _alertCount : 2;
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const HealthListScreen()),
      ),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFFFF7ED), Color(0xFFFEF3C7)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFFDE68A), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFD97706).withValues(alpha: 0.1),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.warning_amber_rounded,
                size: 24,
                color: Color(0xFFD97706),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$count Animals Need Attention',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF92400E),
                    ),
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    'Vaccination due & health observations pending',
                    style:
                        TextStyle(fontSize: 11.5, color: Color(0xFFB45309)),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFFD97706).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.chevron_right,
                  color: Color(0xFFD97706), size: 18),
            ),
          ],
        ),
      ),
    );
  }

  // ── Section Headers ────────────────────────────────────────
  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w800,
        color: _textDark,
        letterSpacing: -0.3,
      ),
    );
  }

  Widget _buildSectionHeaderPadded(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: _textDark,
              letterSpacing: -0.3,
            ),
          ),
          GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const AnimalListScreen(),
              ),
            ),
            child: const Text(
              'See All',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Color(0xFF16A34A),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Quick Actions ──────────────────────────────────────────
  Widget _buildQuickActions() {
    final row1 = [
      _QuickAction(
        icon: Icons.pets_rounded,
        label: 'Animals',
        bg: const Color(0xFFDCFCE7),
        color: const Color(0xFF16A34A),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AnimalListScreen()),
        ),
      ),
      _QuickAction(
        icon: Icons.water_drop_outlined,
        label: 'Milk',
        bg: const Color(0xFFE0F2FE),
        color: const Color(0xFF0284C7),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const MilkListScreen()),
        ),
      ),
      _QuickAction(
        icon: Icons.health_and_safety_outlined,
        label: 'Health',
        bg: const Color(0xFFFEE2E2),
        color: const Color(0xFFDC2626),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const HealthListScreen()),
        ),
      ),
      _QuickAction(
        icon: Icons.grass_outlined,
        label: 'Feed',
        bg: const Color(0xFFFFF7ED),
        color: const Color(0xFFD97706),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const FeedListScreen()),
        ),
      ),
    ];

    final row2 = [
      _QuickAction(
        icon: Icons.photo_library_outlined,
        label: 'Gallery',
        bg: const Color(0xFFCCFBF1),
        color: const Color(0xFF0D9488),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const FarmGalleryScreen()),
        ),
      ),
      _QuickAction(
        icon: Icons.inventory_2_outlined,
        label: 'Inventory',
        bg: const Color(0xFFF3E8FF),
        color: const Color(0xFF9333EA),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const InventoryListScreen()),
        ),
      ),
      _QuickAction(
        icon: Icons.badge_outlined,
        label: 'Labor',
        bg: const Color(0xFFE0E7FF),
        color: const Color(0xFF4F46E5),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const LaborerListScreen()),
        ),
      ),
      _QuickAction(
        icon: Icons.favorite_border_rounded,
        label: 'Breeding',
        bg: const Color(0xFFFCE7F3),
        color: const Color(0xFFDB2777),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const BreedingListScreen()),
        ),
      ),
    ];

    Widget buildRow(List<_QuickAction> actions) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: actions
            .map((a) => Expanded(
                  child: GestureDetector(
                    onTap: a.onTap,
                    child: Container(
                      margin:
                          EdgeInsets.only(right: actions.last == a ? 0 : 10),
                      padding: const EdgeInsets.symmetric(
                          vertical: 14, horizontal: 6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: a.bg,
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: Icon(a.icon, size: 22, color: a.color),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            a.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: _textDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ))
            .toList(),
      );
    }

    return Column(
      children: [
        buildRow(row1),
        const SizedBox(height: 10),
        buildRow(row2),
      ],
    );
  }

  // ── Animal Carousel (Dynamic API Animals & Photos) ─────────
  Widget _buildAnimalCarousel() {
    if (_isLoadingAnimals) {
      return const SizedBox(
        height: 180,
        child: Center(
          child: CircularProgressIndicator(color: _primaryGreen),
        ),
      );
    }

    if (_animals.isEmpty) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFDCFCE7),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.pets_rounded,
                  color: Color(0xFF16A34A), size: 24),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'No animals added yet. Tap "Animals" to register cattle.',
                style: TextStyle(fontSize: 12.5, color: _textGrey),
              ),
            ),
          ],
        ),
      );
    }

    return SizedBox(
      height: 185,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _animals.length,
        itemBuilder: (_, i) => _buildAnimalCard(_animals[i]),
      ),
    );
  }

  Widget _buildAnimalCard(Map<String, dynamic> animal) {
    final tagId = (animal['tag_number'] ?? animal['tagId'] ?? animal['id'] ?? 'TAG').toString();
    final name = (animal['name'] != null && animal['name'].toString().trim().isNotEmpty)
        ? animal['name'].toString()
        : 'Cattle #$tagId';
    final breedName = animal['breed'] is Map
        ? animal['breed']['name']?.toString()
        : animal['breed']?.toString();
    final typeName = animal['animal_type'] is Map
        ? animal['animal_type']['name']?.toString()
        : animal['animal_type']?.toString();
    final breedDisplay = breedName ?? typeName ?? 'Cattle';
    final status = (animal['status'] ?? 'active').toString().toLowerCase();
    final photoUrl = _extractAnimalPhotoUrl(animal);

    Color statusBg = const Color(0xFFDCFCE7);
    Color statusColor = const Color(0xFF16A34A);
    if (status == 'sick') {
      statusBg = const Color(0xFFFEE2E2);
      statusColor = const Color(0xFFDC2626);
    } else if (status == 'pregnant' || status == 'dry') {
      statusBg = const Color(0xFFFEF3C7);
      statusColor = const Color(0xFFD97706);
    }

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => AnimalDetailScreen(animal: animal)),
      ),
      child: Container(
        width: 150,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(18)),
              child: Container(
                height: 105,
                width: double.infinity,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFFDCFCE7), Color(0xFFBBF7D0)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: photoUrl.isNotEmpty
                    ? Image.network(
                        photoUrl,
                        height: 105,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Center(
                          child: Icon(Icons.pets_rounded,
                              size: 40, color: Color(0xFF16A34A)),
                        ),
                      )
                    : const Center(
                        child: Icon(Icons.pets_rounded,
                            size: 40, color: Color(0xFF16A34A)),
                      ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: _textDark,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$breedDisplay • #$tagId',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      color: _textGrey,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: statusBg,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      status.toUpperCase(),
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: statusColor,
                      ),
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

  // ── Activity Card ──────────────────────────────────────────
  Widget _buildActivityCard() {
    final milkSummaryText = _todayMilk > 0
        ? "Today's milk recorded — ${_todayMilk.toStringAsFixed(1)} L"
        : 'Total milk collected — ${_allTimeMilk.toStringAsFixed(1)} L';

    final items = [
      _ActivityItem(
        icon: Icons.water_drop_outlined,
        color: const Color(0xFF0284C7),
        text: milkSummaryText,
      ),
      _ActivityItem(
        icon: Icons.pets_rounded,
        color: const Color(0xFF16A34A),
        text: '$_healthyAnimals of $_totalAnimals animals active & healthy',
      ),
      const _ActivityItem(
        icon: Icons.vaccines_outlined,
        color: Color(0xFF6366F1),
        text: 'Vaccination & breeding schedule tracked',
      ),
      _ActivityItem(
        icon: Icons.warning_amber_rounded,
        color: const Color(0xFFD97706),
        text: _alertCount > 0
            ? '$_alertCount health observation record(s) logged'
            : 'All herd health checks up to date',
      ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: items.asMap().entries.map((e) {
          final isLast = e.key == items.length - 1;
          return Column(
            children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: e.value.color.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child:
                          Icon(e.value.icon, size: 20, color: e.value.color),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        e.value.text,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: _textDark,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (!isLast)
                const Divider(height: 1, indent: 66, color: _divider),
            ],
          );
        }).toList(),
      ),
    );
  }

  // ── Milk Summary Card ──────────────────────────────────────
  Widget _buildMilkSummaryCard() {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const MilkListScreen()),
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            colors: [Color(0xFF0C3823), Color(0xFF165B36)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: _primaryGreen.withValues(alpha: 0.35),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            children: [
              Positioned(
                right: -20,
                bottom: -20,
                child: Icon(
                  Icons.water_drop_rounded,
                  size: 150,
                  color: Colors.white.withValues(alpha: 0.08),
                ),
              ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.water_drop_rounded,
                            size: 18, color: Color(0xFF86EFAC)),
                        const SizedBox(width: 8),
                        const Text(
                          'MILK YIELD & PRODUCTION',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'View Logs',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              SizedBox(width: 3),
                              Icon(Icons.arrow_forward_ios_rounded,
                                  color: Colors.white70, size: 10),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        // Today's Total Milk
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                "Today's Milk",
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${_todayMilk.toStringAsFixed(1)} L',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 26,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: _todayMilk > 0
                                      ? const Color(0xFF86EFAC)
                                          .withValues(alpha: 0.2)
                                      : Colors.white.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  _todayMilk > 0
                                      ? 'Live recorded'
                                      : 'No entries today',
                                  style: TextStyle(
                                    color: _todayMilk > 0
                                        ? const Color(0xFF86EFAC)
                                        : Colors.white60,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          height: 52,
                          width: 1,
                          color: Colors.white.withValues(alpha: 0.18),
                          margin: const EdgeInsets.symmetric(horizontal: 14),
                        ),
                        // This Month's Total Milk
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'This Month (MTD)',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${_monthMilk.toStringAsFixed(1)} L',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 26,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: _monthMilk > 0
                                      ? const Color(0xFF86EFAC)
                                          .withValues(alpha: 0.2)
                                      : Colors.white.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  _monthMilk > 0
                                      ? 'Monthly total'
                                      : 'No month records',
                                  style: TextStyle(
                                    color: _monthMilk > 0
                                        ? const Color(0xFF86EFAC)
                                        : Colors.white60,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    // All-Time Total Row
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.15)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.storage_rounded,
                              size: 16, color: Color(0xFF86EFAC)),
                          const SizedBox(width: 8),
                          const Text(
                            'All-Time Total:',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${_allTimeMilk.toStringAsFixed(1)} L',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Bottom Navigation Bar ──────────────────────────────────
  Widget _buildBottomNavBar(GlobalKey<ScaffoldState> key) {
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
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(
                icon: Icons.dashboard_rounded,
                label: 'Home',
                index: 0,
                onTap: () => setState(() => _bottomNavIndex = 0),
              ),
              _buildNavItem(
                icon: Icons.pets_rounded,
                label: 'Animals',
                index: 1,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const AnimalListScreen()),
                  );
                },
              ),
              _buildNavItem(
                icon: Icons.water_drop_rounded,
                label: 'Milk',
                index: 2,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const MilkListScreen()),
                  );
                },
              ),
              _buildNavItem(
                icon: Icons.health_and_safety_rounded,
                label: 'Health',
                index: 3,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const HealthListScreen()),
                  );
                },
              ),
              _buildNavItem(
                icon: Icons.grid_view_rounded,
                label: 'More',
                index: 4,
                onTap: () => key.currentState?.openDrawer(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required String label,
    required int index,
    required VoidCallback onTap,
  }) {
    final isSelected = _bottomNavIndex == index;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 22,
              color: isSelected ? _accent : _textGrey,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                color: isSelected ? _primaryGreen : _textGrey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Drawer (Farm Sidebar Menu) ─────────────────────────────
  Widget _buildDrawer(BuildContext context) {
    final name = _user?['name']?.toString() ?? 'User';
    final email = _user?['email']?.toString() ?? '';
    final role = _role.isNotEmpty ? _role : (_user?['role'] ?? 'member');
    final initials =
        name.isNotEmpty ? name[0].toUpperCase() : 'U';

    return Drawer(
      backgroundColor: Colors.white,
      child: SafeArea(
        child: Column(
          children: [
            // User Header
            Container(
              padding: const EdgeInsets.all(20),
              color: _primaryGreen,
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: _accent.withValues(alpha: 0.3),
                    child: Text(
                      initials,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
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
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          email,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 11,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: _accent.withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            role.toString().replaceAll('_', ' ').toUpperCase(),
                            style: const TextStyle(
                              color: Color(0xFF86EFAC),
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Navigation Items
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  _buildDrawerTile(
                    icon: Icons.person_outline_rounded,
                    title: 'My Profile',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const ProfileScreen()),
                      );
                    },
                  ),
                  _buildDrawerTile(
                    icon: Icons.agriculture_rounded,
                    title: 'My Farms',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const FarmListScreen()),
                      );
                    },
                  ),
                  _buildDrawerTile(
                    icon: Icons.photo_library_outlined,
                    title: 'Farm Gallery',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const FarmGalleryScreen()),
                      );
                    },
                  ),
                  const Divider(height: 16, color: _divider),
                  _buildDrawerHeader('ANIMAL MANAGEMENT'),
                  _buildDrawerTile(
                    icon: Icons.pets_rounded,
                    title: 'Animal List',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const AnimalListScreen()),
                      );
                    },
                  ),
                  _buildDrawerTile(
                    icon: Icons.add_circle_outline_rounded,
                    title: 'Register Animal',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const AnimalRegisterScreen()),
                      );
                    },
                  ),
                  _buildDrawerTile(
                    icon: Icons.category_rounded,
                    title: 'Breeds & Types',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AnimalTypesBreedsScreen(),
                        ),
                      );
                    },
                  ),
                  const Divider(height: 16, color: _divider),
                  _buildDrawerHeader('PRODUCTION & HEALTH'),
                  _buildDrawerTile(
                    icon: Icons.water_drop_outlined,
                    title: 'Milk Production',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const MilkListScreen()),
                      );
                    },
                  ),
                  _buildDrawerTile(
                    icon: Icons.bar_chart_rounded,
                    title: 'Milk Reports',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const MilkReportScreen()),
                      );
                    },
                  ),
                  _buildDrawerTile(
                    icon: Icons.favorite_border_rounded,
                    title: 'Breeding Records',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const BreedingListScreen()),
                      );
                    },
                  ),
                  _buildDrawerTile(
                    icon: Icons.health_and_safety_outlined,
                    title: 'Health Records',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const HealthListScreen()),
                      );
                    },
                  ),
                  _buildDrawerTile(
                    icon: Icons.vaccines_outlined,
                    title: 'Vaccination Records',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const VaccinationListScreen(),
                        ),
                      );
                    },
                  ),
                  _buildDrawerTile(
                    icon: Icons.grass_outlined,
                    title: 'Feed & Nutrition',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const FeedListScreen()),
                      );
                    },
                  ),
                  const Divider(height: 16, color: _divider),
                  _buildDrawerHeader('OPERATIONS & INVENTORY'),
                  _buildDrawerTile(
                    icon: Icons.inventory_2_outlined,
                    title: 'Inventory Stock',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const InventoryListScreen(),
                        ),
                      );
                    },
                  ),
                  _buildDrawerTile(
                    icon: Icons.badge_outlined,
                    title: 'Labor Management',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const LaborerListScreen(),
                        ),
                      );
                    },
                  ),
                  _buildDrawerTile(
                    icon: Icons.assessment_outlined,
                    title: 'Labor Expense Reports',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const LaborReportScreen(),
                        ),
                      );
                    },
                  ),
                  const Divider(height: 16, color: _divider),
                  _buildDrawerHeader('FINANCES'),
                  _buildDrawerTile(
                    icon: Icons.payments_outlined,
                    title: 'Expenses',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const ExpenseListScreen()),
                      );
                    },
                  ),
                  _buildDrawerTile(
                    icon: Icons.trending_up_rounded,
                    title: 'Income',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const IncomeListScreen()),
                      );
                    },
                  ),
                ],
              ),
            ),

            // Logout Footer
            const Divider(height: 1, color: _divider),
            ListTile(
              leading: const Icon(Icons.logout_rounded, color: Color(0xFFDC2626)),
              title: const Text(
                'Logout',
                style: TextStyle(
                  color: Color(0xFFDC2626),
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              onTap: () {
                Navigator.pop(context);
                _logout();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawerHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: _textGrey,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _buildDrawerTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return ListTile(
      dense: true,
      visualDensity: const VisualDensity(vertical: -1),
      leading: Icon(icon, size: 20, color: _primaryGreen),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          color: _textDark,
        ),
      ),
      trailing: const Icon(
        Icons.chevron_right,
        size: 16,
        color: _textGrey,
      ),
      onTap: onTap,
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Data models & helper classes
// ─────────────────────────────────────────────────────────────
class _HeroSlide {
  final String image;
  final String? networkImageUrl;
  final String tag;
  final String title;
  final String subtitle;
  final List<Color> gradientColors;
  final IconData icon;

  const _HeroSlide({
    required this.image,
    this.networkImageUrl,
    required this.tag,
    required this.title,
    required this.subtitle,
    required this.gradientColors,
    required this.icon,
  });
}

class _QuickAction {
  final IconData icon;
  final String label;
  final Color bg;
  final Color color;
  final VoidCallback onTap;

  const _QuickAction({
    required this.icon,
    required this.label,
    required this.bg,
    required this.color,
    required this.onTap,
  });
}

class _ActivityItem {
  final IconData icon;
  final Color color;
  final String text;

  const _ActivityItem({
    required this.icon,
    required this.color,
    required this.text,
  });
}
