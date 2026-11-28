import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/auth_service.dart';

class FarmGalleryScreen extends StatefulWidget {
  final Map<String, dynamic>? preselectedFarm;

  const FarmGalleryScreen({super.key, this.preselectedFarm});

  @override
  State<FarmGalleryScreen> createState() => _FarmGalleryScreenState();
}

class _FarmGalleryScreenState extends State<FarmGalleryScreen> {
  static const Color _primaryGreen = Color(0xFF0C3823);
  static const Color _accentGreen = Color(0xFF2D6A4F);
  static const Color _bg = Color(0xFFEFF6F1);
  static const Color _border = Color(0xFFE5E7EB);
  static const Color _textDark = Color(0xFF111827);
  static const Color _textGrey = Color(0xFF6B7280);

  List<dynamic> _farms = [];
  Map<String, dynamic>? _selectedFarm;

  List<dynamic> _photos = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _selectedFarm = widget.preselectedFarm;
    _initData();
  }

  Future<void> _initData() async {
    setState(() => _isLoading = true);
    await _loadFarms();
    await _loadGallery();
  }

  Future<void> _loadFarms() async {
    try {
      final res = await AuthService.getFarms();
      if (res['success'] == true && res['data'] is List) {
        if (!mounted) return;
        setState(() {
          _farms = res['data'];
          if (_selectedFarm == null && _farms.isNotEmpty) {
            // Default to first farm if preselected is null
            _selectedFarm = _farms.first as Map<String, dynamic>;
          }
        });
      }
    } catch (_) {}
  }

  Future<void> _loadGallery() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final farmId = _selectedFarm?['id'] is int
          ? _selectedFarm!['id'] as int
          : int.tryParse(_selectedFarm?['id']?.toString() ?? '');

      final res = await AuthService.getFarmGallery(farmId: farmId);
      if (!mounted) return;

      if (res['success'] == true) {
        setState(() {
          _photos = (res['data'] is List) ? res['data'] as List<dynamic> : [];
          _isLoading = false;
        });
      } else {
        setState(() {
          _photos = [];
          _error = res['message'] ?? 'Failed to load farm gallery.';
          _isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _photos = [];
        _error = 'Error loading gallery: $e';
        _isLoading = false;
      });
    }
  }

  static String _resolveImageUrl(dynamic raw) {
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

  Future<void> _pickAndUploadPhoto() async {
    final farmId = _selectedFarm?['id'] is int
        ? _selectedFarm!['id'] as int
        : int.tryParse(_selectedFarm?['id']?.toString() ?? '');

    if (farmId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a farm first.')),
      );
      return;
    }

    final picker = ImagePicker();
    final XFile? picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;

    // Caption input dialog
    String caption = '';
    final captionCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Add Farm Photo',
          style: TextStyle(fontWeight: FontWeight.bold, color: _textDark),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Farm: ${_selectedFarm?['name'] ?? 'Selected Farm'}',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: _accentGreen,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: captionCtrl,
              decoration: InputDecoration(
                hintText: 'Enter photo caption or description...',
                hintStyle: const TextStyle(fontSize: 13, color: _textGrey),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: _border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: _primaryGreen, width: 1.5),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: _textGrey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryGreen,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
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
        content: Row(
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: Colors.white),
            ),
            SizedBox(width: 12),
            Text('Uploading farm photo...'),
          ],
        ),
        duration: Duration(seconds: 4),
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
    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    if (res['success'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Farm photo uploaded successfully!'),
          backgroundColor: Color(0xFF16A34A),
        ),
      );
      _loadGallery();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res['message'] ?? 'Failed to upload photo.'),
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
    }
  }

  Future<void> _deletePhoto(int photoId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Photo',
            style: TextStyle(fontWeight: FontWeight.bold, color: _textDark)),
        content: const Text(
          'Are you sure you want to permanently delete this photo from the farm gallery?',
          style: TextStyle(color: _textGrey, fontSize: 13.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: _textGrey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    final res = await AuthService.deleteFarmGalleryPhoto(photoId);
    if (!mounted) return;

    if (res['success'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Photo deleted.'),
          backgroundColor: Color(0xFF16A34A),
        ),
      );
      _loadGallery();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res['message'] ?? 'Delete failed.'),
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
    }
  }

  void _showFullscreenViewer(Map<String, dynamic> photo, int photoId) {
    final rawUrl = photo['image_url'] ?? photo['image_path'] ?? '';
    final imageUrl = _resolveImageUrl(rawUrl);
    final caption = photo['caption']?.toString() ?? '';
    final farmName = photo['farm'] is Map
        ? photo['farm']['name']?.toString() ?? ''
        : (_selectedFarm?['name']?.toString() ?? '');

    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.95),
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
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (farmName.isNotEmpty)
                            Text(
                              farmName,
                              style: const TextStyle(
                                color: Color(0xFF86EFAC),
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          if (caption.isNotEmpty)
                            Text(
                              caption,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close,
                          color: Colors.white, size: 28),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
              Positioned(
                bottom: 24,
                right: 20,
                child: GestureDetector(
                  onTap: () {
                    Navigator.pop(ctx);
                    _deletePhoto(photoId);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDC2626).withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.delete_outline,
                            color: Colors.white, size: 18),
                        SizedBox(width: 6),
                        Text(
                          'Delete Photo',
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
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _primaryGreen,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Farm Gallery',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            tooltip: 'Refresh',
            onPressed: _initData,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _pickAndUploadPhoto,
        backgroundColor: _primaryGreen,
        icon: const Icon(Icons.add_a_photo_rounded, color: Colors.white),
        label: const Text(
          'Add Photo',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 13.5,
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _loadGallery,
        color: _primaryGreen,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics()),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Farm Selector Card
              _buildFarmSelector(),
              const SizedBox(height: 16),

              // Header info count
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Photos (${_photos.length})',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: _textDark,
                    ),
                  ),
                  if (_photos.isNotEmpty)
                    Text(
                      'Tap to view / delete',
                      style: TextStyle(fontSize: 12, color: _textGrey),
                    ),
                ],
              ),
              const SizedBox(height: 12),

              // Content Area
              _buildContent(),
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFarmSelector() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFDCFCE7),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.agriculture_rounded,
                color: _primaryGreen, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'SELECT FARM',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: _textGrey,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 2),
                if (_farms.isEmpty)
                  const Text('Loading farms...',
                      style: TextStyle(fontSize: 14, color: _textDark))
                else
                  DropdownButtonHideUnderline(
                    child: DropdownButton<int>(
                      isExpanded: true,
                      value: _selectedFarm?['id'] as int?,
                      hint: const Text('Select a farm',
                          style: TextStyle(fontSize: 14)),
                      icon: const Icon(Icons.arrow_drop_down_rounded,
                          color: _primaryGreen),
                      items: _farms.map<DropdownMenuItem<int>>((f) {
                        return DropdownMenuItem<int>(
                          value: f['id'] as int,
                          child: Text(
                            f['name']?.toString() ?? 'Farm #${f['id']}',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: _textDark,
                            ),
                          ),
                        );
                      }).toList(),
                      onChanged: (newId) {
                        if (newId != null) {
                          final match = _farms.firstWhere(
                            (f) => f['id'] == newId,
                            orElse: () => null,
                          );
                          if (match != null) {
                            setState(() {
                              _selectedFarm = match as Map<String, dynamic>;
                            });
                            _loadGallery();
                          }
                        }
                      },
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return Container(
        height: 240,
        alignment: Alignment.center,
        child: const CircularProgressIndicator(color: _primaryGreen),
      );
    }

    if (_error != null) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFFEE2E2)),
        ),
        child: Column(
          children: [
            const Icon(Icons.error_outline_rounded,
                color: Color(0xFFDC2626), size: 36),
            const SizedBox(height: 8),
            Text(_error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFFDC2626))),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _loadGallery,
              style: ElevatedButton.styleFrom(backgroundColor: _primaryGreen),
              child: const Text('Try Again',
                  style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );
    }

    if (_photos.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFDCFCE7),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.photo_library_outlined,
                  color: _primaryGreen, size: 36),
            ),
            const SizedBox(height: 14),
            const Text(
              'No photos in this farm gallery',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: _textDark,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Upload photos of your barns, sheds, fields, and equipment to keep your farm documentation organized.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: _textGrey, height: 1.4),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: _pickAndUploadPhoto,
              icon: const Icon(Icons.add_a_photo_rounded, size: 16),
              label: const Text('Upload Photo'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryGreen,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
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
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.88,
      ),
      itemCount: _photos.length,
      itemBuilder: (context, index) {
        final photo = _photos[index] as Map<String, dynamic>;
        final rawUrl = photo['image_url'] ?? photo['image_path'] ?? '';
        final imageUrl = _resolveImageUrl(rawUrl);
        final caption = photo['caption']?.toString() ?? '';
        final photoId = photo['id'] is int
            ? photo['id'] as int
            : int.tryParse(photo['id']?.toString() ?? '') ?? 0;

        return GestureDetector(
          onTap: () => _showFullscreenViewer(photo, photoId),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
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
                                    color: _bg,
                                    alignment: Alignment.center,
                                    child: const SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: _primaryGreen,
                                      ),
                                    ),
                                  ),
                            errorBuilder: (_, __, ___) => Container(
                              color: _bg,
                              child: const Icon(Icons.broken_image_outlined,
                                  size: 36, color: _textGrey),
                            ),
                          )
                        : Container(
                            color: _bg,
                            child: const Icon(Icons.image_outlined,
                                size: 36, color: _textGrey),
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
                            Colors.black.withValues(alpha: 0.65),
                          ],
                          stops: const [0.55, 1.0],
                        ),
                      ),
                    ),
                  ),
                  // Delete button top-right
                  Positioned(
                    top: 8,
                    right: 8,
                    child: GestureDetector(
                      onTap: () => _deletePhoto(photoId),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.55),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.delete_outline_rounded,
                            color: Colors.white, size: 15),
                      ),
                    ),
                  ),
                  // Caption bottom
                  if (caption.isNotEmpty)
                    Positioned(
                      left: 10,
                      right: 10,
                      bottom: 8,
                      child: Text(
                        caption,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          shadows: [
                            Shadow(color: Colors.black54, blurRadius: 3),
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
}
