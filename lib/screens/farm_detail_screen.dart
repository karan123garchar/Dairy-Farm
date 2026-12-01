import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../services/auth_service.dart';
import 'animal_list_screen.dart';
import 'animal_register_screen.dart';
import 'animal_detail_screen.dart';
import 'farm_gallery_screen.dart';

class FarmDetailScreen extends StatefulWidget {
  final Map<String, dynamic> farm;

  const FarmDetailScreen({super.key, required this.farm});

  @override
  State<FarmDetailScreen> createState() => _FarmDetailScreenState();
}

class _FarmDetailScreenState extends State<FarmDetailScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  bool _isEditing = false;
  bool _isLoading = false;

  List<dynamic> _farmAnimals = [];
  bool _loadingAnimals = true;

  // ── Farm Gallery ──
  List<dynamic> _farmGallery = [];
  bool _loadingFarmGallery = false;
  List<dynamic> _farmAnimalGallery = [];
  bool _loadingAnimalGallery = false;

  final _formKey = GlobalKey<FormState>();

  // Controllers — pre-filled from farm data
  late TextEditingController _farmNameCtrl;
  late TextEditingController _ownerNameCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _emailCtrl;
  late TextEditingController _addressCtrl;
  late TextEditingController _cityCtrl;
  late TextEditingController _stateCtrl;
  late TextEditingController _pincodeCtrl;
  late TextEditingController _descriptionCtrl;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _animController.forward();

    // Pre-fill controllers
    final f = widget.farm;
    _farmNameCtrl = TextEditingController(text: f['name']?.toString() ?? '');
    _ownerNameCtrl = TextEditingController(
      text: f['owner_name']?.toString() ?? '',
    );
    _phoneCtrl = TextEditingController(text: f['phone']?.toString() ?? '');
    _emailCtrl = TextEditingController(text: f['email']?.toString() ?? '');
    _addressCtrl = TextEditingController(text: f['address']?.toString() ?? '');
    _cityCtrl = TextEditingController(text: f['city']?.toString() ?? '');
    _stateCtrl = TextEditingController(text: f['state']?.toString() ?? '');
    _pincodeCtrl = TextEditingController(text: f['pincode']?.toString() ?? '');
    _descriptionCtrl = TextEditingController(
      text: f['description']?.toString() ?? '',
    );

    _loadFarmAnimals();
    _loadFarmGallery();
  }

  Future<void> _loadFarmAnimals() async {
    final farmId = widget.farm['id'] is int
        ? widget.farm['id'] as int
        : int.tryParse(widget.farm['id'].toString());
    if (farmId == null) return;

    final res = await AuthService.getAnimals(farmId: farmId);
    if (!mounted) return;

    if (res['success'] == true && res['data'] != null) {
      final data = res['data'];
      List<dynamic> list = [];
      if (data is List) {
        list = data;
      } else if (data is Map) {
        list = data['animals'] ?? data['data'] ?? [];
      }
      setState(() {
        _farmAnimals = list;
        _loadingAnimals = false;
      });
    } else {
      setState(() => _loadingAnimals = false);
    }
  }

  // ── Farm Gallery Helpers ──────────────────────────────────────────────────

  Future<void> _loadFarmGallery() async {
    final farmId = widget.farm['id'] is int
        ? widget.farm['id'] as int
        : int.tryParse(widget.farm['id']?.toString() ?? '');
    if (farmId == null) return;
    setState(() {
      _loadingFarmGallery = true;
      _loadingAnimalGallery = true;
    });
    try {
      final results = await Future.wait([
        AuthService.getFarmGallery(farmId: farmId),
        AuthService.getAnimalGallery(farmId: farmId),
      ]);
      if (mounted) {
        setState(() {
          _farmGallery = (results[0]['data'] is List)
              ? results[0]['data'] as List<dynamic>
              : [];
          _farmAnimalGallery = (results[1]['data'] is List)
              ? results[1]['data'] as List<dynamic>
              : [];
          _loadingFarmGallery = false;
          _loadingAnimalGallery = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loadingFarmGallery = false;
          _loadingAnimalGallery = false;
        });
      }
    }
  }

  Future<void> _pickAndUploadFarmPhoto() async {
    final farmId = widget.farm['id'] is int
        ? widget.farm['id'] as int
        : int.tryParse(widget.farm['id']?.toString() ?? '');
    if (farmId == null) return;

    final picker = ImagePicker();
    final XFile? picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;

    String caption = '';
    final captionCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Add Caption',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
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
              backgroundColor: const Color(0xFF43E97B),
              foregroundColor: const Color(0xFF0F1E1A),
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
    if (confirmed != true || !mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Uploading photo...'),
        duration: Duration(seconds: 2),
      ),
    );

    final bytes = await picked.readAsBytes();
    final fileName = picked.name.isNotEmpty ? picked.name : 'farm_photo.jpg';
    final res = await AuthService.uploadFarmGalleryPhoto(
      farmId: farmId,
      imageBytes: bytes,
      fileName: fileName,
      caption: caption.isNotEmpty ? caption : null,
    );
    if (!mounted) return;
    if (res['success'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Photo uploaded!'),
          backgroundColor: Color(0xFF16A34A),
        ),
      );
      _loadFarmGallery();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res['message'] ?? 'Upload failed.'),
          backgroundColor: const Color(0xFFE53E3E),
        ),
      );
    }
  }

  Future<void> _deleteFarmPhoto(int photoId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Delete Photo',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: const Text('Are you sure you want to delete this photo?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE53E3E),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    final res = await AuthService.deleteFarmGalleryPhoto(photoId);
    if (!mounted) return;
    if (res['success'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Photo deleted.'),
          backgroundColor: Color(0xFF16A34A),
        ),
      );
      _loadFarmGallery();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res['message'] ?? 'Delete failed.'),
          backgroundColor: const Color(0xFFE53E3E),
        ),
      );
    }
  }

  void _showFarmPhotoViewer(
    Map<String, dynamic> photo,
    int photoId, {
    bool allowDelete = true,
  }) {
    final imageUrl = photo['image_url']?.toString() ?? '';
    final caption = photo['caption']?.toString() ?? '';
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
                      : const Icon(
                          Icons.image_not_supported,
                          color: Colors.white30,
                          size: 80,
                        ),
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
                      icon: const Icon(
                        Icons.close,
                        color: Colors.white,
                        size: 28,
                      ),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
              if (allowDelete)
                Positioned(
                  bottom: 20,
                  right: 20,
                  child: GestureDetector(
                    onTap: () {
                      Navigator.pop(ctx);
                      _deleteFarmPhoto(photoId);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE53E3E).withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.delete_outline,
                            color: Colors.white,
                            size: 18,
                          ),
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

  @override
  void dispose() {
    _animController.dispose();
    _farmNameCtrl.dispose();
    _ownerNameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _addressCtrl.dispose();
    _cityCtrl.dispose();
    _stateCtrl.dispose();
    _pincodeCtrl.dispose();
    _descriptionCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final farmId = widget.farm['id'] as int;

    final result = await AuthService.updateFarm(
      farmId: farmId,
      name: _farmNameCtrl.text.trim(),
      ownerName: _ownerNameCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      address: _addressCtrl.text.trim(),
      city: _cityCtrl.text.trim(),
      state: _stateCtrl.text.trim(),
      pincode: _pincodeCtrl.text.trim(),
      description: _descriptionCtrl.text.trim(),
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result['success'] == true) {
      setState(() => _isEditing = false);
      _showSnackBar(
        result['message'] ?? 'Farm updated successfully!',
        isError: false,
      );
      // Return updated data to caller
      await Future.delayed(const Duration(milliseconds: 500));
      if (mounted) Navigator.of(context).pop(result['data']);
    } else {
      _showSnackBar(result['message'] ?? 'Update failed.', isError: true);
    }
  }

  void _cancelEdit() {
    // Reset controllers to original values
    final f = widget.farm;
    _farmNameCtrl.text = f['name']?.toString() ?? '';
    _ownerNameCtrl.text = f['owner_name']?.toString() ?? '';
    _phoneCtrl.text = f['phone']?.toString() ?? '';
    _emailCtrl.text = f['email']?.toString() ?? '';
    _addressCtrl.text = f['address']?.toString() ?? '';
    _cityCtrl.text = f['city']?.toString() ?? '';
    _stateCtrl.text = f['state']?.toString() ?? '';
    _pincodeCtrl.text = f['pincode']?.toString() ?? '';
    _descriptionCtrl.text = f['description']?.toString() ?? '';
    setState(() => _isEditing = false);
  }

  void _showSnackBar(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle_outline,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(message, style: const TextStyle(color: Colors.white)),
            ),
          ],
        ),
        backgroundColor: isError
            ? const Color(0xFFE53E3E)
            : const Color(0xFF38A169),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = _farmNameCtrl.text.isNotEmpty
        ? _farmNameCtrl.text
        : widget.farm['name'] ?? 'Farm';
    final initials = name.isNotEmpty ? name[0].toUpperCase() : 'F';
    final status = widget.farm['status'] == true;
    final farmId = widget.farm['id']?.toString() ?? '-';

    return Scaffold(
      backgroundColor: const Color(0xFF0F0F1A),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0F0F1A), Color(0xFF0D1F0D), Color(0xFF0F1E1A)],
          ),
        ),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnim,
            child: Column(
              children: [
                // ── Top Bar ──
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 20,
                  ),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.08),
                            ),
                          ),
                          child: const Icon(
                            Icons.arrow_back_ios_new_rounded,
                            color: Colors.white70,
                            size: 18,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          _isEditing ? 'Edit Farm' : 'Farm Details',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      // Edit / Cancel button
                      if (!_isEditing)
                        GestureDetector(
                          onTap: () => setState(() => _isEditing = true),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Row(
                              children: [
                                Icon(
                                  Icons.edit_outlined,
                                  color: Colors.white,
                                  size: 16,
                                ),
                                SizedBox(width: 6),
                                Text(
                                  'Edit',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        GestureDetector(
                          onTap: _cancelEdit,
                          child: Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.06),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.08),
                              ),
                            ),
                            child: const Icon(
                              Icons.close_rounded,
                              color: Color(0xFFFC8181),
                              size: 20,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                // ── Scrollable Content ──
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          // ── Hero Card ──
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              vertical: 28,
                              horizontal: 20,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF43E97B), Color(0xFF38F9D7)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(24),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(
                                    0xFF43E97B,
                                  ).withValues(alpha: 0.35),
                                  blurRadius: 28,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 64,
                                  height: 64,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: Colors.white.withValues(
                                        alpha: 0.3,
                                      ),
                                      width: 2,
                                    ),
                                  ),
                                  child: Center(
                                    child: Text(
                                      initials,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 26,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        name,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 18,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'ID #$farmId',
                                        style: TextStyle(
                                          color: Colors.white.withValues(
                                            alpha: 0.75,
                                          ),
                                          fontSize: 13,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(
                                            alpha: 0.2,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        child: Text(
                                          status ? 'Active' : 'Inactive',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),

                          // ── Animals in Farm Section ──
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _sectionHeader(
                                '🐄 Animals (${_farmAnimals.length})',
                                const Color(0xFF38F9D7),
                              ),
                              Row(
                                children: [
                                  if (_farmAnimals.isNotEmpty)
                                    GestureDetector(
                                      onTap: () async {
                                        await Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) => AnimalListScreen(
                                              farm: widget.farm,
                                            ),
                                          ),
                                        );
                                        _loadFarmAnimals();
                                      },
                                      child: const Text(
                                        'View All',
                                        style: TextStyle(
                                          color: Color(0xFF43E97B),
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  const SizedBox(width: 12),
                                  GestureDetector(
                                    onTap: () async {
                                      final added = await Navigator.of(context)
                                          .push(
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  AnimalRegisterScreen(
                                                    preselectedFarm:
                                                        widget.farm,
                                                  ),
                                            ),
                                          );
                                      if (added != null) {
                                        _loadFarmAnimals();
                                      }
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [
                                            Color(0xFF43E97B),
                                            Color(0xFF38F9D7),
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Row(
                                        children: [
                                          Icon(
                                            Icons.add_rounded,
                                            color: Color(0xFF0F1E1A),
                                            size: 16,
                                          ),
                                          SizedBox(width: 4),
                                          Text(
                                            'Add Animal',
                                            style: TextStyle(
                                              color: Color(0xFF0F1E1A),
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          _buildAnimalsCard(),
                          const SizedBox(height: 24),

                          // ── Farm Gallery Section ──
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _sectionHeader(
                                '📸 Farm Gallery (${_farmGallery.length})',
                                const Color(0xFF43E97B),
                              ),
                              Row(
                                children: [
                                  GestureDetector(
                                    onTap: () async {
                                      await Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => FarmGalleryScreen(
                                            preselectedFarm: widget.farm,
                                          ),
                                        ),
                                      );
                                      _loadFarmGallery();
                                    },
                                    child: const Text(
                                      'View All',
                                      style: TextStyle(
                                        color: Color(0xFF43E97B),
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  GestureDetector(
                                    onTap: _pickAndUploadFarmPhoto,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [
                                            Color(0xFF43E97B),
                                            Color(0xFF38F9D7),
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Row(
                                        children: [
                                          Icon(
                                            Icons.add_a_photo_outlined,
                                            color: Color(0xFF0F1E1A),
                                            size: 15,
                                          ),
                                          SizedBox(width: 4),
                                          Text(
                                            'Add Photo',
                                            style: TextStyle(
                                              color: Color(0xFF0F1E1A),
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          _buildFarmGallerySection(),
                          const SizedBox(height: 24),

                          // ── Animal Photos in Farm Section ──
                          _sectionHeader(
                            '🐄 Animal Photos (${_farmAnimalGallery.length})',
                            const Color(0xFF38F9D7),
                          ),
                          const SizedBox(height: 12),
                          _buildAnimalGallerySection(),
                          const SizedBox(height: 24),

                          // ── Farm Info Section ──
                          _sectionHeader(
                            '🌾 Farm Information',
                            const Color(0xFF43E97B),
                          ),
                          const SizedBox(height: 12),
                          _buildCard([
                            _buildField(
                              controller: _farmNameCtrl,
                              label: 'Farm Name',
                              icon: Icons.store_outlined,
                              enabled: _isEditing,
                              validator: (v) => v == null || v.trim().isEmpty
                                  ? 'Required'
                                  : null,
                            ),
                            const SizedBox(height: 14),
                            _buildField(
                              controller: _descriptionCtrl,
                              label: 'Description',
                              icon: Icons.description_outlined,
                              enabled: _isEditing,
                              maxLines: 3,
                            ),
                          ]),
                          const SizedBox(height: 20),

                          // ── Owner Section ──
                          _sectionHeader(
                            '👤 Owner Details',
                            const Color(0xFF667EEA),
                          ),
                          const SizedBox(height: 12),
                          _buildCard([
                            _buildField(
                              controller: _ownerNameCtrl,
                              label: 'Owner Name',
                              icon: Icons.person_outline_rounded,
                              enabled: _isEditing,
                              validator: (v) => v == null || v.trim().isEmpty
                                  ? 'Required'
                                  : null,
                            ),
                            const SizedBox(height: 14),
                            _buildField(
                              controller: _phoneCtrl,
                              label: 'Phone',
                              icon: Icons.phone_outlined,
                              enabled: _isEditing,
                              keyboardType: TextInputType.phone,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(10),
                              ],
                              validator: (v) {
                                if (_isEditing &&
                                    (v == null || v.length != 10)) {
                                  return 'Enter valid 10-digit phone';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),
                            _buildField(
                              controller: _emailCtrl,
                              label: 'Email',
                              icon: Icons.email_outlined,
                              enabled: _isEditing,
                              keyboardType: TextInputType.emailAddress,
                              validator: (v) {
                                if (_isEditing &&
                                    (v == null ||
                                        !RegExp(
                                          r'^[\w.-]+@[\w.-]+\.\w+$',
                                        ).hasMatch(v))) {
                                  return 'Enter valid email';
                                }
                                return null;
                              },
                            ),
                          ]),
                          const SizedBox(height: 20),

                          // ── Location Section ──
                          _sectionHeader(
                            '📍 Location',
                            const Color(0xFFED8936),
                          ),
                          const SizedBox(height: 12),
                          _buildCard([
                            _buildField(
                              controller: _addressCtrl,
                              label: 'Address',
                              icon: Icons.location_on_outlined,
                              enabled: _isEditing,
                              maxLines: 2,
                              validator: (v) => v == null || v.trim().isEmpty
                                  ? 'Required'
                                  : null,
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildField(
                                    controller: _cityCtrl,
                                    label: 'City',
                                    icon: Icons.location_city_outlined,
                                    enabled: _isEditing,
                                    validator: (v) =>
                                        v == null || v.trim().isEmpty
                                        ? 'Required'
                                        : null,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _buildField(
                                    controller: _stateCtrl,
                                    label: 'State',
                                    icon: Icons.map_outlined,
                                    enabled: _isEditing,
                                    validator: (v) =>
                                        v == null || v.trim().isEmpty
                                        ? 'Required'
                                        : null,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            _buildField(
                              controller: _pincodeCtrl,
                              label: 'Pincode',
                              icon: Icons.pin_outlined,
                              enabled: _isEditing,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(6),
                              ],
                              validator: (v) {
                                if (_isEditing &&
                                    (v == null || v.length != 6)) {
                                  return '6-digit pincode required';
                                }
                                return null;
                              },
                            ),
                          ]),
                          const SizedBox(height: 28),

                          // ── Save Button (only in edit mode) ──
                          if (_isEditing)
                            SizedBox(
                              width: double.infinity,
                              height: 54,
                              child: ElevatedButton(
                                onPressed: _isLoading ? null : _saveChanges,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.transparent,
                                  shadowColor: Colors.transparent,
                                  padding: EdgeInsets.zero,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                child: Ink(
                                  decoration: BoxDecoration(
                                    gradient: _isLoading
                                        ? null
                                        : const LinearGradient(
                                            colors: [
                                              Color(0xFF43E97B),
                                              Color(0xFF38F9D7),
                                            ],
                                          ),
                                    color: _isLoading ? Colors.white12 : null,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Container(
                                    alignment: Alignment.center,
                                    child: _isLoading
                                        ? const SizedBox(
                                            width: 22,
                                            height: 22,
                                            child: CircularProgressIndicator(
                                              color: Colors.white,
                                              strokeWidth: 2.5,
                                            ),
                                          )
                                        : const Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Icon(
                                                Icons.save_rounded,
                                                color: Colors.white,
                                                size: 20,
                                              ),
                                              SizedBox(width: 8),
                                              Text(
                                                'Save Changes',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                  ),
                                ),
                              ),
                            ),
                          const SizedBox(height: 32),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Farm Gallery UI ──────────────────────────────────────────────────────
  Widget _buildFarmGallerySection() {
    if (_loadingFarmGallery) {
      return _buildGalleryLoadingBox();
    }
    if (_farmGallery.isEmpty) {
      return _buildGalleryEmptyBox(
        title: 'No farm photos yet',
        subtitle: 'Tap "Add Photo" to upload farm images.',
      );
    }
    return _buildPhotoGrid(_farmGallery, allowDelete: true);
  }

  Widget _buildAnimalGallerySection() {
    if (_loadingAnimalGallery) {
      return _buildGalleryLoadingBox();
    }
    if (_farmAnimalGallery.isEmpty) {
      return _buildGalleryEmptyBox(
        title: 'No animal photos yet',
        subtitle: 'Photos uploaded to animals in this farm will appear here.',
      );
    }
    return _buildPhotoGrid(
      _farmAnimalGallery,
      allowDelete: false,
      showAnimalBadge: true,
    );
  }

  Widget _buildGalleryLoadingBox() {
    return Container(
      height: 100,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
      ),
      child: const SizedBox(
        width: 24,
        height: 24,
        child: CircularProgressIndicator(
          color: Color(0xFF43E97B),
          strokeWidth: 2,
        ),
      ),
    );
  }

  Widget _buildGalleryEmptyBox({
    required String title,
    required String subtitle,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF43E97B).withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.photo_library_outlined,
              color: Color(0xFF43E97B),
              size: 26,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.45),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhotoGrid(
    List<dynamic> items, {
    required bool allowDelete,
    bool showAnimalBadge = false,
  }) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 0.88,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final photo = items[index] as Map<String, dynamic>;
        final imageUrl = photo['image_url']?.toString() ?? '';
        final caption = photo['caption']?.toString() ?? '';
        final photoId = photo['id'] is int
            ? photo['id'] as int
            : int.tryParse(photo['id']?.toString() ?? '') ?? 0;

        String? animalLabel;
        if (showAnimalBadge && photo['animal'] is Map) {
          final a = photo['animal'] as Map;
          final tag = a['tag_number']?.toString() ?? '';
          final name = a['name']?.toString() ?? '';
          animalLabel = tag.isNotEmpty
              ? (name.isNotEmpty ? '$tag • $name' : tag)
              : name;
        }

        return GestureDetector(
          onTap: () =>
              _showFarmPhotoViewer(photo, photoId, allowDelete: allowDelete),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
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
                                    color: Colors.white.withValues(alpha: 0.04),
                                    alignment: Alignment.center,
                                    child: const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Color(0xFF43E97B),
                                      ),
                                    ),
                                  ),
                            errorBuilder: (_, __, ___) => Container(
                              color: Colors.white.withValues(alpha: 0.04),
                              child: const Icon(
                                Icons.broken_image_outlined,
                                size: 32,
                                color: Colors.white30,
                              ),
                            ),
                          )
                        : Container(
                            color: Colors.white.withValues(alpha: 0.04),
                            child: const Icon(
                              Icons.image_outlined,
                              size: 32,
                              color: Colors.white30,
                            ),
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
                  if (animalLabel != null && animalLabel.isNotEmpty)
                    Positioned(
                      top: 6,
                      left: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          animalLabel,
                          style: const TextStyle(
                            color: Color(0xFF43E97B),
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  if (allowDelete)
                    Positioned(
                      top: 6,
                      right: 6,
                      child: GestureDetector(
                        onTap: () => _deleteFarmPhoto(photoId),
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.55),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.delete_outline,
                            color: Colors.white,
                            size: 14,
                          ),
                        ),
                      ),
                    ),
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
                          shadows: [
                            Shadow(color: Colors.black45, blurRadius: 2),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ── Animals Card in Farm Detail ──
  Widget _buildAnimalsCard() {
    if (_loadingAnimals) {
      return Container(
        height: 100,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
        ),
        child: const SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            color: Color(0xFF43E97B),
            strokeWidth: 2,
          ),
        ),
      );
    }

    if (_farmAnimals.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF43E97B).withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.pets_rounded,
                color: Color(0xFF43E97B),
                size: 26,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'No animals registered yet',
              style: TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Register cattle to track milk, health, and pedigree',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.45),
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 14),
            GestureDetector(
              onTap: () async {
                final added = await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        AnimalRegisterScreen(preselectedFarm: widget.farm),
                  ),
                );
                if (added != null) {
                  _loadFarmAnimals();
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF43E97B), Color(0xFF38F9D7)],
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add_rounded, color: Color(0xFF0F1E1A), size: 16),
                    SizedBox(width: 4),
                    Text(
                      'Add First Animal',
                      style: TextStyle(
                        color: Color(0xFF0F1E1A),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    final previewList = _farmAnimals.take(3).toList();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
      ),
      child: Column(
        children: [
          ...previewList.asMap().entries.map((entry) {
            final idx = entry.key;
            final animal = entry.value as Map<String, dynamic>;
            final tag = animal['tag_number']?.toString() ?? 'TAG';
            final name = animal['name']?.toString() ?? '';
            final gender =
                animal['gender']?.toString().toLowerCase() ?? 'female';
            final isFemale = gender == 'female';
            final animalType = animal['animal_type'] is Map
                ? animal['animal_type']['name']?.toString() ?? 'Animal'
                : 'Animal';
            final breed = animal['breed'] is Map
                ? animal['breed']['name']?.toString()
                : null;
            final status =
                animal['status']?.toString().toLowerCase() ?? 'active';

            return Column(
              children: [
                if (idx > 0) const Divider(color: Colors.white10, height: 1),
                InkWell(
                  onTap: () async {
                    final changed = await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => AnimalDetailScreen(animal: animal),
                      ),
                    );
                    if (changed == true) {
                      _loadFarmAnimals();
                    }
                  },
                  borderRadius: BorderRadius.circular(18),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: isFemale
                                ? const Color(
                                    0xFFFF6584,
                                  ).withValues(alpha: 0.15)
                                : const Color(
                                    0xFF4D96FF,
                                  ).withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            isFemale
                                ? Icons.female_rounded
                                : Icons.male_rounded,
                            color: isFemale
                                ? const Color(0xFFFF6584)
                                : const Color(0xFF4D96FF),
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    tag,
                                    style: const TextStyle(
                                      color: Color(0xFF43E97B),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  if (name.isNotEmpty) ...[
                                    const SizedBox(width: 6),
                                    Text(
                                      '• $name',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                breed != null
                                    ? '$animalType ($breed)'
                                    : animalType,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.5),
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: status == 'active'
                                ? const Color(
                                    0xFF43E97B,
                                  ).withValues(alpha: 0.15)
                                : const Color(
                                    0xFFED8936,
                                  ).withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            status.toUpperCase(),
                            style: TextStyle(
                              color: status == 'active'
                                  ? const Color(0xFF43E97B)
                                  : const Color(0xFFED8936),
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          Icons.arrow_forward_ios_rounded,
                          color: Colors.white.withValues(alpha: 0.25),
                          size: 12,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          }),
          if (_farmAnimals.length > 3) ...[
            const Divider(color: Colors.white10, height: 1),
            InkWell(
              onTap: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => AnimalListScreen(farm: widget.farm),
                  ),
                );
                _loadFarmAnimals();
              },
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(18),
                bottomRight: Radius.circular(18),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'View all ${_farmAnimals.length} animals',
                      style: const TextStyle(
                        color: Color(0xFF43E97B),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      color: Color(0xFF43E97B),
                      size: 14,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ── Section header ──
  Widget _sectionHeader(String title, Color color) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  // ── Card wrapper ──
  Widget _buildCard(List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  // ── Field ──
  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool enabled = true,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: enabled
                ? Colors.white70
                : Colors.white.withValues(alpha: 0.35),
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          enabled: enabled,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          maxLines: maxLines,
          validator: validator,
          style: TextStyle(
            color: enabled ? Colors.white : Colors.white.withValues(alpha: 0.6),
            fontSize: 14,
          ),
          decoration: InputDecoration(
            prefixIcon: Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Icon(
                icon,
                color: enabled
                    ? const Color(0xFF43E97B)
                    : Colors.white.withValues(alpha: 0.25),
                size: 18,
              ),
            ),
            prefixIconConstraints: const BoxConstraints(
              minWidth: 40,
              minHeight: 40,
            ),
            filled: true,
            fillColor: enabled
                ? Colors.white.withValues(alpha: 0.05)
                : Colors.white.withValues(alpha: 0.02),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: BorderSide(
                color: Colors.white.withValues(alpha: 0.1),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: BorderSide(
                color: Colors.white.withValues(alpha: 0.1),
              ),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: BorderSide(
                color: Colors.white.withValues(alpha: 0.05),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: const BorderSide(
                color: Color(0xFF43E97B),
                width: 1.5,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: const BorderSide(color: Color(0xFFE53E3E)),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: const BorderSide(
                color: Color(0xFFE53E3E),
                width: 1.5,
              ),
            ),
            errorStyle: const TextStyle(color: Color(0xFFFC8181), fontSize: 11),
          ),
        ),
      ],
    );
  }
}
