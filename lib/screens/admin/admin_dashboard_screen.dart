import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  bool _isLoading = true;
  Map<String, dynamic> _stats = {};
  List<Map<String, dynamic>> _dailyEvents = [];

  @override
  void initState() {
    super.initState();
    _fetchAnalytics();
  }

  Future<void> _fetchAnalytics() async {
    setState(() => _isLoading = true);
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('analytics_events')
          .orderBy('timestamp', descending: true)
          .limit(1000) // Limit for initial dashboard
          .get();

      _dailyEvents = snapshot.docs.map((doc) => doc.data()).toList();
      _calculateStats();
    } catch (e) {
      debugPrint('Error fetching analytics: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _calculateStats() {
    final now = DateTime.now();
    final todayStr = DateFormat('yyyy-MM-dd').format(now);
    
    // DAU (Unique users today)
    final todayOpens = _dailyEvents.where((e) => e['date'] == todayStr && e['eventName'] == 'app_open');
    final dau = todayOpens.map((e) => e['userId']).toSet().length;

    // Feature Usage Counts
    Map<String, int> featureCounts = {};
    for (var e in _dailyEvents.where((e) => e['eventName'] == 'feature_usage')) {
      final feature = e['parameters']?['feature'] ?? 'unknown';
      featureCounts[feature] = (featureCounts[feature] ?? 0) + 1;
    }

    // Conversion
    final paywallViews = _dailyEvents.where((e) => e['eventName'] == 'paywall_viewed').length;
    final purchases = _dailyEvents.where((e) => e['eventName'] == 'premium_purchase').length;
    final conversionRate = paywallViews > 0 ? (purchases / paywallViews) * 100 : 0.0;

    // Retention (Simplified mock based on events for demo)
    // Real logic would query users by createdAt
    
    setState(() {
      _stats = {
        'dau': dau,
        'featureCounts': featureCounts,
        'paywallViews': paywallViews,
        'purchases': purchases,
        'conversionRate': conversionRate.toStringAsFixed(1),
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F1A),
      appBar: AppBar(
        title: Text('Admin Insights', style: GoogleFonts.dmSerifDisplay(color: Colors.white)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _isLoading 
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFE8748A)))
          : RefreshIndicator(
              onRefresh: _fetchAnalytics,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildOverviewCards(),
                    const SizedBox(height: 32),
                    _buildConversionChart(),
                    const SizedBox(height: 32),
                    _buildFeatureUsageTable(),
                    const SizedBox(height: 32),
                    _buildRetentionChart(),
                    const SizedBox(height: 60),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildOverviewCards() {
    return Row(
      children: [
        Expanded(child: _buildStatCard('Today\'s DAU', _stats['dau'].toString(), Colors.blueAccent)),
        const SizedBox(width: 16),
        Expanded(child: _buildStatCard('Conversion', '${_stats['conversionRate']}%', Colors.greenAccent)),
      ],
    );
  }

  Widget _buildStatCard(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: GoogleFonts.plusJakartaSans(color: Colors.white70, fontSize: 13)),
          const SizedBox(height: 8),
          Text(value, style: GoogleFonts.plusJakartaSans(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildConversionChart() {
    final views = (_stats['paywallViews'] ?? 0).toDouble();
    final buys = (_stats['purchases'] ?? 0).toDouble();
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Purchase Funnel', style: GoogleFonts.dmSerifDisplay(color: Colors.white, fontSize: 20)),
        const SizedBox(height: 16),
        Container(
          height: 200,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.03),
            borderRadius: BorderRadius.circular(24),
          ),
          child: BarChart(
            BarChartData(
              alignment: BarChartAlignment.spaceAround,
              maxY: views > buys ? views + 1 : buys + 1,
              barGroups: [
                BarChartGroupData(x: 0, barRods: [BarChartRodData(toY: views, color: Colors.blueAccent.withValues(alpha: 0.7), width: 30)]),
                BarChartGroupData(x: 1, barRods: [BarChartRodData(toY: buys, color: const Color(0xFFE8748A), width: 30)]),
              ],
              titlesData: FlTitlesData(
                show: true,
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (value, meta) {
                      switch (value.toInt()) {
                        case 0: return const Text('Views', style: TextStyle(color: Colors.white54, fontSize: 10));
                        case 1: return const Text('Buys', style: TextStyle(color: Colors.white54, fontSize: 10));
                        default: return const Text('');
                      }
                    },
                  ),
                ),
                leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              gridData: const FlGridData(show: false),
              borderData: FlBorderData(show: false),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFeatureUsageTable() {
    final Map<String, int> features = _stats['featureCounts'] ?? {};
    final sortedEntries = features.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Top Features', style: GoogleFonts.dmSerifDisplay(color: Colors.white, fontSize: 20)),
        const SizedBox(height: 16),
        Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.03),
            borderRadius: BorderRadius.circular(24),
          ),
          child: ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: sortedEntries.length,
            separatorBuilder: (_, __) => Divider(color: Colors.white.withValues(alpha: 0.05)),
            itemBuilder: (context, index) {
              final entry = sortedEntries[index];
              return ListTile(
                title: Text(entry.key.replaceAll('_', ' ').toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 14)),
                trailing: Text(entry.value.toString(), style: const TextStyle(color: Color(0xFFE8748A), fontWeight: FontWeight.bold)),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildRetentionChart() {
    // Placeholder for trend chart
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('DAU Trend (Last 7 Days)', style: GoogleFonts.dmSerifDisplay(color: Colors.white, fontSize: 20)),
        const SizedBox(height: 16),
        Container(
          height: 180,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.03),
            borderRadius: BorderRadius.circular(24),
          ),
          child: LineChart(
            LineChartData(
              gridData: const FlGridData(show: false),
              titlesData: const FlTitlesData(show: false),
              borderData: FlBorderData(show: false),
              lineBarsData: [
                LineChartBarData(
                  spots: [
                    const FlSpot(0, 3),
                    const FlSpot(1, 4),
                    const FlSpot(2, 2.5),
                    const FlSpot(3, 5),
                    const FlSpot(4, 3.5),
                    const FlSpot(5, 4.5),
                    const FlSpot(6, 3), // Mock current
                  ],
                  isCurved: true,
                  color: const Color(0xFFE8748A),
                  barWidth: 4,
                  dotData: const FlDotData(show: true),
                  belowBarData: BarAreaData(
                    show: true,
                    color: const Color(0xFFE8748A).withValues(alpha: 0.1),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
