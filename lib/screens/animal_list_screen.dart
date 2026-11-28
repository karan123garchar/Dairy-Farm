import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import 'animal_detail_screen.dart';
import 'animal_register_screen.dart';

// ─────────────────────────────────────────────────────────────────────────────
// AnimalListingScreen / AnimalListScreen — Real herd loaded from API
// ─────────────────────────────────────────────────────────────────────────────
typedef AnimalListingScreen = AnimalListScreen;

class AnimalListScreen extends StatefulWidget {
  final Map<String, dynamic>? farm;

  const AnimalListScreen({super.key, this.farm});

  @override
  State<AnimalListScreen> createState() => _AnimalListScreenState();
}

class _AnimalListScreenState extends State<AnimalListScreen> {
  int _selectedFilterIndex = 0;
  final TextEditingController _searchController = TextEditingController();

  static const Color _primaryGreen = Color(0xFF0C3823);
  static const Color _accentGreen = Color(0xFF2D6A4F);
  static const Color _bg = Color(0xFFEFF6F1);

  // ── State ──
  List<Animal> _animals = [];
  List<String> _filters = ['All Animals'];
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

  Future<void> _loadData() async {
    try {
      if (!_isRefreshing) {
        setState(() {
          _isLoading = true;
          _errorMessage = null;
        });
      }

      final farmId = widget.farm != null
          ? (widget.farm!['id'] is int
              ? widget.farm!['id'] as int
              : int.tryParse(widget.farm!['id']?.toString() ?? ''))
          : null;

      final result = await AuthService.getAnimals(farmId: farmId);

      if (!mounted) return;

      if (result['success'] == true && result['data'] != null) {
        final data = result['data'];
        List<dynamic> apiAnimals = [];
        if (data is List) {
          apiAnimals = data;
        } else if (data is Map) {
          apiAnimals = data['animals'] ?? data['data'] ?? [];
        }

        final loadedAnimals = apiAnimals
            .map((item) => _fromApiMap(item as Map<String, dynamic>))
            .toList();

        // Build unique filters from real animals
        final filterSet = <String>{'All Animals'};
        for (final a in loadedAnimals) {
          if (a.breed.isNotEmpty && a.breed != 'Unknown') {
            filterSet.add(a.breed);
          }
        }
        final filterList = filterSet.toList();

        setState(() {
          _animals = loadedAnimals;
          _filters = filterList;
          if (_selectedFilterIndex >= _filters.length) {
            _selectedFilterIndex = 0;
          }
          _isLoading = false;
          _isRefreshing = false;
          _errorMessage = null;
        });
      } else {
        setState(() {
          _isLoading = false;
          _isRefreshing = false;
          _errorMessage = result['message'] ?? 'Failed to load animals.';
        });
      }
    } catch (e) {
      debugPrint('AuthService getAnimals error: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isRefreshing = false;
          _errorMessage = 'Network error: Please check connection.';
        });
      }
    }
  }

  Animal _fromApiMap(Map<String, dynamic> m) {
    final tagId =
        (m['tag_number'] ?? m['tagId'] ?? m['id'] ?? 'TAG').toString();
    final name = (m['name'] != null && m['name'].toString().isNotEmpty)
        ? m['name'].toString()
        : 'Cattle #$tagId';

    final breedName = m['breed'] is Map
        ? m['breed']['name']?.toString()
        : m['breed']?.toString();
    final typeName = m['animal_type'] is Map
        ? m['animal_type']['name']?.toString()
        : m['animal_type']?.toString();
    final breedDisplay = breedName ?? typeName ?? 'Cow';

    // Image URL resolution:
    // Check for backend-provided dynamic photo/gallery first
    final dynamicPhoto = extractPhotoUrl(m);
    String img;
    if (dynamicPhoto.isNotEmpty) {
      img = dynamicPhoto;
    } else {
      img = _resolveBreedImageUrl(breedDisplay, typeName ?? '');
    }

    final st = (m['status'] ?? 'active').toString().toLowerCase();
    String statusLabel = 'Healthy';
    if (st == 'sick') {
      statusLabel = 'Sick';
    } else if (st == 'dry' || st == 'pregnant') {
      statusLabel = 'Alert';
    } else if (st == 'sold') {
      statusLabel = 'Sold';
    } else if (st == 'deceased') {
      statusLabel = 'Deceased';
    }

    final weight = m['weight']?.toString();
    final yieldStr =
        (weight != null && weight.isNotEmpty) ? '$weight kg' : '15.0 Liters';
    final ageStr = m['age'] != null
        ? 'Age: ${m['age']}'
        : (m['date_of_birth'] != null
            ? 'DOB: ${m['date_of_birth']}'
            : 'Age: Active');
    final farmStr = m['farm'] is Map
        ? (m['farm']['name']?.toString() ?? 'Dairy Farm')
        : (widget.farm != null
            ? (widget.farm!['name']?.toString() ?? 'Dairy Farm')
            : 'Dairy Farm');

    return Animal(
      tagId: tagId,
      name: name,
      breed: breedDisplay,
      age: ageStr,
      imagePath: img,
      status: statusLabel,
      todayYield: yieldStr,
      lastCheckup: 'Recent',
      location: farmStr,
      gender: (m['gender'] ?? 'female').toString(),
      rawData: m,
    );
  }

  static String resolveImageUrl(dynamic raw) {
    if (raw == null) return '';
    String s = raw.toString().trim();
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

  static String extractPhotoUrl(dynamic data) {
    if (data is! Map) return '';
    // 1. latest_photo_url
    if (data['latest_photo_url'] != null &&
        data['latest_photo_url'].toString().trim().isNotEmpty) {
      final u = resolveImageUrl(data['latest_photo_url']);
      if (u.isNotEmpty) return u;
    }
    // 2. gallery array
    if (data['gallery'] is List && (data['gallery'] as List).isNotEmpty) {
      final list = data['gallery'] as List;
      for (final item in list.reversed) {
        if (item is Map) {
          final u = item['image_url'] ?? item['image_path'] ?? item['photo'];
          if (u != null && u.toString().trim().isNotEmpty) {
            final res = resolveImageUrl(u);
            if (res.isNotEmpty) return res;
          }
        }
      }
    }
    // 3. direct fields
    for (final k in [
      'photo',
      'image',
      'image_url',
      'photo_url',
      'latest_photo',
      'image_path'
    ]) {
      if (data[k] != null && data[k].toString().trim().isNotEmpty) {
        final res = resolveImageUrl(data[k]);
        if (res.isNotEmpty) return res;
      }
    }
    return '';
  }

  // Curated, beautiful cattle photography for dairy breeds
  static String _resolveBreedImageUrl(String breed, String type) {
    final b = breed.toLowerCase();
    final t = type.toLowerCase();

    if (b.contains('buffalo') || t.contains('buffalo') || b.contains('murrah')) {
      // Murrah / River Buffalo
      return 'https://images.unsplash.com/photo-1596733430284-f7437764b1a9?auto=format&fit=crop&w=700&q=80';
    } else if (b.contains('gir') ||
        b.contains('sahiwal') ||
        b.contains('desi') ||
        b.contains('zebu') ||
        b.contains('red sindhi')) {
      // Indian Indigenous Gir Cattle
      return 'https://images.unsplash.com/photo-1570042225831-d98fa7577f1e?auto=format&fit=crop&w=700&q=80';
    } else if (b.contains('holstein') ||
        b.contains('friesian') ||
        b.contains('hf')) {
      // Holstein Friesian (Black & White Dairy)
      return 'https://images.unsplash.com/photo-1527153857715-3908f2ae5e81?auto=format&fit=crop&w=700&q=80';
    } else if (b.contains('jersey') ||
        b.contains('guernsey') ||
        b.contains('brown')) {
      // Jersey Purebred (Brown Cow)
      return 'https://images.unsplash.com/photo-1546445317-29f4545e9d53?auto=format&fit=crop&w=700&q=80';
    }

    // Default healthy dairy cattle
    return 'https://images.unsplash.com/photo-1500595046743-cd271d694d30?auto=format&fit=crop&w=700&q=80';
  }

  List<Animal> get _filteredAnimals {
    final filter = _filters.length > _selectedFilterIndex
        ? _filters[_selectedFilterIndex]
        : 'All Animals';

    var list = _animals;

    if (filter != 'All Animals') {
      list = list
          .where((a) =>
              a.breed.toLowerCase().contains(filter.toLowerCase()) ||
              a.name.toLowerCase().contains(filter.toLowerCase()))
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
          // Search input
          Container(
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
                hintStyle:
                    const TextStyle(fontSize: 13, color: Color(0xFF9CA3AF)),
                prefixIcon: const Icon(Icons.search,
                    color: Color(0xFF9CA3AF), size: 20),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear,
                            size: 18, color: Color(0xFF9CA3AF)),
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
          ),
          const SizedBox(height: 10),
          // Filter Chips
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

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: _primaryGreen,
          strokeWidth: 3,
        ),
      );
    }

    if (_errorMessage != null) {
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
                  color: const Color(0xFFEF4444).withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.wifi_off_rounded,
                    color: Color(0xFFEF4444), size: 36),
              ),
              const SizedBox(height: 16),
              const Text(
                'Failed to load animals',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1F2937),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _errorMessage!,
                style: const TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: _loadData,
                icon: const Icon(Icons.refresh_rounded, size: 18),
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
      );
    }

    final items = _filteredAnimals;

    if (items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: _primaryGreen.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.pets_rounded,
                  size: 40,
                  color: _primaryGreen,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                _searchController.text.isNotEmpty
                    ? 'No matching animals'
                    : 'No animals registered',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1F2937),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _searchController.text.isNotEmpty
                    ? 'No animal found for "${_searchController.text}"'
                    : 'Tap below to add the first animal to your farm.',
                style: const TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              if (_searchController.text.isNotEmpty)
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _searchController.clear();
                      _selectedFilterIndex = 0;
                    });
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primaryGreen,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text('Reset Search'),
                )
              else
                ElevatedButton.icon(
                  onPressed: _navigateToAddAnimal,
                  icon: const Icon(Icons.add_rounded, size: 20),
                  label: const Text('Add Animal'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primaryGreen,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
            ],
          ),
        ),
      );
    }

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

  Widget _buildAnimalCard(Animal animal) {
    final statusColor = _statusColor(animal.status);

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
            // ── Animal Image with Badges ──
            Stack(
              children: [
                ClipRRect(
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(16)),
                  child: _buildAnimalImage(animal.imagePath, animal.breed),
                ),
                // Tag ID badge
                Positioned(
                  top: 10,
                  left: 10,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      animal.tagId,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                // Status badge
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: statusColor.withValues(alpha: 0.4),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Text(
                      animal.status,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // ── Card Body ──
            Padding(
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
                        onTap: () => _showOptions(context, animal),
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
                          color: Color(0xFF6B7280),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const Text(' • ',
                          style: TextStyle(color: Color(0xFF9CA3AF))),
                      Flexible(
                        child: Text(
                          animal.location,
                          style: const TextStyle(
                              fontSize: 12, color: Color(0xFF6B7280)),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Divider(height: 1, color: Color(0xFFF3F4F6)),
                  const SizedBox(height: 12),

                  // Stats Row
                  Row(
                    children: [
                      // Today's Yield / Weight
                      Expanded(
                        child: _buildStat(
                          icon: Icons.scale_rounded,
                          iconColor: const Color(0xFF3B82F6),
                          label: "WEIGHT / YIELD",
                          value: animal.todayYield,
                          valueColor: const Color(0xFF1F2937),
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 36,
                        color: const Color(0xFFE5E7EB),
                      ),
                      // Last Checkup
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(left: 12),
                          child: _buildStat(
                            icon: animal.status.toLowerCase() == 'sick'
                                ? Icons.warning_amber_rounded
                                : Icons.calendar_today_outlined,
                            iconColor: animal.status.toLowerCase() == 'sick'
                                ? const Color(0xFFEF4444)
                                : const Color(0xFF10B981),
                            label: 'LAST CHECKUP',
                            value: animal.lastCheckup,
                            valueColor: animal.status.toLowerCase() == 'sick'
                                ? const Color(0xFFEF4444)
                                : const Color(0xFF1F2937),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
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
      case 'healthy':
      case 'active':
        return const Color(0xFF22C55E);
      case 'sick':
        return const Color(0xFFEF4444);
      case 'dry':
      case 'pregnant':
      case 'alert':
        return const Color(0xFFF59E0B);
      case 'sold':
        return const Color(0xFF3B82F6);
      case 'deceased':
        return const Color(0xFF6B7280);
      default:
        return const Color(0xFF22C55E);
    }
  }

  void _showOptions(BuildContext context, Animal animal) {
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
              ListTile(
                leading:
                    const Icon(Icons.visibility_outlined, color: _primaryGreen),
                title: const Text('View Details',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          AnimalDetailScreen(animal: animal.toMap()),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.add_circle_outline_rounded,
                    color: _primaryGreen),
                title: const Text('Add Observation / Health Record',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          AnimalDetailScreen(animal: animal.toMap()),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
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
