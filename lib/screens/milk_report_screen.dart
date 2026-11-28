import 'package:flutter/material.dart';
import '../services/auth_service.dart';

class MilkReportScreen extends StatefulWidget {
  final Map<String, dynamic>? farm;
  final Map<String, dynamic>? animal;

  const MilkReportScreen({super.key, this.farm, this.animal});

  @override
  State<MilkReportScreen> createState() => _MilkReportScreenState();
}

class _MilkReportScreenState extends State<MilkReportScreen> {
  bool _isLoading = true;
  String? _error;
  Map<String, dynamic>? _reportData;

  late DateTime _fromDate;
  late DateTime _toDate;

  int _selectedFilterIndex = 1; // 0: Today, 1: Last 7 Days, 2: This Month, 3: Custom

  @override
  void initState() {
    super.initState();
    // Default to Last 7 days
    final now = DateTime.now();
    _toDate = now;
    _fromDate = now.subtract(const Duration(days: 6));
    _fetchReport();
  }

  String _formatDate(DateTime dt) {
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }

  Future<void> _fetchReport() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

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

    final result = await AuthService.getMilkReport(
      from: _formatDate(_fromDate),
      to: _formatDate(_toDate),
      farmId: farmId,
      animalId: animalId,
    );

    if (!mounted) return;

    if (result['success'] == true && result['data'] != null) {
      setState(() {
        _reportData = result['data'] as Map<String, dynamic>;
        _isLoading = false;
      });
    } else {
      setState(() {
        _error = result['message'] ?? 'Failed to load milk report.';
        _isLoading = false;
      });
    }
  }

  void _applyQuickFilter(int index) {
    final now = DateTime.now();
    setState(() {
      _selectedFilterIndex = index;
      if (index == 0) {
        // Today
        _fromDate = now;
        _toDate = now;
      } else if (index == 1) {
        // Last 7 days
        _fromDate = now.subtract(const Duration(days: 6));
        _toDate = now;
      } else if (index == 2) {
        // This Month
        _fromDate = DateTime(now.year, now.month, 1);
        _toDate = now;
      }
    });

    if (index != 3) {
      _fetchReport();
    } else {
      _pickCustomRange();
    }
  }

  Future<void> _pickCustomRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      initialDateRange: DateTimeRange(start: _fromDate, end: _toDate),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFF00C6FF),
              onPrimary: Colors.white,
              surface: Color(0xFF1A1A2E),
              onSurface: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _fromDate = picked.start;
        _toDate = picked.end;
        _selectedFilterIndex = 3;
      });
      _fetchReport();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F1A),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Milk Analytics Report',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              'API: /api/reports/milk',
              style: TextStyle(color: Color(0xFF00C6FF), fontSize: 11),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_month_rounded,
                color: Color(0xFF00C6FF)),
            tooltip: 'Custom Date Range',
            onPressed: _pickCustomRange,
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white70),
            onPressed: _fetchReport,
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter Chips
          _buildFilterChips(),

          // Date Range Banner
          _buildDateRangeBanner(),

          // Report Body
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: Color(0xFF00C6FF)),
                  )
                : _error != null
                    ? _buildErrorView()
                    : _buildReportContent(),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips() {
    final chips = ['Today', 'Last 7 Days', 'This Month', 'Custom Range'];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      height: 52,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: chips.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final isSelected = _selectedFilterIndex == i;
          return ChoiceChip(
            label: Text(chips[i]),
            selected: isSelected,
            onSelected: (_) => _applyQuickFilter(i),
            labelStyle: TextStyle(
              color: isSelected ? const Color(0xFF0F0F1A) : Colors.white70,
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            ),
            selectedColor: const Color(0xFF00C6FF),
            backgroundColor: const Color(0xFF1A1A2E),
            side: BorderSide(
              color: isSelected
                  ? const Color(0xFF00C6FF)
                  : Colors.white.withValues(alpha: 0.1),
            ),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          );
        },
      ),
    );
  }

  Widget _buildDateRangeBanner() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A2E),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              const Icon(Icons.date_range_rounded,
                  color: Color(0xFF00C6FF), size: 16),
              const SizedBox(width: 8),
              Text(
                '${_formatDate(_fromDate)}  ➜  ${_formatDate(_toDate)}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
          if (_reportData != null)
            Text(
              '${_reportData!['total_records'] ?? 0} Records',
              style: const TextStyle(
                color: Color(0xFF00C6FF),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildReportContent() {
    if (_reportData == null) {
      return const Center(
        child: Text('No data found.', style: TextStyle(color: Colors.white54)),
      );
    }

    final totalMilk = double.tryParse(_reportData!['total_milk']?.toString() ?? '0') ?? 0.0;
    final morningMilk = double.tryParse(_reportData!['morning_milk']?.toString() ?? '0') ?? 0.0;
    final eveningMilk = double.tryParse(_reportData!['evening_milk']?.toString() ?? '0') ?? 0.0;
    final avgPerRecord = double.tryParse(_reportData!['average_per_record']?.toString() ?? '0') ?? 0.0;
    final totalRecords = _reportData!['total_records'] ?? 0;
    final records = (_reportData!['records'] as List?) ?? [];

    return RefreshIndicator(
      onRefresh: _fetchReport,
      color: const Color(0xFF00C6FF),
      backgroundColor: const Color(0xFF1A1A2E),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 40),
        children: [
          // Primary Summary Hero Card
          _buildHeroCard(totalMilk, avgPerRecord, totalRecords),
          const SizedBox(height: 16),

          // Morning vs Evening Breakdown
          Row(
            children: [
              Expanded(
                child: _buildMetricMiniCard(
                  title: 'Morning Total',
                  value: '${morningMilk.toStringAsFixed(1)} L',
                  icon: Icons.wb_sunny_rounded,
                  color: const Color(0xFFFFA726),
                  subtitle: totalMilk > 0
                      ? '${((morningMilk / totalMilk) * 100).toStringAsFixed(0)}% of total'
                      : '-',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildMetricMiniCard(
                  title: 'Evening Total',
                  value: '${eveningMilk.toStringAsFixed(1)} L',
                  icon: Icons.nights_stay_rounded,
                  color: const Color(0xFF7E57C2),
                  subtitle: totalMilk > 0
                      ? '${((eveningMilk / totalMilk) * 100).toStringAsFixed(0)}% of total'
                      : '-',
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Detailed Production Logs Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Production Entries',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '${records.length} items',
                style: const TextStyle(color: Colors.white38, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Records List
          if (records.isEmpty)
            _buildEmptyRecords()
          else
            ...records.map((r) => _buildRecordItem(r as Map<String, dynamic>)),
        ],
      ),
    );
  }

  Widget _buildHeroCard(double totalMilk, double avgPerRecord, dynamic totalRecords) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0072FF), Color(0xFF00C6FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF00C6FF).withValues(alpha: 0.28),
            blurRadius: 20,
            offset: const Offset(0, 10),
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
                'Total Production Volume',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.assessment_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                totalMilk.toStringAsFixed(1),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 38,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(width: 6),
              const Text(
                'Liters',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(color: Colors.white24, height: 1),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.analytics_rounded,
                      color: Colors.white70, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    'Avg/Entry: ${avgPerRecord.toStringAsFixed(2)} L',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  const Icon(Icons.format_list_numbered_rounded,
                      color: Colors.white70, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    'Records: $totalRecords',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricMiniCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A2E),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 16),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(color: Colors.white38, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _buildRecordItem(Map<String, dynamic> r) {
    final animal = r['animal'] as Map<String, dynamic>?;
    final tag = animal?['tag_number'] ?? 'ID #${r['animal_id'] ?? r['id']}';
    final name = animal?['name'] ?? '';
    final breed = animal?['notes'] ?? '';
    final date = r['record_date'] ?? '';

    final morning = r['morning_quantity'] ?? '0.00';
    final evening = r['evening_quantity'] ?? '0.00';
    final total = r['total_quantity'] ?? '0.00';
    final fat = r['fat_percentage'];
    final snf = r['snf_percentage'];
    final notes = r['notes'];

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A2E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF00C6FF).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.pets_rounded,
                        color: Color(0xFF00C6FF), size: 16),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$tag ${name.isNotEmpty ? '($name)' : ''}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        breed.isNotEmpty ? '$date • $breed' : date,
                        style: const TextStyle(
                            color: Colors.white54, fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF00C6FF).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$total L',
                  style: const TextStyle(
                    color: Color(0xFF00C6FF),
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                'Morning: $morning L  •  Evening: $evening L',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
              const Spacer(),
              if (fat != null)
                Text(
                  'Fat: $fat%',
                  style: const TextStyle(
                      color: Color(0xFF00C6FF),
                      fontSize: 11,
                      fontWeight: FontWeight.w600),
                ),
              if (fat != null && snf != null)
                const Text(' • ', style: TextStyle(color: Colors.white38)),
              if (snf != null)
                Text(
                  'SNF: $snf%',
                  style: const TextStyle(
                      color: Color(0xFF00E676),
                      fontSize: 11,
                      fontWeight: FontWeight.w600),
                ),
            ],
          ),
          if (notes != null && notes.toString().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              notes.toString(),
              style: const TextStyle(
                color: Colors.white38,
                fontSize: 11,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyRecords() {
    return Container(
      padding: const EdgeInsets.all(28),
      alignment: Alignment.center,
      child: const Column(
        children: [
          Icon(Icons.inbox_rounded, color: Colors.white24, size: 40),
          SizedBox(height: 10),
          Text(
            'No records in this date range',
            style: TextStyle(color: Colors.white54, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline_rounded,
                color: Color(0xFFFC8181), size: 48),
            const SizedBox(height: 16),
            Text(
              _error ?? 'An error occurred',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 14),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _fetchReport,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00C6FF),
                foregroundColor: const Color(0xFF0F0F1A),
              ),
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }
}
