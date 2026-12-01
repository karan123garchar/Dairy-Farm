import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import 'animal_detail_screen.dart';
import 'animal_register_screen.dart';

// ─────────────────────────────────────────────────────────────────────────────
// AnimalListingScreen / AnimalListScreen — Real herd loaded from API
// ─────────────────────────────────────────────────────────────────────────────
typedef AnimalListingScreen = AnimalListScreen;

// ── Colors ──
const Color _primaryGreen = Color(0xFF0C3823);
const Color _accentGreen = Color(0xFF2D6A4F);
const Color _bg = Color(0xFFEFF6F1);

const Color _textDark = Color(0xFF1F2937);
const Color _textMuted = Color(0xFF6B7280);
const Color _textHint = Color(0xFF9CA3AF);

const Color _red = Color(0xFFEF4444);
const Color _green = Color(0xFF22C55E);
const Color _amber = Color(0xFFF59E0B);
const Color _blue = Color(0xFF3B82F6);
const Color _teal = Color(0xFF10B981);

class AnimalListScreen extends StatefulWidget {
  final Map<String, dynamic>? farm;

  const AnimalListScreen({super.key, this.farm});

  @override
  State<AnimalListScreen> createState() => _AnimalListScreenState();
}

class _AnimalListScreenState extends State<AnimalListScreen> {
  static const String _allFilter = 'All Animals';

  final TextEditingController _searchController = TextEditingController();
  int _selectedFilterIndex = 0;

  // ── State ──
  List<Animal> _animals = [];
  List<String> _filters = [_allFilter];
  bool _isLoading = true;
  bool _isRefreshing = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ───────────────────────────────────────────────────────────────────────────
  // Data loading
  // ───────────────────────────────────────────────────────────────────────────

  Future<void> _loadData() async {
    try {
      if (!_isRefreshing) {
        setState(() {
          _isLoading = true;
          _errorMessage = null;
        });
      }

      final rawFarmId = widget.farm?['id'];
      final farmId = widget.farm == null
          ? null
          : (rawFarmId is int ? rawFarmId : int.tryParse('${rawFarmId ?? ''}'));

      final result = await AuthService.getAnimals(farmId: farmId);

      if (!mounted) return;

      if (result['success'] == true && result['data'] != null) {
        final loadedAnimals = _parseAnimals(result['data']);
        final filters = _buildFilters(loadedAnimals);

        setState(() {
          _animals = loadedAnimals;
          _filters = filters;
          if (_selectedFilterIndex >= _filters.length) {
            _selectedFilterIndex = 0;
          }
          _isLoading = false;
          _isRefreshing = false;
          _errorMessage = null;
        });
      } else {
        _showError(result['message'] ?? 'Failed to load animals.');
      }
    } catch (e) {
      debugPrint('AuthService getAnimals error: $e');
      if (mounted) {
        _showError('Network error: Please check connection.');
      }
    }
  }

  void _showError(String message) {
    setState(() {
      _isLoading = false;
      _isRefreshing = false;
      _errorMessage = message;
    });
  }

  List<Animal> _parseAnimals(dynamic data) {
    List<dynamic> apiAnimals = [];
    if (data is List) {
      apiAnimals = data;
    } else if (data is Map) {
      apiAnimals = data['animals'] ?? data['data'] ?? [];
    }

    return apiAnimals
        .map((item) => _fromApiMap(item as Map<String, dynamic>))
        .toList();
  }

  /// Unique filter chips built from the breeds of the real animals.
  List<String> _buildFilters(List<Animal> animals) {
    final filterSet = <String>{_allFilter};
    for (final a in animals) {
      if (a.breed.isNotEmpty && a.breed != 'Unknown') {
        filterSet.add(a.breed);
      }
    }
    return filterSet.toList();
  }

  // ───────────────────────────────────────────────────────────────────────────
  // API map -> Animal
  // ───────────────────────────────────────────────────────────────────────────

  /// Reads `name` from a nested map, or the value itself when it is not a map.
  static String? _nameOf(dynamic value) =>
      value is Map ? value['name']?.toString() : value?.toString();

  Animal _fromApiMap(Map<String, dynamic> m) {
    final tagId =
        (m['tag_number'] ?? m['tagId'] ?? m['id'] ?? 'TAG').toString();
    final name = (m['name'] != null && m['name'].toString().isNotEmpty)
        ? m['name'].toString()
        : 'Cattle #$tagId';

    final typeName = _nameOf(m['animal_type']);
    final breedDisplay = _nameOf(m['breed']) ?? typeName ?? 'Cow';

    // Prefer a backend-provided photo/gallery image, else a breed default.
    final dynamicPhoto = extractPhotoUrl(m);
    final img = dynamicPhoto.isNotEmpty
        ? dynamicPhoto
        : _resolveBreedImageUrl(breedDisplay, typeName ?? '');

    final weight = m['weight']?.toString();
    final yieldStr =
        (weight != null && weight.isNotEmpty) ? '$weight kg' : '15.0 Liters';

    final String ageStr;
    if (m['age'] != null) {
      ageStr = 'Age: ${m['age']}';
    } else if (m['date_of_birth'] != null) {
      ageStr = 'DOB: ${m['date_of_birth']}';
    } else {
      ageStr = 'Age: Active';
    }

    final widgetFarmName = widget.farm?['name']?.toString() ?? 'Dairy Farm';
    final farmStr = m['farm'] is Map
        ? (m['farm']['name']?.toString() ?? 'Dairy Farm')
        : widgetFarmName;

    return Animal(
      tagId: tagId,
      name: name,
      breed: breedDisplay,
      age: ageStr,
      imagePath: img,
      status: _statusLabel((m['status'] ?? 'active').toString().toLowerCase()),
      todayYield: yieldStr,
      lastCheckup: 'Recent',
      location: farmStr,
      gender: (m['gender'] ?? 'female').toString(),
      rawData: m,
    );
  }

  static String _statusLabel(String status) {
    switch (status) {
      case 'sick':
        return 'Sick';
      case 'dry':
      case 'pregnant':
        return 'Alert';
      case 'sold':
        return 'Sold';
      case 'deceased':
        return 'Deceased';
      default:
        return 'Healthy';
    }
  }

  // ───────────────────────────────────────────────────────────────────────────
  // Image URL helpers
  // ───────────────────────────────────────────────────────────────────────────

  static String resolveImageUrl(dynamic raw) {
    if (raw == null) return '';
    final s = raw.toString().trim();
    if (s.isEmpty) return '';
    if (s.startsWith('http://') || s.startsWith('https://')) return s;

    const base = 'http://127.0.0.1:8000';
    if (s.startsWith('/storage/')) return '$base$s';
    if (s.startsWith('storage/')) return '$base/$s';
    if (s.startsWith('/')) return '$base/storage$s';
    return '$base/storage/$s';
  }

  static String extractPhotoUrl(dynamic data) {
    if (data is! Map) return '';

    // 1. latest_photo_url
    final latest = resolveImageUrl(data['latest_photo_url']);
    if (latest.isNotEmpty) return latest;

    // 2. gallery array (newest entry first)
    final gallery = data['gallery'];
    if (gallery is List) {
      for (final item in gallery.reversed) {
        if (item is Map) {
          final url = resolveImageUrl(
              item['image_url'] ?? item['image_path'] ?? item['photo']);
          if (url.isNotEmpty) return url;
        }
      }
    }

    // 3. direct fields
    const directFields = [
      'photo',
      'image',
      'image_url',
      'photo_url',
      'latest_photo',
      'image_path',
    ];
    for (final key in directFields) {
      final url = resolveImageUrl(data[key]);
      if (url.isNotEmpty) return url;
    }
    return '';
  }

  static bool _containsAny(String text, List<String> keywords) =>
      keywords.any(text.contains);

  // Curated cattle photography for dairy breeds
  static String _resolveBreedImageUrl(String breed, String type) {
    final b = breed.toLowerCase();
    final t = type.toLowerCase();

    const query = '?auto=format&fit=crop&w=700&q=80';
    const unsplash = 'https://images.unsplash.com';

    if (b.contains('buffalo') || t.contains('buffalo') || b.contains('murrah')) {
      // Murrah / River Buffalo
      return '$unsplash/photo-1596733430284-f7437764b1a9$query';
    }
    if (_containsAny(b, ['gir', 'sahiwal', 'desi', 'zebu', 'red sindhi'])) {
      // Indian Indigenous Gir Cattle
      return '$unsplash/photo-1570042225831-d98fa7577f1e$query';
    }
    if (_containsAny(b, ['holstein', 'friesian', 'hf'])) {
      // Holstein Friesian (Black & White Dairy)
      return '$unsplash/photo-1527153857715-3908f2ae5e81$query';
    }
    if (_containsAny(b, ['jersey', 'guernsey', 'brown'])) {
      // Jersey Purebred (Brown Cow)
      return '$unsplash/photo-1546445317-29f4545e9d53$query';
    }

    // Default healthy dairy cattle
    return '$unsplash/photo-1500595046743-cd271d694d30$query';
  }

  // ───────────────────────────────────────────────────────────────────────────
  // Filtering & navigation
  // ───────────────────────────────────────────────────────────────────────────

  List<Animal> get _filteredAnimals {
    final filter = _filters.length > _selectedFilterIndex
        ? _filters[_selectedFilterIndex]
        : _allFilter;

    var list = _animals;

    if (filter != _allFilter) {
      final f = filter.toLowerCase();
      list = list
          .where((a) =>
              a.breed.toLowerCase().contains(f) ||
              a.name.toLowerCase().contains(f))
          .toList();
    }

    final q = _searchController.text.trim().toLowerCase();
    if (q.isNotEmpty) {
      list = list
          .where((a) =>
              a.name.toLowerCase().contains(q) ||
              a.tagId.toLowerCase().contains(q) ||
              a.breed.toLowerCase().contains(q) ||
              a.location.toLowerCase().contains(q))
          .toList();
    }

    return list;
  }

  Future<void> _navigateToAddAnimal() async {
    final newAnimal = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AnimalRegisterScreen(preselectedFarm: widget.farm),
      ),
    );

    if (newAnimal != null) {
      _loadData();
    }
  }

  void _openDetails(Animal animal) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AnimalDetailScreen(animal: animal.toMap()),
      ),
    );
  }

  // ───────────────────────────────────────────────────────────────────────────
  // UI
  // ───────────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: _buildAppBar(),
      body: Column(
        children: [
          _buildSearchAndFilter(),
          if (_isRefreshing)
            const LinearProgressIndicator(
              backgroundColor: Colors.transparent,
              valueColor: AlwaysStoppedAnimation<Color>(_accentGreen),
              minHeight: 2,
            ),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    final canPop = Navigator.of(context).canPop();
    final title = widget.farm != null
        ? '${widget.farm!['name'] ?? 'Farm'} Animals'
        : 'Our Animals';

    return AppBar(
      backgroundColor: _primaryGreen,
      elevation: 0,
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
      title: Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: 18,
          letterSpacing: -0.3,
        ),
      ),
      centerTitle: true,
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh, color: Colors.white, size: 22),
          onPressed: () {
            setState(() => _isRefreshing = true);
            _loadData();
          },
          tooltip: 'Refresh Animals',
        ),
        IconButton(
          icon: const Icon(Icons.add_circle_outline_rounded,
              color: Colors.white, size: 24),
          onPressed: _navigateToAddAnimal,
          tooltip: 'Add Animal',
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildSearchAndFilter() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSearchField(),
          const SizedBox(height: 10),
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _filters.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) => _buildFilterChip(i),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(12),
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (_) => setState(() {}),
        style: const TextStyle(fontSize: 13.5),
        decoration: InputDecoration(
          hintText: 'Search by Tag ID, Name or Breed...',
          hintStyle: const TextStyle(fontSize: 13, color: _textHint),
          prefixIcon: const Icon(Icons.search, color: _textHint, size: 20),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear, size: 18, color: _textHint),
                  onPressed: () {
                    _searchController.clear();
                    setState(() {});
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
        ),
      ),
    );
  }

  Widget _buildFilterChip(int index) {
    final isSelected = _selectedFilterIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedFilterIndex = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? _primaryGreen : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? _primaryGreen : const Color(0xFFD1D5DB),
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: _primaryGreen.withValues(alpha: 0.25),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          _filters[index],
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? Colors.white : const Color(0xFF4B5563),
          ),
        ),
      ),
    );
  }

  // ── Body states ──

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: _primaryGreen,
          strokeWidth: 3,
        ),
      );
    }

    if (_errorMessage != null) return _buildErrorView();

    final items = _filteredAnimals;
    if (items.isEmpty) return _buildEmptyView();

    return RefreshIndicator(
      onRefresh: _loadData,
      color: _primaryGreen,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        itemCount: items.length,
        itemBuilder: (context, index) => _buildAnimalCard(items[index]),
      ),
    );
  }

  Widget _buildErrorView() {
    return _buildStateView(
      circleSize: 70,
      color: _red,
      circleAlpha: 0.1,
      icon: Icons.wifi_off_rounded,
      iconSize: 36,
      title: 'Failed to load animals',
      titleSize: 16,
      message: _errorMessage!,
      action: ElevatedButton.icon(
        onPressed: _loadData,
        icon: const Icon(Icons.refresh_rounded, size: 18),
        label: const Text('Try Again'),
        style: _buttonStyle(10),
      ),
    );
  }

  Widget _buildEmptyView() {
    final hasSearch = _searchController.text.isNotEmpty;

    return _buildStateView(
      circleSize: 80,
      color: _primaryGreen,
      circleAlpha: 0.08,
      icon: Icons.pets_rounded,
      iconSize: 40,
      title: hasSearch ? 'No matching animals' : 'No animals registered',
      titleSize: 17,
      message: hasSearch
          ? 'No animal found for "${_searchController.text}"'
          : 'Tap below to add the first animal to your farm.',
      action: hasSearch
          ? ElevatedButton(
              onPressed: () {
                setState(() {
                  _searchController.clear();
                  _selectedFilterIndex = 0;
                });
              },
              style: _buttonStyle(10),
              child: const Text('Reset Search'),
            )
          : ElevatedButton.icon(
              onPressed: _navigateToAddAnimal,
              icon: const Icon(Icons.add_rounded, size: 20),
              label: const Text('Add Animal'),
              style: _buttonStyle(
                12,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
            ),
    );
  }

  Widget _buildStateView({
    required double circleSize,
    required Color color,
    required double circleAlpha,
    required IconData icon,
    required double iconSize,
    required String title,
    required double titleSize,
    required String message,
    required Widget action,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: circleSize,
              height: circleSize,
              decoration: BoxDecoration(
                color: color.withValues(alpha: circleAlpha),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: iconSize),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: TextStyle(
                fontSize: titleSize,
                fontWeight: FontWeight.bold,
                color: _textDark,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              style: const TextStyle(fontSize: 13, color: _textMuted),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            action,
          ],
        ),
      ),
    );
  }

  ButtonStyle _buttonStyle(double radius, {EdgeInsetsGeometry? padding}) {
    return ElevatedButton.styleFrom(
      backgroundColor: _primaryGreen,
      foregroundColor: Colors.white,
      padding: padding,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }

  // ── Animal card ──

  Widget _buildAnimalCard(Animal animal) {
    return GestureDetector(
      onTap: () async {
        final changed = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AnimalDetailScreen(animal: animal.toMap()),
          ),
        );
        if (changed == true) {
          _loadData();
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildCardImage(animal),
            _buildCardBody(animal),
          ],
        ),
      ),
    );
  }

  Widget _buildCardImage(Animal animal) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          child: _buildAnimalImage(animal.imagePath, animal.breed),
        ),
        Positioned(
          top: 10,
          left: 10,
          child: _buildBadge(
            animal.tagId,
            Colors.black.withValues(alpha: 0.65),
          ),
        ),
        Positioned(
          top: 10,
          right: 10,
          child: _buildBadge(
            animal.status,
            _statusColor(animal.status),
            glow: true,
          ),
        ),
      ],
    );
  }

  Widget _buildBadge(String text, Color color, {bool glow = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
        boxShadow: glow
            ? [
                BoxShadow(
                  color: color.withValues(alpha: 0.4),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildCardBody(Animal animal) {
    final isSick = animal.status.toLowerCase() == 'sick';

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title + Menu
          Row(
            children: [
              Expanded(
                child: Text(
                  animal.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1A1A),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              GestureDetector(
                onTap: () => _showOptions(animal),
                child: const Icon(Icons.more_vert,
                    size: 20, color: Color(0xFF9E9E9E)),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Row(
            children: [
              Text(
                animal.age,
                style: const TextStyle(
                  fontSize: 12,
                  color: _textMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const Text(' • ', style: TextStyle(color: _textHint)),
              Flexible(
                child: Text(
                  animal.location,
                  style: const TextStyle(fontSize: 12, color: _textMuted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: Color(0xFFF3F4F6)),
          const SizedBox(height: 12),

          // Stats row
          Row(
            children: [
              Expanded(
                child: _buildStat(
                  icon: Icons.scale_rounded,
                  iconColor: _blue,
                  label: 'WEIGHT / YIELD',
                  value: animal.todayYield,
                  valueColor: _textDark,
                ),
              ),
              Container(
                width: 1,
                height: 36,
                color: const Color(0xFFE5E7EB),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: _buildStat(
                    icon: isSick
                        ? Icons.warning_amber_rounded
                        : Icons.calendar_today_outlined,
                    iconColor: isSick ? _red : _teal,
                    label: 'LAST CHECKUP',
                    value: animal.lastCheckup,
                    valueColor: isSick ? _red : _textDark,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAnimalImage(String path, String breed) {
    final cleanUrl = resolveImageUrl(path);
    if (cleanUrl.startsWith('http://') || cleanUrl.startsWith('https://')) {
      return Image.network(
        cleanUrl,
        height: 180,
        width: double.infinity,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Container(
            height: 180,
            color: const Color(0xFFE8F5E9),
            child: const Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(_accentGreen),
                ),
              ),
            ),
          );
        },
        errorBuilder: (_, __, ___) => _buildFallbackImage(breed),
      );
    }

    return _buildFallbackImage(breed);
  }

  Widget _buildFallbackImage(String breed) {
    return Container(
      height: 180,
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0C3823), Color(0xFF1B5E39), Color(0xFF2D6A4F)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            right: -20,
            bottom: -20,
            child: Icon(
              Icons.agriculture_rounded,
              size: 140,
              color: Colors.white.withValues(alpha: 0.08),
            ),
          ),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.25),
                    width: 2,
                  ),
                ),
                child: const Icon(
                  Icons.pets_rounded,
                  size: 32,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                breed.isNotEmpty ? breed : 'Dairy Cattle',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStat({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
    required Color valueColor,
  }) {
    return Row(
      children: [
        Icon(icon, size: 16, color: iconColor),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 9.5,
                  color: Color(0xFF9E9E9E),
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                value,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: valueColor,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'sick':
        return _red;
      case 'dry':
      case 'pregnant':
      case 'alert':
        return _amber;
      case 'sold':
        return _blue;
      case 'deceased':
        return _textMuted;
      case 'healthy':
      case 'active':
      default:
        return _green;
    }
  }

  // ── Options bottom sheet ──

  void _showOptions(Animal animal) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildOptionTile(
                icon: Icons.visibility_outlined,
                title: 'View Details',
                animal: animal,
              ),
              _buildOptionTile(
                icon: Icons.add_circle_outline_rounded,
                title: 'Add Observation / Health Record',
                animal: animal,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOptionTile({
    required IconData icon,
    required String title,
    required Animal animal,
  }) {
    return ListTile(
      leading: Icon(icon, color: _primaryGreen),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      onTap: () {
        Navigator.pop(context);
        _openDetails(animal);
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Animal Model
// ─────────────────────────────────────────────────────────────────────────────
class Animal {
  final String tagId;
  final String name;
  final String breed;
  final String age;
  final String imagePath;
  final String status;
  final String todayYield;
  final String lastCheckup;
  final String location;
  final String gender;
  final Map<String, dynamic>? rawData;

  const Animal({
    required this.tagId,
    required this.name,
    required this.breed,
    required this.age,
    required this.imagePath,
    required this.status,
    required this.todayYield,
    required this.lastCheckup,
    required this.location,
    this.gender = 'female',
    this.rawData,
  });

  Map<String, dynamic> toMap() {
    if (rawData != null) {
      final map = Map<String, dynamic>.from(rawData!);
      if (imagePath.isNotEmpty && !map.containsKey('latest_photo_url')) {
        map['latest_photo_url'] = imagePath;
      }
      return map;
    }
    return {
      'tag_number': tagId,
      'name': name,
      'breed': {'name': breed},
      'animal_type': {
        'name': breed.toLowerCase().contains('buffalo') ? 'Buffalo' : 'Cow'
      },
      'status': status.toLowerCase(),
      'age': age,
      'weight': todayYield.replaceAll(RegExp(r'[^0-9.]'), ''),
      'gender': gender,
      'latest_photo_url': imagePath,
    };
  }
}