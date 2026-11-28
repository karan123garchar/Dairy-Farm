import 'package:flutter/material.dart';
import '../services/auth_service.dart';

class LaborReportScreen extends StatefulWidget {
  final Map<String, dynamic>? farm;

  const LaborReportScreen({super.key, this.farm});

  @override
  State<LaborReportScreen> createState() => _LaborReportScreenState();
}

class _LaborReportScreenState extends State<LaborReportScreen> {
  bool _isLoading = true;
  String? _error;
  Map<String, dynamic>? _reportData;

  late DateTime _fromDate;
  late DateTime _toDate;
  int _selectedFilterIndex = 0; // 0: This Month, 1: Last Month, 2: Last 30 Days, 3: Custom

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    // Default to This Month (e.g. 1st to last day of current month)
    _fromDate = DateTime(now.year, now.month, 1);
    _toDate = DateTime(now.year, now.month + 1, 0);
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

    final result = await AuthService.getLaborExpenseReport(
      from: _formatDate(_fromDate),
      to: _formatDate(_toDate),
      farmId: farmId,
    );

    if (!mounted) return;

    if (result['success'] == true && result['data'] != null) {
      setState(() {
        _reportData = result['data'] as Map<String, dynamic>;
        _isLoading = false;
      });
    } else {
      setState(() {
        _error = result['message'] ?? 'Failed to load labor expense report.';
        _isLoading = false;
      });
    }
  }

  void _applyQuickFilter(int index) {
    final now = DateTime.now();
    setState(() {
      _selectedFilterIndex = index;
      if (index == 0) {
        // This Month
        _fromDate = DateTime(now.year, now.month, 1);
        _toDate = DateTime(now.year, now.month + 1, 0);
      } else if (index == 1) {
        // Last Month
        _fromDate = DateTime(now.year, now.month - 1, 1);
        _toDate = DateTime(now.year, now.month, 0);
      } else if (index == 2) {
        // Last 30 Days
        _fromDate = now.subtract(const Duration(days: 29));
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
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: DateTimeRange(start: _fromDate, end: _toDate),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFFFFA726),
              onPrimary: Color(0xFF0F0F1A),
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
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Labor Expense Report',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              widget.farm != null
                  ? 'Farm: ${widget.farm!['name']}'
                  : 'All Farms Payroll & Wages',
              style: const TextStyle(color: Colors.white54, fontSize: 12),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_month_rounded,
                color: Color(0xFFFFA726)),
            tooltip: 'Select Custom Date Range',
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

          // Body Content
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: Color(0xFFFFA726)),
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
    final chips = ['This Month', 'Last Month', 'Last 30 Days', 'Custom Range'];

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
            selectedColor: const Color(0xFFFFA726),
            backgroundColor: const Color(0xFF1A1A2E),
            side: BorderSide(
              color: isSelected
                  ? const Color(0xFFFFA726)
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
                  color: Color(0xFFFFA726), size: 16),
              const SizedBox(width: 8),
              Text(
                '${_formatDate(_fromDate)}  ➜  ${_formatDate(_toDate)}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          InkWell(
            onTap: _pickCustomRange,
            child: const Text(
              'Change',
              style: TextStyle(
                color: Color(0xFFFFA726),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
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

    final totalExpense = double.tryParse(_reportData!['total_labor_expense']?.toString() ?? '0') ?? 0.0;
    final salaryExpense = double.tryParse(_reportData!['salary_expense']?.toString() ?? '0') ?? 0.0;
    final wageExpense = double.tryParse(_reportData!['attendance_wage_expense']?.toString() ?? '0') ?? 0.0;
    final advanceExpense = double.tryParse(_reportData!['advance_expense']?.toString() ?? '0') ?? 0.0;

    final salaryPct = totalExpense > 0 ? (salaryExpense / totalExpense) : 0.0;
    final wagePct = totalExpense > 0 ? (wageExpense / totalExpense) : 0.0;
    final advancePct = totalExpense > 0 ? (advanceExpense / totalExpense) : 0.0;

    return RefreshIndicator(
      onRefresh: _fetchReport,
      color: const Color(0xFFFFA726),
      backgroundColor: const Color(0xFF1A1A2E),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 40),
        children: [
          // Total Hero Card
          _buildHeroCard(totalExpense),
          const SizedBox(height: 18),

          // Proportional Visual Progress Bar
          _buildProportionalBar(salaryPct, wagePct, advancePct),
          const SizedBox(height: 22),

          // Section Header
          const Text(
            'Expense Breakdown',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),

          // 1. Salary Expense Card
          _buildExpenseCategoryCard(
            title: 'Monthly Salaries',
            subtitle: 'Direct monthly payroll disbursements',
            amount: salaryExpense,
            percentage: salaryPct * 100,
            color: const Color(0xFF43E97B),
            icon: Icons.payments_rounded,
          ),
          const SizedBox(height: 12),

          // 2. Attendance / Daily Wage Expense Card
          _buildExpenseCategoryCard(
            title: 'Daily Attendance Wages',
            subtitle: 'Wages paid for logged worker shifts',
            amount: wageExpense,
            percentage: wagePct * 100,
            color: const Color(0xFF00C6FF),
            icon: Icons.schedule_rounded,
          ),
          const SizedBox(height: 12),

          // 3. Advance Money Disbursed Card
          _buildExpenseCategoryCard(
            title: 'Advance Disbursements',
            subtitle: 'Cash advances issued to staff',
            amount: advanceExpense,
            percentage: advancePct * 100,
            color: const Color(0xFFFFA726),
            icon: Icons.account_balance_wallet_rounded,
          ),
          const SizedBox(height: 24),

          // Informational Note
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.03),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline_rounded,
                    color: Colors.white38, size: 18),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Total labor expenses combine disbursed salaries, logged daily wages, and issued worker advances for this period.',
                    style: TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroCard(double total) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFF9900), Color(0xFFFF5E62)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFF5E62).withValues(alpha: 0.28),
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
                'Total Labor Expense',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.receipt_long_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              const Text(
                '₹ ',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                total.toStringAsFixed(2),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 38,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Salaries + Daily Wages + Advances',
            style: TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildProportionalBar(double salaryPct, double wagePct, double advancePct) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            height: 10,
            child: Row(
              children: [
                if (salaryPct > 0)
                  Expanded(
                    flex: (salaryPct * 100).toInt().clamp(1, 100),
                    child: Container(color: const Color(0xFF43E97B)),
                  ),
                if (wagePct > 0)
                  Expanded(
                    flex: (wagePct * 100).toInt().clamp(1, 100),
                    child: Container(color: const Color(0xFF00C6FF)),
                  ),
                if (advancePct > 0)
                  Expanded(
                    flex: (advancePct * 100).toInt().clamp(1, 100),
                    child: Container(color: const Color(0xFFFFA726)),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _buildLegendItem('Salaries', const Color(0xFF43E97B), salaryPct),
            _buildLegendItem('Wages', const Color(0xFF00C6FF), wagePct),
            _buildLegendItem('Advances', const Color(0xFFFFA726), advancePct),
          ],
        ),
      ],
    );
  }

  Widget _buildLegendItem(String label, Color color, double pct) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          '$label (${(pct * 100).toStringAsFixed(0)}%)',
          style: const TextStyle(color: Colors.white54, fontSize: 11),
        ),
      ],
    );
  }

  Widget _buildExpenseCategoryCard({
    required String title,
    required String subtitle,
    required double amount,
    required double percentage,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A2E),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(color: Colors.white54, fontSize: 11),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '₹${amount.toStringAsFixed(2)}',
                style: TextStyle(
                  color: color,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${percentage.toStringAsFixed(1)}%',
                style: const TextStyle(
                  color: Colors.white38,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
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
                backgroundColor: const Color(0xFFFFA726),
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
