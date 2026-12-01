import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/auth_service.dart';
import 'breeding_register_screen.dart';
import 'health_register_screen.dart';
import 'vaccination_register_screen.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Animal Class (used as data model if passed directly)
// ─────────────────────────────────────────────────────────────────────────────
class Animal {
  final String name;
  final String tagId;
  final String breed;
  final String age;
  final String imagePath;
  final String status;
  final String todayYield;
  final String lastCheckup;
  final String location;
  final Map<String, dynamic>? rawData;

  const Animal({
    this.name = 'Bella - Holstein Elite',
    this.tagId = 'BE-0842',
    this.breed = 'Holstein',
    this.age = '4.2 Yrs',
    this.imagePath = '',
    this.status = 'Pregnant',
    this.todayYield = '34.2 Liters',
    this.lastCheckup = '2 Days ago',
    this.location = 'Stable Block A | Pen 04',
    this.rawData,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// Design tokens
// ─────────────────────────────────────────────────────────────────────────────
class _C {
  _C._();

  // Brand greens
  static const forest = Color(0xFF0C3823);
  static const forestDeep = Color(0xFF072718);
  static const forestMid = Color(0xFF1E5638);
  static const forestSoft = Color(0xFF2D6A4F);
  static const pageBg = Color(0xFFEFF6F1);
  static const clay = Color(0xFFC07A5E);
  static const gold = Color(0xFFFBBF24);
  static const progressGreen = Color(0xFF22C55E);

  // Text & neutrals
  static const textStrong = Color(0xFF111827);
  static const text = Color(0xFF1F2937);
  static const textMid = Color(0xFF374151);
  static const textSoft = Color(0xFF4B5563);
  static const grey = Color(0xFF6B7280);
  static const greyLight = Color(0xFF9CA3AF);
  static const border = Color(0xFFE5E7EB);
  static const divider = Color(0xFFF3F4F6);
  static const bannerLabel = Color(0xFFA3AED0);

  // Status colors
  static const red = Color(0xFFDC2626);
  static const success = Color(0xFF16A34A);
  static const emerald = Color(0xFF059669);
  static const emeraldBg = Color(0xFFD1FAE5);
  static const orange = Color(0xFFEA580C);
  static const orangeBg = Color(0xFFFFEDD5);
}

// ─────────────────────────────────────────────────────────────────────────────
// AnimalDetailScreen — Full Design with Tabs (Overview, Gallery, Milk, Health)
// ─────────────────────────────────────────────────────────────────────────────
class AnimalDetailScreen extends StatefulWidget {
  final dynamic animal;

  const AnimalDetailScreen({
    super.key,
    this.animal,
  });

  @override
  State<AnimalDetailScreen> createState() => _AnimalDetailScreenState();
}

class _AnimalDetailScreenState extends State<AnimalDetailScreen> {
  static const String _apiBase = 'http://127.0.0.1:8000';
  static const String _defaultLocation = 'Stable Block A | Pen 04';

  static const List<String> _tabs = [
    'Overview',
    'Gallery',
    'Milk Production',
    'Health Record',
  ];

  int _selectedTab = 0;

  // ── Animal Parsed Fields ──
  late String _animalName;
  late String _tagId;
  late String _breed;
  late String _age;
  late String _weight;
  late String _status;
  late String _yieldValue;
  late String _location;
  late String _heroImage;
  int? _animalId;

  // ── Live API Data ──
  List<dynamic> _apiHealthRecords = [];
  List<dynamic> _apiVaccinationRecords = [];
  List<dynamic> _apiMilkRecords = [];

  // ── Live Gallery Data ──
  List<dynamic> _liveGallery = [];
  bool _isLoadingGallery = false;

  @override
  void initState() {
    super.initState();
    _parseAnimalInput();
    _loadLiveAnimalRecords();
    _loadGallery();
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Parsing helpers
  // ═══════════════════════════════════════════════════════════════════════════

  static int? _toInt(dynamic v) =>
      v is int ? v : int.tryParse(v?.toString() ?? '');

  static bool _hasText(dynamic v) =>
      v != null && v.toString().trim().isNotEmpty;

  static String resolveImageUrl(dynamic raw) {
    if (raw == null) return '';
    final s = raw.toString().trim();
    if (s.isEmpty) return '';
    if (s.startsWith('http://') || s.startsWith('https://')) return s;
    if (s.startsWith('/storage/')) return '$_apiBase$s';
    if (s.startsWith('storage/')) return '$_apiBase/$s';
    if (s.startsWith('/')) return '$_apiBase/storage$s';
    return '$_apiBase/storage/$s';
  }

  static String extractPhotoUrl(dynamic data) {
    if (data is! Map) return '';

    // 1. latest_photo_url
    if (_hasText(data['latest_photo_url'])) {
      return resolveImageUrl(data['latest_photo_url']);
    }

    // 2. gallery array (newest first)
    final gallery = data['gallery'];
    if (gallery is List) {
      for (final item in gallery.reversed) {
        if (item is Map) {
          final u = item['image_url'] ?? item['image_path'] ?? item['photo'];
          if (_hasText(u)) return resolveImageUrl(u);
        }
      }
    }

    // 3. direct fields
    for (final k in const [
      'photo',
      'image',
      'image_url',
      'photo_url',
      'latest_photo',
      'image_path',
    ]) {
      if (_hasText(data[k])) return resolveImageUrl(data[k]);
    }
    return '';
  }

  void _parseAnimalInput() {
    final a = widget.animal;

    if (a is Map) {
      final map = Map<String, dynamic>.from(a);
      _animalId = _toInt(map['id']);
      _tagId = (map['tag_number'] ?? map['tagId'] ?? map['id'] ?? 'TAG-01')
          .toString();
      _animalName = (map['name'] != null && map['name'].toString().isNotEmpty)
          ? map['name'].toString()
          : 'Cattle #$_tagId';

      final b = map['breed'];
      final t = map['animal_type'];
      final breedName = b is Map ? b['name']?.toString() : b?.toString();
      final typeName = t is Map ? t['name']?.toString() : t?.toString();
      _breed = breedName ?? typeName ?? 'Holstein';

      _status = (map['status'] ?? 'Healthy').toString();
      final w = map['weight']?.toString();
      _weight = (w != null && w.isNotEmpty) ? '$w Kg' : '685 Kg';

      _age = map['age']?.toString() ??
          (map['date_of_birth'] != null
              ? 'DOB: ${map['date_of_birth']}'
              : '4.2 Yrs');
      final y = (map['today_yield'] ?? map['daily_yield'] ?? map['milk_yield'])
          ?.toString();
      _yieldValue = (y != null && y.isNotEmpty) ? y : '34.2';

      _location = map['farm'] is Map
          ? (map['farm']['name']?.toString() ?? _defaultLocation)
          : (map['location']?.toString() ?? _defaultLocation);

      _heroImage = extractPhotoUrl(map);
    } else if (a != null) {
      // Animal object
      try {
        _tagId = a.tagId.toString();
        _animalName = a.name.toString();
        _breed = a.breed.toString();
        _age = a.age.toString().replaceAll('Age: ', '');
        _status = a.status.toString();
        _yieldValue =
            a.todayYield.toString().replaceAll(RegExp(r'[^0-9.]'), '');
        if (_yieldValue.isEmpty) _yieldValue = '34.2';
        _weight = '685 Kg';
        _location = a.location.toString();

        if (a.rawData is Map) {
          final raw = Map<String, dynamic>.from(a.rawData as Map);
          _animalId = _toInt(raw['id']);
          final rw = raw['weight']?.toString();
          if (rw != null && rw.isNotEmpty) _weight = '$rw Kg';
          _heroImage = extractPhotoUrl(raw);
        } else {
          _heroImage = '';
        }

        if (_heroImage.isEmpty &&
            a.imagePath != null &&
            a.imagePath.toString().isNotEmpty) {
          _heroImage = resolveImageUrl(a.imagePath);
        }
      } catch (_) {
        _setDefaultMockup();
      }
    } else {
      _setDefaultMockup();
    }
  }

  void _setDefaultMockup() {
    _animalName = 'Bella - Holstein Elite';
    _tagId = 'BE-0842';
    _breed = 'Holstein';
    _age = '4.2 Yrs';
    _weight = '685 Kg';
    _status = 'Pregnant';
    _yieldValue = '34.2';
    _location = _defaultLocation;
    _heroImage = '';
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Data loading
  // ═══════════════════════════════════════════════════════════════════════════

  Future<void> _loadLiveAnimalRecords() async {
    if (_animalId == null) return;

    // Fetch latest animal details to get real photo if missing
    try {
      final res = await AuthService.getAnimal(_animalId!);
      if (mounted && res['success'] == true && res['data'] is Map) {
        final fetchedPhoto = extractPhotoUrl(res['data']);
        if (fetchedPhoto.isNotEmpty) {
          setState(() => _heroImage = fetchedPhoto);
        }
      }
    } catch (_) {}

    try {
      final res = await AuthService.getHealthRecords(animalId: _animalId);
      if (mounted && res['success'] == true && res['data'] is List) {
        setState(() => _apiHealthRecords = res['data']);
      }
    } catch (_) {}

    try {
      final res = await AuthService.getVaccinations(animalId: _animalId);
      if (mounted && res['success'] == true && res['data'] is List) {
        setState(() => _apiVaccinationRecords = res['data']);
      }
    } catch (_) {}

    try {
      final res = await AuthService.getMilkRecords(animalId: _animalId);
      if (mounted && res['success'] == true && res['data'] is List) {
        setState(() => _apiMilkRecords = res['data']);
      }
    } catch (_) {}
  }

  Future<void> _loadGallery() async {
    if (_animalId == null) return;
    setState(() => _isLoadingGallery = true);
    try {
      final res = await AuthService.getAnimalGallery(animalId: _animalId);
      if (mounted) {
        final items = (res['data'] is List) ? res['data'] as List<dynamic> : [];
        setState(() {
          _liveGallery = items;
          if (_heroImage.isEmpty && items.isNotEmpty) {
            for (final it in items.reversed) {
              if (it is Map) {
                final u = extractPhotoUrl(it);
                if (u.isNotEmpty) {
                  _heroImage = u;
                  break;
                }
              }
            }
          }
          _isLoadingGallery = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingGallery = false);
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Actions
  // ═══════════════════════════════════════════════════════════════════════════

  void _showSnack(String message, {Color? background}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: background),
    );
  }

  /// Shows a confirmation dialog with a red destructive "Delete" button.
  Future<bool> _confirmDelete({
    required String title,
    required Widget content,
    TextStyle? cancelStyle,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        content: content,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: cancelStyle),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _C.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  Future<void> _pickAndUploadPhoto() async {
    if (_animalId == null) {
      _showSnack('Cannot upload photo: animal ID is missing.',
          background: _C.red);
      return;
    }

    final picker = ImagePicker();
    final XFile? picked =
        await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (picked == null || !mounted) return;

    // Show caption dialog
    String caption = '';
    final captionCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Add Caption',
            style: TextStyle(fontWeight: FontWeight.bold)),
        content: TextField(
          controller: captionCtrl,
          decoration: InputDecoration(
            hintText: 'Optional caption...',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _C.forest,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              caption = captionCtrl.text.trim();
              Navigator.pop(ctx, true);
            },
            child: const Text('Upload'),
          ),
        ],
      ),
    );
    captionCtrl.dispose();
    if (confirmed != true) return;

    final bytes = await picked.readAsBytes();
    final fileName = picked.name.isNotEmpty ? picked.name : 'photo.jpg';

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Uploading photo...'),
        duration: Duration(seconds: 2),
      ),
    );

    final res = await AuthService.uploadAnimalGalleryPhoto(
      animalId: _animalId!,
      imageBytes: bytes,
      fileName: fileName,
      caption: caption.isNotEmpty ? caption : null,
    );
    if (!mounted) return;
    if (res['success'] == true) {
      _showSnack('Photo uploaded successfully!', background: _C.success);
      _loadGallery();
    } else {
      _showSnack(res['message'] ?? 'Upload failed.', background: _C.red);
    }
  }

  Future<void> _deleteGalleryPhoto(int photoId) async {
    final confirmed = await _confirmDelete(
      title: 'Delete Photo',
      content: const Text('Are you sure you want to delete this photo?'),
    );
    if (!confirmed) return;

    final res = await AuthService.deleteAnimalGalleryPhoto(photoId);
    if (!mounted) return;
    if (res['success'] == true) {
      _showSnack('Photo deleted.', background: _C.success);
      _loadGallery();
    } else {
      _showSnack(res['message'] ?? 'Delete failed.', background: _C.red);
    }
  }

  Future<void> _deleteAnimal() async {
    if (_animalId == null) return;
    final confirmed = await _confirmDelete(
      title: 'Delete Animal',
      content:
          Text('Are you sure you want to remove animal #$_tagId ($_animalName)?'),
      cancelStyle: const TextStyle(color: Colors.grey),
    );
    if (!confirmed) return;

    final res = await AuthService.deleteAnimal(_animalId!);
    if (!mounted) return;
    if (res['success'] == true) {
      _showSnack('Animal deleted successfully.');
      Navigator.pop(context, true);
    } else {
      _showSnack(res['message'] ?? 'Failed to delete animal.',
          background: _C.red);
    }
  }

  void _openScreen(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Shared UI building blocks
  // ═══════════════════════════════════════════════════════════════════════════

  BoxDecoration _cardDecoration({double radius = 12}) => BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: _C.border, width: 1),
      );

  Widget _card({required Widget child, EdgeInsets? padding}) => Container(
        width: double.infinity,
        padding: padding ?? const EdgeInsets.all(16),
        decoration: _cardDecoration(),
        child: child,
      );

  Widget _cardTitle(String text, {double size = 16}) => Text(
        text,
        style: TextStyle(
          fontSize: size,
          fontWeight: FontWeight.bold,
          color: _C.textStrong,
        ),
      );

  Widget _divider([double height = 16]) =>
      Divider(color: _C.divider, height: height);

  /// Interleaves [items] with dividers of the given [height].
  List<Widget> _separated(List<Widget> items, double height) => [
        for (int i = 0; i < items.length; i++) ...[
          items[i],
          if (i < items.length - 1) _divider(height),
        ],
      ];

  // ═══════════════════════════════════════════════════════════════════════════
  // Build
  // ═══════════════════════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.pageBg,
      appBar: _buildAppBar(),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Hero Image Header ──
            _buildHeroHeader(
              name: _animalName.contains('-')
                  ? _animalName
                  : '$_animalName - $_breed Elite',
              tagId: _tagId.startsWith('Tag') ? _tagId : 'Tag #$_tagId',
              imageUrl: _heroImage,
              location: _location,
            ),

            // ── Tabs Navigation Bar ──
            _buildTabBar(),

            // ── Tab Content ──
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: _buildTabContent(),
            ),
          ],
        ),
      ),
    );
  }

  // ── AppBar ──────────────────────────────────────────────
  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: _C.forest,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded,
            color: Colors.white, size: 20),
        onPressed: () => Navigator.of(context).pop(),
      ),
      title: const Text(
        'Animal Details',
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
      centerTitle: true,
      actions: [
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert, color: Colors.white, size: 22),
          onSelected: (val) {
            switch (val) {
              case 'health':
                _openScreen(const HealthRegisterScreen());
                break;
              case 'vaccine':
                _openScreen(const VaccinationRegisterScreen());
                break;
              case 'breeding':
                _openScreen(const BreedingRegisterScreen());
                break;
              case 'delete':
                _deleteAnimal();
                break;
            }
          },
          itemBuilder: (_) => [
            _menuItem('health', Icons.health_and_safety_outlined,
                'Add Health Record'),
            _menuItem('vaccine', Icons.vaccines_outlined, 'Add Vaccination'),
            _menuItem('breeding', Icons.favorite_border_rounded,
                'Add Breeding Record'),
            if (_animalId != null)
              _menuItem(
                'delete',
                Icons.delete_outline,
                'Delete Animal',
                color: _C.red,
                destructive: true,
              ),
          ],
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  PopupMenuItem<String> _menuItem(
    String value,
    IconData icon,
    String label, {
    Color color = _C.forest,
    bool destructive = false,
  }) {
    return PopupMenuItem<String>(
      value: value,
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Text(
            label,
            style: destructive ? const TextStyle(color: _C.red) : null,
          ),
        ],
      ),
    );
  }

  // ── Hero Header ──────────────────────────────────────────
  Widget _buildHeroHeader({
    required String name,
    required String tagId,
    required String imageUrl,
    required String location,
  }) {
    return Stack(
      children: [
        // Image
        Container(
          height: 240,
          width: double.infinity,
          color: _C.forest,
          child: Stack(
            fit: StackFit.expand,
            children: [
              _buildNetworkImageWithFallback(imageUrl),
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.1),
                      Colors.black.withValues(alpha: 0.78),
                    ],
                    stops: const [0.3, 1.0],
                  ),
                ),
              ),
            ],
          ),
        ),

        // Text & Badges Overlay
        Positioned(
          left: 16,
          right: 16,
          bottom: 16,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Badge Row
              Row(
                children: [
                  // Elite Producer Pill
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: _C.forest.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.2),
                        width: 0.5,
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.stars, color: _C.gold, size: 12),
                        SizedBox(width: 4),
                        Text(
                          'Elite Producer',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Tag ID Pill
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: _C.clay.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      tagId,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Animal Name
              Text(
                name,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 2),

              // Location / Stable info
              Text(
                location,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNetworkImageWithFallback(String url) {
    final cleanUrl = resolveImageUrl(url);
    if (cleanUrl.startsWith('http://') || cleanUrl.startsWith('https://')) {
      return Image.network(
        cleanUrl,
        fit: BoxFit.cover,
        loadingBuilder: (_, child, progress) {
          if (progress == null) return child;
          return const Center(
            child: CircularProgressIndicator(
              color: _C.progressGreen,
              strokeWidth: 2,
            ),
          );
        },
        errorBuilder: (_, __, ___) => _buildFallbackHero(),
      );
    }
    return _buildFallbackHero();
  }

  Widget _buildFallbackHero() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [_C.forest, _C.forestMid, _C.forestSoft],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: const Center(
        child: Icon(Icons.pets_rounded, size: 68, color: Colors.white38),
      ),
    );
  }

  // ── Tab Bar Navigation ────────────────────────────────────
  Widget _buildTabBar() {
    return Container(
      color: Colors.white,
      width: double.infinity,
      child: Container(
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: _C.border, width: 1)),
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: List.generate(_tabs.length, (index) {
              final isSelected = _selectedTab == index;
              return GestureDetector(
                onTap: () => setState(() => _selectedTab = index),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: isSelected ? _C.forestSoft : Colors.transparent,
                        width: 2.5,
                      ),
                    ),
                  ),
                  child: Text(
                    _tabs[index],
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected ? _C.forest : _C.grey,
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  // ── Tab Content Switcher ──────────────────────────────────
  Widget _buildTabContent() {
    switch (_selectedTab) {
      case 0:
        return _buildOverviewTab();
      case 1:
        return _buildGalleryTab();
      case 2:
        return _buildMilkTab();
      case 3:
        return _buildHealthTab();
      default:
        return const SizedBox.shrink();
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Overview Tab
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildOverviewTab() {
    return Column(
      children: [
        _buildSpecsGrid(),
        const SizedBox(height: 14),
        _buildYieldBanner(),
        const SizedBox(height: 14),
        _buildHealthSummaryCard(),
        const SizedBox(height: 14),
        _buildGeneticMarkersCard(),
        const SizedBox(height: 14),
        _buildRecentActivityCard(),
        const SizedBox(height: 24),
      ],
    );
  }

  // ── Specs 2x2 Grid ────────────────────────────────────────
  Widget _buildSpecsGrid() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildSpecCard(
                icon: Icons.calendar_today_outlined,
                label: 'AGE',
                value: _age,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildSpecCard(
                icon: Icons.scale_outlined,
                label: 'WEIGHT',
                value: _weight,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildSpecCard(
                icon: Icons.groups_outlined,
                label: 'BREED',
                value: _breed,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildSpecCard(
                icon: Icons.favorite_border_rounded,
                label: 'STATUS',
                value: _status,
                valueColor: _C.forest,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSpecCard({
    required IconData icon,
    required String label,
    required String value,
    Color valueColor = _C.text,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: _C.forest),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: _C.grey,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: valueColor,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  // ── Daily Average Yield Banner ────────────────────────────
  Widget _buildYieldBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: _C.forestDeep,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'DAILY AVERAGE YIELD',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: _C.bannerLabel,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                _yieldValue,
                style: const TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  height: 1.0,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'Liters',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: Colors.white70,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Health Summary Card ───────────────────────────────────
  Widget _buildHealthSummaryCard() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle('Health Summary'),
          const SizedBox(height: 12),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Last Vet Visit',
                style: TextStyle(fontSize: 12.5, color: _C.grey),
              ),
              Text(
                'Recent Checkup',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: _C.textMid,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: const LinearProgressIndicator(
              value: 0.92,
              minHeight: 7,
              backgroundColor: _C.border,
              valueColor: AlwaysStoppedAnimation<Color>(_C.forest),
            ),
          ),
          const SizedBox(height: 10),
          RichText(
            text: const TextSpan(
              style: TextStyle(fontSize: 11.5, color: _C.grey),
              children: [
                TextSpan(text: 'General Health Score: '),
                TextSpan(
                  text: '92/100 (Optimal)',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: _C.textStrong,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Genetic Markers Card ──────────────────────────────────
  Widget _buildGeneticMarkersCard() {
    const markers = ['A2A2 Protein', 'High Longevity', 'Fertility+'];

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle('Genetic Markers'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: markers.map((marker) {
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: _C.divider,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  marker,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: _C.textMid,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // ── Recent Activity Card ──────────────────────────────────
  Widget _buildRecentActivityCard() {
    return _card(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _cardTitle('Recent Activity'),
                GestureDetector(
                  onTap: () => setState(() => _selectedTab = 3),
                  child: const Row(
                    children: [
                      Text(
                        'View Full History',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: _C.forest,
                        ),
                      ),
                      SizedBox(width: 2),
                      Icon(Icons.chevron_right, size: 16, color: _C.forest),
                    ],
                  ),
                ),
              ],
            ),
          ),
          _divider(1),
          _buildActivityItem(
            icon: Icons.vaccines,
            iconBg: _C.emeraldBg,
            iconColor: _C.emerald,
            title: 'Routine Vaccination Booster',
            subtitle: 'Immunization dose administered by Veterinary Officer',
            timeAgo: 'Recent',
          ),
          _divider(1),
          _buildActivityItem(
            icon: Icons.medical_services_outlined,
            iconBg: _C.orangeBg,
            iconColor: _C.orange,
            title: 'Health & Lactation Inspection',
            subtitle: 'Routine cattle health assessment completed',
            timeAgo: '1 week ago',
          ),
        ],
      ),
    );
  }

  Widget _buildActivityItem({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String subtitle,
    required String timeAgo,
  }) {
    return Padding(
      padding: const EdgeInsets.all(14.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: iconBg,
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: _C.textStrong,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: _C.grey,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            timeAgo,
            style: const TextStyle(fontSize: 11, color: _C.greyLight),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Gallery Tab
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildGalleryTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header row with upload button
        Padding(
          padding: const EdgeInsets.fromLTRB(0, 4, 0, 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Animal Photos (${_liveGallery.length})',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: _C.textStrong,
                ),
              ),
              ElevatedButton.icon(
                onPressed: _pickAndUploadPhoto,
                icon: const Icon(Icons.add_a_photo_outlined, size: 16),
                label: const Text('Add Photo', style: TextStyle(fontSize: 13)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _C.forest,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),
        ),
        _buildGalleryGrid(),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildGalleryGrid() {
    if (_isLoadingGallery) {
      return Container(
        height: 180,
        alignment: Alignment.center,
        child: const CircularProgressIndicator(color: _C.forest),
      );
    }

    if (_liveGallery.isEmpty) return _buildEmptyGallery();

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 0.88,
      ),
      itemCount: _liveGallery.length,
      itemBuilder: (context, index) =>
          _buildLivePhotoCard(_liveGallery[index] as Map<String, dynamic>),
    );
  }

  Widget _buildEmptyGallery() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFDCFCE7),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFBBF7D0)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _C.forest.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.photo_library_outlined,
                color: _C.forest, size: 32),
          ),
          const SizedBox(height: 12),
          const Text(
            'No photos yet',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: _C.textStrong,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Tap "Add Photo" to upload the first image for this animal.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, color: _C.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildLivePhotoCard(Map<String, dynamic> photo) {
    final imageUrl =
        resolveImageUrl(photo['image_url'] ?? photo['image_path'] ?? '');
    final caption = photo['caption']?.toString() ?? '';
    final photoId = _toInt(photo['id']) ?? 0;

    return GestureDetector(
      onTap: () => _showLiveMediaViewer(
        imageUrl: imageUrl,
        caption: caption,
        photoId: photoId,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            children: [
              Positioned.fill(child: _buildGalleryThumbnail(imageUrl)),
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.6),
                      ],
                      stops: const [0.55, 1.0],
                    ),
                  ),
                ),
              ),
              // Delete button top-right
              Positioned(
                top: 6,
                right: 6,
                child: GestureDetector(
                  onTap: () => _deleteGalleryPhoto(photoId),
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.delete_outline,
                        color: Colors.white, size: 14),
                  ),
                ),
              ),
              // Caption bottom
              if (caption.isNotEmpty)
                Positioned(
                  left: 8,
                  right: 8,
                  bottom: 6,
                  child: Text(
                    caption,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      shadows: [Shadow(color: Colors.black45, blurRadius: 2)],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGalleryThumbnail(String imageUrl) {
    if (imageUrl.isEmpty) {
      return Container(
        color: _C.pageBg,
        child: const Icon(Icons.image_outlined, size: 36, color: _C.greyLight),
      );
    }
    return Image.network(
      imageUrl,
      fit: BoxFit.cover,
      loadingBuilder: (ctx, child, prog) => prog == null
          ? child
          : Container(
              color: _C.pageBg,
              alignment: Alignment.center,
              child: const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: _C.forest,
                ),
              ),
            ),
      errorBuilder: (_, __, ___) => Container(
        color: _C.pageBg,
        child: const Icon(Icons.broken_image_outlined,
            size: 36, color: _C.greyLight),
      ),
    );
  }

  void _showLiveMediaViewer({
    required String imageUrl,
    required String caption,
    required int photoId,
  }) {
    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.92),
      builder: (ctx) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: SafeArea(
          child: Stack(
            children: [
              Center(
                child: InteractiveViewer(
                  minScale: 0.8,
                  maxScale: 4.0,
                  child: imageUrl.isNotEmpty
                      ? Image.network(
                          imageUrl,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.broken_image,
                            color: Colors.white30,
                            size: 80,
                          ),
                        )
                      : const Icon(Icons.image_not_supported,
                          color: Colors.white30, size: 80),
                ),
              ),
              Positioned(
                top: 10,
                left: 16,
                right: 16,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (caption.isNotEmpty)
                      Expanded(
                        child: Text(
                          caption,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      )
                    else
                      const SizedBox.shrink(),
                    IconButton(
                      icon:
                          const Icon(Icons.close, color: Colors.white, size: 28),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
              Positioned(
                bottom: 20,
                right: 20,
                child: GestureDetector(
                  onTap: () {
                    Navigator.pop(ctx);
                    _deleteGalleryPhoto(photoId);
                  },
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: _C.red.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.delete_outline,
                            color: Colors.white, size: 18),
                        SizedBox(width: 6),
                        Text(
                          'Delete',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Milk Production Tab
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildMilkTab() {
    // If real milk records exist, display them; otherwise display the rich history mockup
    final List<Widget> records;

    if (_apiMilkRecords.isNotEmpty) {
      records = _apiMilkRecords.map<Widget>((item) {
        final r = item as Map<String, dynamic>;
        final date = r['record_date']?.toString() ?? 'Date';
        final qty = r['total_quantity'] ?? r['quantity'] ?? '0';
        final morning = r['morning_quantity'] ?? '0';
        final evening = r['evening_quantity'] ?? '0';
        return _buildMilkRecordItem(
          date,
          '$qty Liters',
          'AM: $morning L • PM: $evening L',
        );
      }).toList();
    } else {
      final parsedYield = double.tryParse(_yieldValue);
      final eveningYield = parsedYield != null
          ? (parsedYield - 17.0).toStringAsFixed(1)
          : '17.2';
      records = [
        _buildMilkRecordItem(
          'Today',
          '$_yieldValue Liters',
          'AM: 17.0 L • PM: $eveningYield L',
        ),
        _buildMilkRecordItem(
            'Yesterday', '33.8 Liters', 'AM: 16.8 L • PM: 17.0 L'),
        _buildMilkRecordItem(
            '2 days ago', '32.4 Liters', 'AM: 16.0 L • PM: 16.4 L'),
        _buildMilkRecordItem(
            '3 days ago', '34.0 Liters', 'AM: 17.0 L • PM: 17.0 L'),
      ];
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildMilkStatsGrid(),
        const SizedBox(height: 14),
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _cardTitle('Recent Milking History', size: 15),
              const SizedBox(height: 10),
              ..._separated(records, 16),
            ],
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildMilkStatsGrid() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildSpecCard(
                icon: Icons.opacity,
                label: 'AVG FAT CONTENT',
                value: '3.95 %',
                valueColor: _C.forest,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildSpecCard(
                icon: Icons.bubble_chart_outlined,
                label: 'AVG PROTEIN',
                value: '3.24 %',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildSpecCard(
                icon: Icons.calendar_today,
                label: 'DAYS IN MILK (DIM)',
                value: '142 Days',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildSpecCard(
                icon: Icons.functions,
                label: 'TOTAL LACTATION',
                value: '4,820 L',
                valueColor: _C.forest,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMilkRecordItem(String day, String total, String sessions) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              day,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: _C.text,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              sessions,
              style: const TextStyle(fontSize: 11, color: _C.grey),
            ),
          ],
        ),
        Text(
          total,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.bold,
            color: _C.forest,
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Health Record Tab
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildHealthTab() {
    // If real vaccinations exist, display them; otherwise display the rich mockup
    final List<Widget> vaccineItems;
    if (_apiVaccinationRecords.isNotEmpty) {
      vaccineItems = _apiVaccinationRecords.map<Widget>((item) {
        final v = item as Map<String, dynamic>;
        final title = v['vaccine_name']?.toString() ?? 'Vaccination';
        final date = v['vaccination_date']?.toString() ??
            v['scheduled_date']?.toString() ??
            'Date';
        final isDone =
            (v['status'] ?? 'done').toString().toLowerCase() == 'done' ||
                (v['status'] ?? '').toString().toLowerCase() == 'completed';
        return _buildVaccineItem(title, date, isDone);
      }).toList();
    } else {
      vaccineItems = [
        _buildVaccineItem('Brucellosis Vaccine', 'Oct 10, 2023', true),
        _buildVaccineItem('Anthrax Vaccine', 'Sep 15, 2023', true),
        _buildVaccineItem('Foot and Mouth Disease (FMD)', 'Upcoming', false),
      ];
    }

    // If real health logs exist, display them; otherwise display mockup
    final List<Widget> healthItems;
    if (_apiHealthRecords.isNotEmpty) {
      healthItems = _apiHealthRecords.map<Widget>((item) {
        final h = item as Map<String, dynamic>;
        return _buildVetLogItem(
          date: h['checkup_date']?.toString() ??
              h['created_at']?.toString() ??
              'Recent',
          title: h['diagnosis']?.toString() ??
              h['condition']?.toString() ??
              'Veterinary Health Assessment',
          notes: h['treatment']?.toString() ??
              h['notes']?.toString() ??
              'Routine veterinary examination and vitals checked.',
          vet: h['veterinarian']?.toString() ?? 'Dr. Amit Verma',
        );
      }).toList();
    } else {
      healthItems = [
        _buildVetLogItem(
          date: 'Oct 12, 2023',
          title: 'Routine Health Checkup',
          notes:
              'Normal heart rate and respiration. Rumen contractions are strong and regular. Checked eyes and muzzle, all clean. Body condition score is stable at 3.75.',
          vet: 'Dr. Amit Verma',
        ),
        _buildVetLogItem(
          date: 'Sep 04, 2023',
          title: 'Post-Calving Recovery Review',
          notes:
              'Excellent postpartum recovery. Normal feed intake. No signs of calcium deficiency or ketosis.',
          vet: 'Dr. Amit Verma',
        ),
      ];
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildVitalsGrid(),
        const SizedBox(height: 14),
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _cardTitle('Vaccination Status', size: 15),
              const SizedBox(height: 14),
              ..._separated(vaccineItems, 16),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _cardTitle('Veterinary Consultation Log', size: 15),
              const SizedBox(height: 14),
              ..._separated(healthItems, 20),
            ],
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildVitalsGrid() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildVitalCard(
                icon: Icons.thermostat,
                iconColor: const Color(0xFFD97706),
                iconBg: const Color(0xFFFEF3C7),
                label: 'TEMP',
                value: '101.5 °F',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildVitalCard(
                icon: Icons.favorite_border,
                iconColor: _C.red,
                iconBg: const Color(0xFFFEE2E2),
                label: 'HEART RATE',
                value: '64 bpm',
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildVitalCard(
                icon: Icons.air_outlined,
                iconColor: const Color(0xFF4F46E5),
                iconBg: const Color(0xFFE0E7FF),
                label: 'RESPIRATION',
                value: '22 / min',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildVitalCard(
                icon: Icons.health_and_safety_outlined,
                iconColor: _C.emerald,
                iconBg: _C.emeraldBg,
                label: 'HEALTH SCORE',
                value: '88 / 100',
                valueColor: _C.emerald,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildVitalCard({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String label,
    required String value,
    Color valueColor = _C.text,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: _cardDecoration(radius: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
            child: Icon(icon, color: iconColor, size: 18),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                  color: _C.grey,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.bold,
                  color: valueColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildVaccineItem(String title, String date, bool isDone) {
    final statusColor = isDone ? _C.emerald : _C.orange;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: _C.text,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Target Date: $date',
              style: const TextStyle(fontSize: 11, color: _C.grey),
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: isDone ? _C.emeraldBg : _C.orangeBg,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isDone ? Icons.check_circle : Icons.schedule,
                size: 11,
                color: statusColor,
              ),
              const SizedBox(width: 3),
              Text(
                isDone ? 'Administered' : 'Upcoming',
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.bold,
                  color: statusColor,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildVetLogItem({
    required String date,
    required String title,
    required String notes,
    required String vet,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: _C.text,
              ),
            ),
            Text(
              date,
              style: const TextStyle(fontSize: 11, color: _C.greyLight),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          notes,
          style: const TextStyle(
            fontSize: 11.5,
            color: _C.textSoft,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            const Icon(Icons.person_pin_outlined, size: 12, color: _C.grey),
            const SizedBox(width: 4),
            Text(
              vet,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: _C.textSoft,
              ),
            ),
          ],
        ),
      ],
    );
  }
}