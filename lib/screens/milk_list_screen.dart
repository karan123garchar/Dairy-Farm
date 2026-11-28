import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import 'milk_register_screen.dart';
import 'milk_report_screen.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Top Performer Model
// ─────────────────────────────────────────────────────────────────────────────
class TopPerformer {
  final String name;
  final String tag;
  final String avgYield;
  final String imagePath;
  final bool hasStar;

  const TopPerformer({
    required this.name,
    required this.tag,
    required this.avgYield,
    required this.imagePath,
    this.hasStar = true,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// MilkListScreen / MilkYieldScreen — Milk Yield & Production Dashboard
// ─────────────────────────────────────────────────────────────────────────────
typedef MilkYieldScreen = MilkListScreen;

class MilkListScreen extends StatefulWidget {
  final Map<String, dynamic>? farm;
  final Map<String, dynamic>? animal;

  const MilkListScreen({super.key, this.farm, this.animal});

  @override
  State<MilkListScreen> createState() => _MilkListScreenState();
}

class _MilkListScreenState extends State<MilkListScreen> {
  // ── Live stats computed from API ──
  double _todayMorningLiters = 0.0;
  double _todayEveningLiters = 0.0;
  double _mtdTotal = 0.0;
  double _allTimeTotal = 0.0;
  double _avgFat = 0.0;
  double _avgSnf = 0.0;

  // ── Dynamic labels (fall back to latest date/month when today is empty) ──
  String _dateCardTitle = "TODAY'S PRODUCTION";
  String _dateBadgeText = 'No entries today';
  String _mtdCardTitle = 'MONTH TO DATE';

  static const Color _primaryGreen = Color(0xFF0C3823);
  static const Color _bg = Color(0xFFEFF6F1);

  List<dynamic> _milkRecords = [];
  List<dynamic> _filteredRecords = [];
  bool _isLoading = true;
  String _searchQuery = '';
  final TextEditingController _searchCtrl = TextEditingController();

  List<TopPerformer> _topPerformers = [];

  double get _todayTotal => _todayMorningLiters + _todayEveningLiters;

  @override
  void initState() {
    super.initState();
    _loadMilkRecords();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadMilkRecords() async {
    setState(() => _isLoading = true);

    final farmId = widget.farm != null
        ? (widget.farm!['id'] is int
            ? widget.farm!['id'] as int
            : int.tryParse(widget.farm!['id'].toString()))
        : null;

    final animalId = widget.animal != null
        ? (widget.animal!['id'] is int
            ? widget.animal!['id'] as int
            : int.tryParse(widget.animal!['id'].toString()))
        : null;

    final result = await AuthService.getMilkRecords(
      farmId: farmId,
      animalId: animalId,
    );

    if (!mounted) return;

    if (result['success'] == true && result['data'] is List) {
      final records = result['data'] as List<dynamic>;
      _calculateStatsFromRecords(records);

      setState(() {
        _milkRecords = records;
        _isLoading = false;
      });
      _applyFilter();
    } else {
      setState(() => _isLoading = false);
    }
  }

  // ── Compute stats from live API records ──
  void _calculateStatsFromRecords(List<dynamic> records) {
    if (records.isEmpty) {
      setState(() {
        _todayMorningLiters = 0.0;
        _todayEveningLiters = 0.0;
        _mtdTotal = 0.0;
        _allTimeTotal = 0.0;
        _avgFat = 0.0;
        _avgSnf = 0.0;
        _topPerformers = [];
        _dateCardTitle = "TODAY'S PRODUCTION";
        _dateBadgeText = 'No entries today';
        _mtdCardTitle = 'MONTH TO DATE';
      });
      return;
    }

    final now = DateTime.now();
    final todayStr =
        "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
    final currentMonthStr =
        "${now.year}-${now.month.toString().padLeft(2, '0')}";

    double todayM = 0, todayE = 0, mtdSum = 0, allSum = 0;
    double fatSum = 0, snfSum = 0;
    int fatCount = 0, snfCount = 0;

    final Map<String, double> dateMorning = {};
    final Map<String, double> dateEvening = {};
    final Map<String, double> monthTotals = {};

    final Map<String, List<double>> animalYields = {};
    final Map<String, String> animalNames = {};

    for (final r in records) {
      final date = (r['record_date'] ?? '').toString();
      final m =
          double.tryParse(r['morning_quantity']?.toString() ?? '0') ?? 0.0;
      final e =
          double.tryParse(r['evening_quantity']?.toString() ?? '0') ?? 0.0;
      final total = r['total_quantity'] != null
          ? (double.tryParse(r['total_quantity'].toString()) ?? (m + e))
          : (m + e);

      final fat = double.tryParse(r['fat_percentage']?.toString() ?? '');
      final snf = double.tryParse(r['snf_percentage']?.toString() ?? '');

      allSum += total;

      if (date.startsWith(todayStr)) {
        todayM += m;
        todayE += e;
      }
      if (date.startsWith(currentMonthStr)) {
        mtdSum += total;
      }

      if (date.length >= 10) {
        dateMorning[date] = (dateMorning[date] ?? 0) + m;
        dateEvening[date] = (dateEvening[date] ?? 0) + e;
        final monthKey = date.substring(0, 7);
        monthTotals[monthKey] = (monthTotals[monthKey] ?? 0) + total;
      }

      if (fat != null && fat > 0) {
        fatSum += fat;
        fatCount++;
      }
      if (snf != null && snf > 0) {
        snfSum += snf;
        snfCount++;
      }

      final animalObj = r['animal'];
      final tag = animalObj is Map
          ? (animalObj['tag_number']?.toString() ?? '')
          : (r['animal_id']?.toString() ?? '');
      final name = animalObj is Map
          ? (animalObj['name']?.toString() ?? tag)
          : 'Animal $tag';
      if (tag.isNotEmpty && total > 0) {
        animalYields.putIfAbsent(tag, () => []).add(total);
        animalNames[tag] = name;
      }
    }

    // Fall back to latest recorded date if today is empty
    String dateTitle = "TODAY'S PRODUCTION";
    String dateBadge = 'No entries today';
    double showM = todayM, showE = todayE;

    if (todayM == 0 && todayE == 0 && dateMorning.isNotEmpty) {
      final sortedDates = dateMorning.keys.toList()..sort();
      final latestDate = sortedDates.last;
      showM = dateMorning[latestDate] ?? 0;
      showE = dateEvening[latestDate] ?? 0;
      dateTitle = 'LAST RECORDED ($latestDate)';
      dateBadge = (showM + showE) > 0 ? 'From records' : 'No entries';
    } else if (todayM > 0 || todayE > 0) {
      dateBadge = 'Live recorded';
    }

    // Fall back to latest month if current month is empty
    String mtdTitle = 'MONTH TO DATE';
    double showMtd = mtdSum;
    if (mtdSum == 0 && monthTotals.isNotEmpty) {
      final sortedMonths = monthTotals.keys.toList()..sort();
      final latestMonth = sortedMonths.last;
      showMtd = monthTotals[latestMonth] ?? 0;
      mtdTitle = 'MONTH: $latestMonth';
    }

    // Build top performers from real animal yield data
    final List<TopPerformer> performers = [];
    final sortedAnimals = animalYields.entries.toList()
      ..sort((a, b) {
        final avgA = a.value.reduce((x, y) => x + y) / a.value.length;
        final avgB = b.value.reduce((x, y) => x + y) / b.value.length;
        return avgB.compareTo(avgA);
      });

    final defaultPhotos = [
      'https://images.unsplash.com/photo-1546445317-29f4545e9d53?auto=format&fit=crop&w=400&q=80',
      'https://images.unsplash.com/photo-1527153857715-3908f2ae5e81?auto=format&fit=crop&w=400&q=80',
      'https://images.unsplash.com/photo-1570042225831-d98fa7577f1e?auto=format&fit=crop&w=400&q=80',
    ];

    for (int i = 0; i < sortedAnimals.length && i < 3; i++) {
      final entry = sortedAnimals[i];
      final avg = entry.value.reduce((x, y) => x + y) / entry.value.length;
      final cowName = animalNames[entry.key] ?? entry.key;
      performers.add(TopPerformer(
        name: cowName,
        tag: entry.key,
        avgYield: '${avg.toStringAsFixed(1)} L avg',
        imagePath: defaultPhotos[i % defaultPhotos.length],
        hasStar: i == 0,
      ));
    }

    setState(() {
      _todayMorningLiters = showM;
      _todayEveningLiters = showE;
      _mtdTotal = showMtd;
      _allTimeTotal = allSum;
      _avgFat = fatCount > 0 ? (fatSum / fatCount) : 0.0;
      _avgSnf = snfCount > 0 ? (snfSum / snfCount) : 0.0;
      _topPerformers = performers;
      _dateCardTitle = dateTitle;
      _dateBadgeText = dateBadge;
      _mtdCardTitle = mtdTitle;
    });
  }

  void _applyFilter() {
    setState(() {
      _filteredRecords = _milkRecords.where((item) {
        final q = _searchQuery.toLowerCase();
        final date = (item['record_date'] ?? '').toString().toLowerCase();
        final tag = (item['animal']?['tag_number'] ??
                item['animal_id']?.toString() ??
                '')
            .toString()
            .toLowerCase();
        final notes = (item['notes'] ?? '').toString().toLowerCase();
        return q.isEmpty ||
            date.contains(q) ||
            tag.contains(q) ||
            notes.contains(q);
      }).toList();
    });
  }

  Future<void> _deleteRecord(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Milk Entry',
            style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text('Are you sure you want to remove this record?'),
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
      final res = await AuthService.deleteMilkRecord(id);
      if (!mounted) return;
      if (res['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Record deleted successfully.')),
        );
        _loadMilkRecords();
      }
    }
  }

  void _openRegisterScreen({Map<String, dynamic>? existingRecord}) async {
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => MilkRegisterScreen(
          farm: widget.farm,
          animal: widget.animal,
          existingRecord: existingRecord,
        ),
      ),
    );

    if (updated == true) {
      _loadMilkRecords();
    }
  }

  int _uniqueDatesCount() {
    final dates = <String>{};
    for (final r in _milkRecords) {
      final d = (r['record_date'] ?? '').toString();
      if (d.isNotEmpty) dates.add(d);
    }
    return dates.isEmpty ? 1 : dates.length;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: _buildAppBar(),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header Section ──
            _buildHeaderSection(),

            const SizedBox(height: 14),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  // 1. TODAY'S / LATEST DATE PRODUCTION CARD
                  _buildTodayProductionCard(),
                  const SizedBox(height: 14),

                  // 2. MONTH TO DATE DARK CONTAINER
                  _buildMonthToDateCard(),
                  const SizedBox(height: 14),

                  // 3. ALL-TIME TOTAL CARD
                  _buildAllTimeTotalCard(),
                  const SizedBox(height: 14),

                  // 4. QUALITY METRICS SOFT CARD
                  _buildQualityMetricsCard(),
                  const SizedBox(height: 14),

                  // 5. TOP PERFORMERS CARD
                  _buildTopPerformersCard(),
                  const SizedBox(height: 20),

                  // 6. RECENT MILK ENTRIES (Real API records)
                  _buildMilkEntriesSection(),
                  const SizedBox(height: 80),
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openRegisterScreen(),
        backgroundColor: _primaryGreen,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text(
          'Add Milk Entry',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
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
        'Milk Production',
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
          onPressed: _loadMilkRecords,
          tooltip: 'Refresh',
        ),
        IconButton(
          icon: const Icon(Icons.show_chart, color: Colors.white, size: 22),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const MilkReportScreen()),
            );
          },
          tooltip: 'View Report & Charts',
        ),
        const SizedBox(width: 4),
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
            'Milk Yield Analytics',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: _primaryGreen,
              letterSpacing: -0.3,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Real-time herd production & morning/evening logs',
            style: TextStyle(
              fontSize: 12.5,
              color: Color(0xFF4B5563),
            ),
          ),
        ],
      ),
    );
  }

  // ── 1. Today's / Latest Production Card ─────────────────
  Widget _buildTodayProductionCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  _dateCardTitle,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF6B7280),
                    letterSpacing: 0.5,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _todayTotal > 0
                      ? const Color(0xFFDCFCE7)
                      : const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  _dateBadgeText,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                    color: _todayTotal > 0
                        ? const Color(0xFF15803D)
                        : const Color(0xFF6B7280),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                _todayTotal.toStringAsFixed(1),
                style: const TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF111827),
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'Liters Total',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF4B5563),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              // Morning Box
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                  ),
                  child: Row(
                    children: [
                      const CircleAvatar(
                        radius: 16,
                        backgroundColor: Color(0xFFD1FAE5),
                        child: Icon(Icons.wb_sunny_outlined,
                            size: 16, color: Color(0xFF059669)),
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Morning',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: Color(0xFF6B7280),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${_todayMorningLiters.toStringAsFixed(1)} L',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF111827),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // Evening Box
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                  ),
                  child: Row(
                    children: [
                      const CircleAvatar(
                        radius: 16,
                        backgroundColor: Color(0xFFE5E7EB),
                        child: Icon(Icons.nightlight_round_outlined,
                            size: 16, color: Color(0xFF4B5563)),
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Evening',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: Color(0xFF6B7280),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${_todayEveningLiters.toStringAsFixed(1)} L',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF111827),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── 2. Month To Date Dark Card ──────────────────────────
  Widget _buildMonthToDateCard() {
    final progress = (_mtdTotal / 9000.0).clamp(0.0, 1.0);
    final percentage = (progress * 100).toInt();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _primaryGreen,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'TOTAL MILK PRODUCTION',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: Colors.white70,
                  letterSpacing: 0.5,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFF86EFAC).withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF86EFAC).withValues(alpha: 0.4)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.water_drop, size: 12, color: Color(0xFF86EFAC)),
                    const SizedBox(width: 4),
                    Text(
                      '${_milkRecords.length} records',
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF86EFAC),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '${_allTimeTotal.toStringAsFixed(1)} L',
                style: const TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'Total Milk Produced',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF86EFAC),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Inner Sub-Row for Month To Date
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.calendar_month, size: 14, color: Color(0xFF86EFAC)),
                        const SizedBox(width: 6),
                        Text(
                          '$_mtdCardTitle: ${_mtdTotal.toStringAsFixed(1)} L',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '$percentage% of target',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 6,
                    backgroundColor: const Color(0xFF1C5237),
                    valueColor:
                        const AlwaysStoppedAnimation<Color>(Color(0xFF86EFAC)),
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Monthly Target: 9,000 L goal',
                  style: TextStyle(
                    fontSize: 10.5,
                    color: Colors.white60,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── 3. All-Time Total Card ──────────────────────────────
  Widget _buildAllTimeTotalCard() {
    final totalRecords = _milkRecords.length;
    final daysCount = _uniqueDatesCount();
    final avgPerDay =
        _allTimeTotal > 0 ? (_allTimeTotal / daysCount) : 0.0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E3A5F), Color(0xFF2D5A8E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E3A5F).withValues(alpha: 0.25),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'ALL-TIME MILK TOTAL',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: Colors.white70,
                  letterSpacing: 0.5,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$totalRecords records',
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '${_allTimeTotal.toStringAsFixed(1)} L',
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'Total Produced',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.white70,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.wb_sunny_outlined,
                  size: 14, color: Colors.white60),
              const SizedBox(width: 6),
              const Text('Avg/Day: ',
                  style: TextStyle(fontSize: 11.5, color: Colors.white60)),
              Text('${avgPerDay.toStringAsFixed(1)} L',
                  style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: Colors.white)),
              const SizedBox(width: 16),
              const Icon(Icons.calendar_today_rounded,
                  size: 14, color: Colors.white60),
              const SizedBox(width: 6),
              const Text('Days Logged: ',
                  style: TextStyle(fontSize: 11.5, color: Colors.white60)),
              Text('$daysCount',
                  style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: Colors.white)),
            ],
          ),
        ],
      ),
    );
  }

  // ── 4. Quality Metrics Card ─────────────────────────────
  Widget _buildQualityMetricsCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'MILK QUALITY & FAT METRICS',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFF4B5563),
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 14),
          _buildQualityMetricRow('🥛 Avg. Fat Content',
              _avgFat > 0 ? '${_avgFat.toStringAsFixed(1)}%' : '--'),
          const SizedBox(height: 12),
          _buildQualityMetricRow('🧪 Avg. SNF Level',
              _avgSnf > 0 ? '${_avgSnf.toStringAsFixed(1)}%' : '--'),
          const SizedBox(height: 12),
          _buildQualityMetricRow('🌡️ Chilled Storage Temp', '4.0°C'),
        ],
      ),
    );
  }

  Widget _buildQualityMetricRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Color(0xFF374151),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w900,
            color: Color(0xFF111827),
          ),
        ),
      ],
    );
  }

  // ── 5. Top Performers Card ──────────────────────────────
  Widget _buildTopPerformersCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB), width: 1),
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
          const Text(
            'Top Yielding Cattle',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: Color(0xFF111827),
            ),
          ),
          const SizedBox(height: 14),
          if (_topPerformers.isEmpty)
            Container(
              width: double.infinity,
              padding:
                  const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
              decoration: BoxDecoration(
                color: const Color(0xFFF9FAFB),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFF3F4F6)),
              ),
              child: const Text(
                'No milk entries recorded yet.\nAdd entries to rank top performers.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: Color(0xFF6B7280)),
              ),
            )
          else
            Column(
              children: List.generate(_topPerformers.length, (index) {
                final item = _topPerformers[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFF3F4F6)),
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Image.network(
                          item.imagePath,
                          height: 38,
                          width: 38,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const CircleAvatar(
                            radius: 19,
                            backgroundColor: _primaryGreen,
                            child: Icon(Icons.pets_rounded,
                                size: 20, color: Colors.white),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${item.name} (${item.tag})',
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF111827),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              item.avgYield,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: Color(0xFF6B7280),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (item.hasStar)
                        const Icon(Icons.star,
                            color: Color(0xFFF59E0B), size: 20),
                    ],
                  ),
                );
              }),
            ),
        ],
      ),
    );
  }

  // ── 6. Milk Entries List Section ────────────────────────
  Widget _buildMilkEntriesSection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Recent Milk Records',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF111827),
                ),
              ),
              Text(
                '${_filteredRecords.length} entries',
                style:
                    const TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Search Field
          Container(
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(10),
            ),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (val) {
                _searchQuery = val.trim();
                _applyFilter();
              },
              style: const TextStyle(fontSize: 13),
              decoration: const InputDecoration(
                hintText: 'Search by date, tag or notes...',
                hintStyle: TextStyle(fontSize: 12, color: Color(0xFF9CA3AF)),
                prefixIcon:
                    Icon(Icons.search, size: 18, color: Color(0xFF9CA3AF)),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),
          const SizedBox(height: 14),

          if (_isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: CircularProgressIndicator(color: _primaryGreen),
              ),
            )
          else if (_filteredRecords.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Column(
                  children: [
                    Icon(Icons.water_drop_outlined,
                        size: 38, color: Color(0xFF9CA3AF)),
                    SizedBox(height: 8),
                    Text(
                      'No milk entries recorded yet',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF4B5563),
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Tap "Add Milk Entry" below to record milk yield.',
                      style: TextStyle(
                          fontSize: 11.5, color: Color(0xFF6B7280)),
                    ),
                  ],
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _filteredRecords.length,
              separatorBuilder: (_, __) =>
                  const Divider(height: 16, color: Color(0xFFF3F4F6)),
              itemBuilder: (ctx, i) {
                final r = _filteredRecords[i] as Map<String, dynamic>;
                final id = r['id'] is int ? r['id'] as int : 0;
                final date = r['record_date']?.toString() ?? 'Recent';
                final tag = (r['animal']?['tag_number'] ??
                        r['animal_id']?.toString() ??
                        'Cattle')
                    .toString();
                final morning = r['morning_quantity']?.toString() ?? '0';
                final evening = r['evening_quantity']?.toString() ?? '0';
                final total = r['total_quantity']?.toString() ??
                    (double.parse(morning) + double.parse(evening))
                        .toStringAsFixed(1);
                final fat = r['fat_percentage']?.toString();

                return Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE0F2FE),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.water_drop,
                          size: 20, color: Color(0xFF0284C7)),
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
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF111827),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 1.5),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF3F4F6),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  date,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: Color(0xFF6B7280),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'AM: $morning L • PM: $evening L${fat != null ? " • Fat: $fat%" : ""}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFF6B7280),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '$total L',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: _primaryGreen,
                      ),
                    ),
                    PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert,
                          size: 18, color: Color(0xFF9E9E9E)),
                      onSelected: (val) {
                        if (val == 'edit') {
                          _openRegisterScreen(existingRecord: r);
                        } else if (val == 'delete' && id > 0) {
                          _deleteRecord(id);
                        }
                      },
                      itemBuilder: (_) => [
                        const PopupMenuItem(
                          value: 'edit',
                          child: Text('Edit'),
                        ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Text('Delete',
                              style: TextStyle(color: Color(0xFFDC2626))),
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
}
