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
  int _selectedTab = 0;

  final List<String> _tabs = [
    'Overview',
    'Gallery',
    'Milk Production',
    'Health Record',
  ];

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
  Map<String, dynamic>? _rawMap;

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

  void _parseAnimalInput() {
    final a = widget.animal;

    if (a is Map) {
      final map = Map<String, dynamic>.from(a);
      _rawMap = map;
      _animalId = map['id'] is int
          ? map['id'] as int
          : int.tryParse(map['id']?.toString() ?? '');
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
      _yieldValue = (w != null && w.isNotEmpty) ? w : '34.2';

      _location = map['farm'] is Map
          ? (map['farm']['name']?.toString() ?? 'Stable Block A | Pen 04')
          : (map['location']?.toString() ?? 'Stable Block A | Pen 04');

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
        _weight = '$_yieldValue Kg';
        _location = a.location.toString();

        if (a.rawData is Map) {
          _rawMap = Map<String, dynamic>.from(a.rawData as Map);
          _animalId = _rawMap!['id'] is int
              ? _rawMap!['id'] as int
              : int.tryParse(_rawMap!['id']?.toString() ?? '');
          _heroImage = extractPhotoUrl(_rawMap);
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
    _location = 'Stable Block A | Pen 04';
    _heroImage = '';
  }

  Future<void> _loadLiveAnimalRecords() async {
    if (_animalId == null) return;

    // Fetch latest animal details to get real photo if missing
    try {
      final aRes = await AuthService.getAnimal(_animalId!);
      if (mounted && aRes['success'] == true && aRes['data'] is Map) {
        final fetchedPhoto = extractPhotoUrl(aRes['data']);
        if (fetchedPhoto.isNotEmpty) {
          setState(() {
            _heroImage = fetchedPhoto;
          });
        }
      }
    } catch (_) {}

    try {
      final hRes = await AuthService.getHealthRecords(animalId: _animalId);
      if (mounted && hRes['success'] == true && hRes['data'] is List) {
        setState(() => _apiHealthRecords = hRes['data']);
      }
    } catch (_) {}

    try {
      final vRes = await AuthService.getVaccinations(animalId: _animalId);
      if (mounted && vRes['success'] == true && vRes['data'] is List) {
        setState(() => _apiVaccinationRecords = vRes['data']);
      }
    } catch (_) {}

    try {
      final mRes = await AuthService.getMilkRecords(animalId: _animalId);
      if (mounted && mRes['success'] == true && mRes['data'] is List) {
        setState(() => _apiMilkRecords = mRes['data']);
      }
    } catch (_) {}
  }

  // ── Gallery Helpers ───────────────────────────────────────────────────────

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

  Future<void> _pickAndUploadPhoto() async {
    final picker = ImagePicker();
    final XFile? picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (picked == null || _animalId == null || !mounted) return;

    // Show caption dialog
    String caption = '';
    final captionCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Add Caption', style: TextStyle(fontWeight: FontWeight.bold)),
        content: TextField(
          controller: captionCtrl,
          decoration: InputDecoration(
            hintText: 'Optional caption...',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0C3823), foregroundColor: Colors.white),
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
      const SnackBar(content: Text('Uploading photo...'), duration: Duration(seconds: 2)),
    );

    final res = await AuthService.uploadAnimalGalleryPhoto(
      animalId: _animalId!,
      imageBytes: bytes,
      fileName: fileName,
      caption: caption.isNotEmpty ? caption : null,
    );
    if (!mounted) return;
    if (res['success'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Photo uploaded successfully!'), backgroundColor: Color(0xFF16A34A)),
      );
      _loadGallery();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res['message'] ?? 'Upload failed.'), backgroundColor: const Color(0xFFDC2626)),
      );
    }
  }

  Future<void> _deleteGalleryPhoto(int photoId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Photo', style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text('Are you sure you want to delete this photo?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFDC2626), foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    final res = await AuthService.deleteAnimalGalleryPhoto(photoId);
    if (!mounted) return;
    if (res['success'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Photo deleted.'), backgroundColor: Color(0xFF16A34A)),
      );
      _loadGallery();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res['message'] ?? 'Delete failed.'), backgroundColor: const Color(0xFFDC2626)),
      );
    }
  }

  Future<void> _deleteAnimal() async {
    if (_animalId == null) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Animal', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text('Are you sure you want to remove animal #$_tagId ($_animalName)?'),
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
      final res = await AuthService.deleteAnimal(_animalId!);
      if (!mounted) return;
      if (res['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Animal deleted successfully.')),
        );
        Navigator.pop(context, true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEFF6F1),
      appBar: _buildAppBar(),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Hero Image Header ──
            _buildHeroHeader(
              name: _animalName.contains('-') ? _animalName : '$_animalName - $_breed Elite',
              tagId: _tagId.startsWith('Tag') ? _tagId : 'Tag #$_tagId',
              imageUrl: _heroImage,
              location: _location,
            ),

            // ── Tabs Navigation Bar ──
            _buildTabBar(),

            // ── Tab Content ──
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: _buildTabContent(
                age: _age,
                breed: _breed,
                status: _status,
                yieldValue: _yieldValue,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── AppBar ──────────────────────────────────────────────
  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: const Color(0xFF0C3823),
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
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
            if (val == 'health') {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const HealthRegisterScreen()),
              );
            } else if (val == 'vaccine') {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const VaccinationRegisterScreen()),
              );
            } else if (val == 'breeding') {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const BreedingRegisterScreen()),
              );
            } else if (val == 'delete') {
              _deleteAnimal();
            }
          },
          itemBuilder: (_) => [
            const PopupMenuItem(
              value: 'health',
              child: Row(
                children: [
                  Icon(Icons.health_and_safety_outlined, size: 18, color: Color(0xFF0C3823)),
                  SizedBox(width: 8),
                  Text('Add Health Record'),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'vaccine',
              child: Row(
                children: [
                  Icon(Icons.vaccines_outlined, size: 18, color: Color(0xFF0C3823)),
                  SizedBox(width: 8),
                  Text('Add Vaccination'),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'breeding',
              child: Row(
                children: [
                  Icon(Icons.favorite_border_rounded, size: 18, color: Color(0xFF0C3823)),
                  SizedBox(width: 8),
                  Text('Add Breeding Record'),
                ],
              ),
            ),
            if (_animalId != null)
              const PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete_outline, size: 18, color: Color(0xFFDC2626)),
                    SizedBox(width: 8),
                    Text('Delete Animal', style: TextStyle(color: Color(0xFFDC2626))),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(width: 4),
      ],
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
          color: const Color(0xFF0C3823),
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
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0C3823).withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.2),
                        width: 0.5,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(Icons.stars, color: Color(0xFFFBBF24), size: 12),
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
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFC07A5E).withValues(alpha: 0.85),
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
              color: Color(0xFF22C55E),
              strokeWidth: 2,
            ),
          );
        },
        errorBuilder: (_, error, ___) => _buildFallbackHero(),
      );
    }
    return _buildFallbackHero();
  }

  Widget _buildFallbackHero() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0C3823), Color(0xFF1E5638), Color(0xFF2D6A4F)],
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
          border: Border(
            bottom: BorderSide(color: Color(0xFFE5E7EB), width: 1),
          ),
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: List.generate(_tabs.length, (index) {
              final isSelected = _selectedTab == index;
              return GestureDetector(
                onTap: () {
                  setState(() => _selectedTab = index);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: isSelected ? const Color(0xFF2D6A4F) : Colors.transparent,
                        width: 2.5,
                      ),
                    ),
                  ),
                  child: Text(
                    _tabs[index],
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected ? const Color(0xFF0C3823) : const Color(0xFF6B7280),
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
  Widget _buildTabContent({
    required String age,
    required String breed,
    required String status,
    required String yieldValue,
  }) {
    switch (_selectedTab) {
      case 0:
        return _buildOverviewTab(
          age: age,
          breed: breed,
          status: status,
          yieldValue: yieldValue,
        );
      case 1:
        return _buildGalleryTab();
      case 2:
        return _buildMilkTab(yieldValue: yieldValue);
      case 3:
        return _buildHealthTab();
      default:
        return const SizedBox.shrink();
    }
  }

  // ── Overview Tab ──────────────────────────────────────────
  Widget _buildOverviewTab({
    required String age,
    required String breed,
    required String status,
    required String yieldValue,
  }) {
    return Column(
      children: [
        _buildSpecsGrid(
          age: age,
          weight: _weight,
          breed: breed,
          status: status,
        ),
        const SizedBox(height: 14),
        _buildYieldBanner(yieldValue: yieldValue),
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
  Widget _buildSpecsGrid({
    required String age,
    required String weight,
    required String breed,
    required String status,
  }) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildSpecCard(
                icon: Icons.calendar_today_outlined,
                label: 'AGE',
                value: age,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildSpecCard(
                icon: Icons.scale_outlined,
                label: 'WEIGHT',
                value: weight,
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
                value: breed,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildSpecCard(
                icon: Icons.favorite_border_rounded,
                label: 'STATUS',
                value: status,
                valueColor: const Color(0xFF0C3823),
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
    Color valueColor = const Color(0xFF1F2937),
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: const Color(0xFF0C3823)),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: Color(0xFF6B7280),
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
  Widget _buildYieldBanner({required String yieldValue}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF072718),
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
              color: Color(0xFFA3AED0),
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                yieldValue,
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
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Health Summary',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF111827),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Text(
                'Last Vet Visit',
                style: TextStyle(
                  fontSize: 12.5,
                  color: Color(0xFF6B7280),
                ),
              ),
              Text(
                'Recent Checkup',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF374151),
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
              backgroundColor: Color(0xFFE5E7EB),
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF0C3823)),
            ),
          ),
          const SizedBox(height: 10),
          RichText(
            text: const TextSpan(
              style: TextStyle(fontSize: 11.5, color: Color(0xFF6B7280)),
              children: [
                TextSpan(text: 'General Health Score: '),
                TextSpan(
                  text: '92/100 (Optimal)',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF111827),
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
    final markers = ['A2A2 Protein', 'High Longevity', 'Fertility+'];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Genetic Markers',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF111827),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: markers.map((marker) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  marker,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF374151),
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
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Recent Activity',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF111827),
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    setState(() => _selectedTab = 3);
                  },
                  child: Row(
                    children: const [
                      Text(
                        'View Full History',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF0C3823),
                        ),
                      ),
                      SizedBox(width: 2),
                      Icon(Icons.chevron_right, size: 16, color: Color(0xFF0C3823)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFF3F4F6)),
          _buildActivityItem(
            icon: Icons.vaccines,
            iconBg: const Color(0xFFD1FAE5),
            iconColor: const Color(0xFF059669),
            title: 'Routine Vaccination Booster',
            subtitle: 'Immunization dose administered by Veterinary Officer',
            timeAgo: 'Recent',
          ),
          const Divider(height: 1, color: Color(0xFFF3F4F6)),
          _buildActivityItem(
            icon: Icons.medical_services_outlined,
            iconBg: const Color(0xFFFFEDD5),
            iconColor: const Color(0xFFEA580C),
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
                    color: Color(0xFF111827),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF6B7280),
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            timeAgo,
            style: const TextStyle(
              fontSize: 11,
              color: Color(0xFF9CA3AF),
            ),
          ),
        ],
      ),
    );
  }

  // ── Gallery Tab ───────────────────────────────────────────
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
                  color: Color(0xFF111827),
                ),
              ),
              ElevatedButton.icon(
                onPressed: _pickAndUploadPhoto,
                icon: const Icon(Icons.add_a_photo_outlined, size: 16),
                label: const Text('Add Photo', style: TextStyle(fontSize: 13)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0C3823),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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
        child: const CircularProgressIndicator(color: Color(0xFF0C3823)),
      );
    }

    if (_liveGallery.isEmpty) {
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
                color: const Color(0xFF0C3823).withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.photo_library_outlined, color: Color(0xFF0C3823), size: 32),
            ),
            const SizedBox(height: 12),
            const Text(
              'No photos yet',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF111827)),
            ),
            const SizedBox(height: 4),
            const Text(
              'Tap "Add Photo" to upload the first image for this animal.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: Color(0xFF6B7280)),
            ),
          ],
        ),
      );
    }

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
      itemBuilder: (context, index) => _buildLivePhotoCard(_liveGallery[index] as Map<String, dynamic>),
    );
  }

  Widget _buildLivePhotoCard(Map<String, dynamic> photo) {
    final rawUrl = photo['image_url'] ?? photo['image_path'] ?? '';
    final imageUrl = resolveImageUrl(rawUrl);
    final caption = photo['caption']?.toString() ?? '';
    final photoId = photo['id'] is int ? photo['id'] as int : int.tryParse(photo['id']?.toString() ?? '') ?? 0;

    return GestureDetector(
      onTap: () => _showLiveMediaViewer(imageUrl: imageUrl, caption: caption, photoId: photoId),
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
              Positioned.fill(
                child: imageUrl.isNotEmpty
                    ? Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        loadingBuilder: (ctx, child, prog) => prog == null
                            ? child
                            : Container(
                                color: const Color(0xFFEFF6F1),
                                alignment: Alignment.center,
                                child: const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF0C3823)),
                                ),
                              ),
                        errorBuilder: (_, __, ___) => Container(
                          color: const Color(0xFFEFF6F1),
                          child: const Icon(Icons.broken_image_outlined, size: 36, color: Color(0xFF9CA3AF)),
                        ),
                      )
                    : Container(
                        color: const Color(0xFFEFF6F1),
                        child: const Icon(Icons.image_outlined, size: 36, color: Color(0xFF9CA3AF)),
                      ),
              ),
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
                    child: const Icon(Icons.delete_outline, color: Colors.white, size: 14),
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
                          errorBuilder: (_, __, ___) => const Icon(Icons.broken_image, color: Colors.white30, size: 80),
                        )
                      : const Icon(Icons.image_not_supported, color: Colors.white30, size: 80),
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
                          style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600),
                        ),
                      )
                    else
                      const SizedBox.shrink(),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white, size: 28),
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
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDC2626).withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.delete_outline, color: Colors.white, size: 18),
                        SizedBox(width: 6),
                        Text('Delete', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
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

  // ── Milk Production Tab ───────────────────────────────────
  Widget _buildMilkTab({required String yieldValue}) {
    // If real milk records exist, display them; otherwise display the rich history mockup
    final List<Widget> milkRecordWidgets = [];

    if (_apiMilkRecords.isNotEmpty) {
      for (int i = 0; i < _apiMilkRecords.length; i++) {
        final r = _apiMilkRecords[i] as Map<String, dynamic>;
        final date = r['record_date']?.toString() ?? 'Date';
        final qty = r['total_quantity'] ?? r['quantity'] ?? '0';
        final morning = r['morning_quantity'] ?? '0';
        final evening = r['evening_quantity'] ?? '0';

        milkRecordWidgets.add(
          _buildMilkRecordItem(
            date,
            '$qty Liters',
            'AM: $morning L • PM: $evening L',
          ),
        );
        if (i < _apiMilkRecords.length - 1) {
          milkRecordWidgets.add(const Divider(color: Color(0xFFF3F4F6), height: 16));
        }
      }
    } else {
      milkRecordWidgets.addAll([
        _buildMilkRecordItem(
          'Today',
          '$yieldValue Liters',
          'AM: 17.0 L • PM: ${double.tryParse(yieldValue) != null ? (double.parse(yieldValue) - 17.0).toStringAsFixed(1) : "17.2"} L',
        ),
        const Divider(color: Color(0xFFF3F4F6), height: 16),
        _buildMilkRecordItem('Yesterday', '33.8 Liters', 'AM: 16.8 L • PM: 17.0 L'),
        const Divider(color: Color(0xFFF3F4F6), height: 16),
        _buildMilkRecordItem('2 days ago', '32.4 Liters', 'AM: 16.0 L • PM: 16.4 L'),
        const Divider(color: Color(0xFFF3F4F6), height: 16),
        _buildMilkRecordItem('3 days ago', '34.0 Liters', 'AM: 17.0 L • PM: 17.0 L'),
      ]);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildMilkStatsGrid(),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE5E7EB), width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Recent Milking History',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF111827),
                ),
              ),
              const SizedBox(height: 10),
              ...milkRecordWidgets,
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
                valueColor: const Color(0xFF0C3823),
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
                valueColor: const Color(0xFF0C3823),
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
                color: Color(0xFF1F2937),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              sessions,
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFF6B7280),
              ),
            ),
          ],
        ),
        Text(
          total,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.bold,
            color: Color(0xFF0C3823),
          ),
        ),
      ],
    );
  }

  // ── Health Record Tab ─────────────────────────────────────
  Widget _buildHealthTab() {
    // If real vaccinations exist, display them; otherwise display the rich mockup
    final List<Widget> vaccineWidgets = [];
    if (_apiVaccinationRecords.isNotEmpty) {
      for (int i = 0; i < _apiVaccinationRecords.length; i++) {
        final v = _apiVaccinationRecords[i] as Map<String, dynamic>;
        final title = v['vaccine_name']?.toString() ?? 'Vaccination';
        final date = v['vaccination_date']?.toString() ??
            v['scheduled_date']?.toString() ??
            'Date';
        final isDone = (v['status'] ?? 'done').toString().toLowerCase() == 'done' ||
            (v['status'] ?? '').toString().toLowerCase() == 'completed';

        vaccineWidgets.add(_buildVaccineItem(title, date, isDone));
        if (i < _apiVaccinationRecords.length - 1) {
          vaccineWidgets.add(const Divider(color: Color(0xFFF3F4F6), height: 16));
        }
      }
    } else {
      vaccineWidgets.addAll([
        _buildVaccineItem('Brucellosis Vaccine', 'Oct 10, 2023', true),
        const Divider(color: Color(0xFFF3F4F6), height: 16),
        _buildVaccineItem('Anthrax Vaccine', 'Sep 15, 2023', true),
        const Divider(color: Color(0xFFF3F4F6), height: 16),
        _buildVaccineItem('Foot and Mouth Disease (FMD)', 'Upcoming', false),
      ]);
    }

    // If real health logs exist, display them; otherwise display mockup
    final List<Widget> healthWidgets = [];
    if (_apiHealthRecords.isNotEmpty) {
      for (int i = 0; i < _apiHealthRecords.length; i++) {
        final h = _apiHealthRecords[i] as Map<String, dynamic>;
        final date = h['checkup_date']?.toString() ?? h['created_at']?.toString() ?? 'Recent';
        final title = h['diagnosis']?.toString() ??
            h['condition']?.toString() ??
            'Veterinary Health Assessment';
        final notes = h['treatment']?.toString() ??
            h['notes']?.toString() ??
            'Routine veterinary examination and vitals checked.';
        final vet = h['veterinarian']?.toString() ?? 'Dr. Amit Verma';

        healthWidgets.add(_buildVetLogItem(date: date, title: title, notes: notes, vet: vet));
        if (i < _apiHealthRecords.length - 1) {
          healthWidgets.add(const Divider(color: Color(0xFFF3F4F6), height: 20));
        }
      }
    } else {
      healthWidgets.addAll([
        _buildVetLogItem(
          date: 'Oct 12, 2023',
          title: 'Routine Health Checkup',
          notes:
              'Normal heart rate and respiration. Rumen contractions are strong and regular. Checked eyes and muzzle, all clean. Body condition score is stable at 3.75.',
          vet: 'Dr. Amit Verma',
        ),
        const Divider(color: Color(0xFFF3F4F6), height: 20),
        _buildVetLogItem(
          date: 'Sep 04, 2023',
          title: 'Post-Calving Recovery Review',
          notes:
              'Excellent postpartum recovery. Normal feed intake. No signs of calcium deficiency or ketosis.',
          vet: 'Dr. Amit Verma',
        ),
      ]);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildVitalsGrid(),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE5E7EB), width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Vaccination Status',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF111827),
                ),
              ),
              const SizedBox(height: 14),
              ...vaccineWidgets,
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE5E7EB), width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Veterinary Consultation Log',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF111827),
                ),
              ),
              const SizedBox(height: 14),
              ...healthWidgets,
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
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE5E7EB), width: 1),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(
                        color: Color(0xFFFEF3C7),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.thermostat,
                          color: Color(0xFFD97706), size: 18),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text('TEMP',
                            style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF6B7280))),
                        SizedBox(height: 2),
                        Text('101.5 °F',
                            style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1F2937))),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE5E7EB), width: 1),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(
                        color: Color(0xFFFEE2E2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.favorite_border,
                          color: Color(0xFFDC2626), size: 18),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text('HEART RATE',
                            style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF6B7280))),
                        SizedBox(height: 2),
                        Text('64 bpm',
                            style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1F2937))),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE5E7EB), width: 1),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(
                        color: Color(0xFFE0E7FF),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.air_outlined,
                          color: Color(0xFF4F46E5), size: 18),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text('RESPIRATION',
                            style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF6B7280))),
                        SizedBox(height: 2),
                        Text('22 / min',
                            style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1F2937))),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE5E7EB), width: 1),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(
                        color: Color(0xFFD1FAE5),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.health_and_safety_outlined,
                          color: Color(0xFF059669), size: 18),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text('HEALTH SCORE',
                            style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF6B7280))),
                        SizedBox(height: 2),
                        Text('88 / 100',
                            style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF059669))),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildVaccineItem(String title, String date, bool isDone) {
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
                color: Color(0xFF1F2937),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Target Date: $date',
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFF6B7280),
              ),
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: isDone ? const Color(0xFFD1FAE5) : const Color(0xFFFFEDD5),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isDone ? Icons.check_circle : Icons.schedule,
                size: 11,
                color: isDone ? const Color(0xFF059669) : const Color(0xFFEA580C),
              ),
              const SizedBox(width: 3),
              Text(
                isDone ? 'Administered' : 'Upcoming',
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.bold,
                  color: isDone ? const Color(0xFF059669) : const Color(0xFFEA580C),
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
                color: Color(0xFF1F2937),
              ),
            ),
            Text(
              date,
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFF9CA3AF),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          notes,
          style: const TextStyle(
            fontSize: 11.5,
            color: Color(0xFF4B5563),
            height: 1.4,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            const Icon(Icons.person_pin_outlined,
                size: 12, color: Color(0xFF6B7280)),
            const SizedBox(width: 4),
            Text(
              vet,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF4B5563),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
