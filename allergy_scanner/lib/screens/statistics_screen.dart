import 'package:flutter/material.dart';
import '../services/storage_service.dart';
import 'package:fl_chart/fl_chart.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  late Map<String, dynamic> _stats = {};
  late List<Map<String, dynamic>> _recentScans = [];
  int _selectedTimeRange = 30;

  @override
  void initState() {
    super.initState();
    _calculateStats();
  }

  void _calculateStats() {
    final history = StorageService.getHistory();
    final cutoffDate = DateTime.now().subtract(Duration(days: _selectedTimeRange));
    
    final filteredHistory = history.where((s) {
      final date = DateTime.parse(s['timestamp']);
      return date.isAfter(cutoffDate);
    }).toList();
    
    int total = filteredHistory.length;
    int safe = filteredHistory.where((s) => s['isSafe'] == true).length;
    int unsafe = filteredHistory.where((s) => s['isSafe'] == false).length;
    
    final Map<String, int> scansByDay = {};
    final Map<String, int> safeByDay = {};
    
    for (final scan in filteredHistory) {
      final date = DateTime.parse(scan['timestamp']);
      final dayKey = '${date.day}/${date.month}';
      
      scansByDay[dayKey] = (scansByDay[dayKey] ?? 0) + 1;
      if (scan['isSafe'] == true) {
        safeByDay[dayKey] = (safeByDay[dayKey] ?? 0) + 1;
      }
    }
    
    final allergenCount = <String, int>{};
    for (final scan in filteredHistory) {
      final allergens = scan['allergens'] as List? ?? [];
      for (final allergen in allergens) {
        allergenCount[allergen] = (allergenCount[allergen] ?? 0) + 1;
      }
    }
    
    final topAllergens = allergenCount.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    
    final brandCount = <String, int>{};
    for (final scan in filteredHistory) {
      final brand = scan['brands'] ?? 'Sin marca';
      brandCount[brand] = (brandCount[brand] ?? 0) + 1;
    }
    
    final topBrands = brandCount.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    
    _recentScans = filteredHistory.reversed.take(5).toList();
    
    setState(() {
      _stats = {
        'total': total,
        'safe': safe,
        'unsafe': unsafe,
        'safePercentage': total > 0 ? (safe / total * 100).round() : 0,
        'unsafePercentage': total > 0 ? (unsafe / total * 100).round() : 0,
        'topAllergens': topAllergens.take(5).toList(),
        'topBrands': topBrands.take(3).toList(),
        'scansByDay': scansByDay,
        'safeByDay': safeByDay,
        'daysWithScans': scansByDay.length,
        'avgPerDay': total > 0 && scansByDay.isNotEmpty ? (total / scansByDay.length).toStringAsFixed(1) : '0',
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Estadísticas'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          PopupMenuButton<int>(
            icon: const Icon(Icons.date_range),
            onSelected: (value) {
              setState(() {
                _selectedTimeRange = value;
                _calculateStats();
              });
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 7, child: Text('Últimos 7 días')),
              const PopupMenuItem(value: 30, child: Text('Últimos 30 días')),
              const PopupMenuItem(value: 90, child: Text('Últimos 90 días')),
              const PopupMenuItem(value: 365, child: Text('Último año')),
            ],
          ),
        ],
      ),
      body: _stats.isEmpty || _stats['total'] == 0
          ? _buildEmptyState()
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSummaryCards(),
                  const SizedBox(height: 24),
                  _buildProgressChart(),
                  const SizedBox(height: 24),
                  _buildTimeStats(),
                  const SizedBox(height: 24),
                  _buildTopAllergens(),
                  const SizedBox(height: 24),
                  _buildTopBrands(),
                  const SizedBox(height: 24),
                  _buildRecentScans(),
                ],
              ),
            ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.analytics, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'No hay datos para mostrar',
            style: TextStyle(fontSize: 18, color: Colors.grey[600]),
          ),
          const SizedBox(height: 8),
          Text(
            'Escanea productos para ver estadísticas',
            style: TextStyle(color: Colors.grey[500]),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Volver'),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCards() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      childAspectRatio: 1.5,
      crossAxisSpacing: 8,
      mainAxisSpacing: 8,
      children: [
        _buildStatCard(
          'Total',
          '${_stats['total']}',
          Icons.inventory,
          Colors.blue,
          'productos escaneados',
        ),
        _buildStatCard(
          'Seguros',
          '${_stats['safe']}',
          Icons.check_circle,
          Colors.green,
          '${_stats['safePercentage']}% del total',
        ),
        _buildStatCard(
          'Con alérgenos',
          '${_stats['unsafe']}',
          Icons.warning,
          Colors.red,
          '${_stats['unsafePercentage']}% del total',
        ),
        _buildStatCard(
          'Promedio',
          _stats['avgPerDay'],
          Icons.calendar_today,
          Colors.purple,
          'por día',
        ),
      ],
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color, String subtitle) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 30),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
            Text(
              subtitle,
              style: TextStyle(fontSize: 10, color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressChart() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Proporción de escaneos',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Container(
              height: 200,
              padding: const EdgeInsets.all(8),
              child: PieChart(
                PieChartData(
                  sections: [
                    PieChartSectionData(
                      value: _stats['safe'].toDouble(),
                      title: '${_stats['safePercentage']}%',
                      color: Colors.green,
                      radius: 80,
                      titleStyle: const TextStyle(color: Colors.white),
                    ),
                    PieChartSectionData(
                      value: _stats['unsafe'].toDouble(),
                      title: '${_stats['unsafePercentage']}%',
                      color: Colors.red,
                      radius: 80,
                      titleStyle: const TextStyle(color: Colors.white),
                    ),
                  ],
                  sectionsSpace: 2,
                  centerSpaceRadius: 40,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildLegendItem(Colors.green, 'Seguros: ${_stats['safe']}'),
                _buildLegendItem(Colors.red, 'Con alérgenos: ${_stats['unsafe']}'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendItem(Color color, String text) {
    return Row(
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 4),
        Text(text),
      ],
    );
  }

  Widget _buildTimeStats() {
    final scansByDay = _stats['scansByDay'] as Map? ?? {};
    
    if (scansByDay.isEmpty) {
      return const SizedBox();
    }

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Actividad por día',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 150,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: scansByDay.values.isNotEmpty
                      ? (scansByDay.values.reduce((a, b) => a > b ? a : b) + 1).toDouble()
                      : 10,
                  barGroups: scansByDay.entries.map((entry) {
                    final index = scansByDay.keys.toList().indexOf(entry.key);
                    return BarChartGroupData(
                      x: index,
                      barRods: [
                        BarChartRodData(
                          toY: entry.value.toDouble(),
                          color: Colors.blue,
                          width: 16,
                        ),
                      ],
                    );
                  }).toList(),
                  titlesData: FlTitlesData(
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          final keys = scansByDay.keys.toList();
                          if (value.toInt() >= 0 && value.toInt() < keys.length) {
                            return Text(
                              keys[value.toInt()],
                              style: const TextStyle(fontSize: 10),
                            );
                          }
                          return const Text('');
                        },
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(showTitles: true, reservedSize: 30),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopAllergens() {
    final topAllergens = _stats['topAllergens'] as List;
    
    if (topAllergens.isEmpty) return const SizedBox();

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Alérgenos más frecuentes',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ...topAllergens.map((entry) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  SizedBox(
                    width: 100,
                    child: Text(entry.key),
                  ),
                  Expanded(
                    child: LinearProgressIndicator(
                      value: entry.value / _stats['total'],
                      backgroundColor: Colors.grey[300],
                      valueColor: AlwaysStoppedAnimation<Color>(
                        _getAllergenColor(entry.key),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text('${entry.value}'),
                ],
              ),
            )),
          ],
        ),
      ),
    );
  }

  Color _getAllergenColor(String allergen) {
    if (allergen.contains('Gluten')) return Colors.brown;
    if (allergen.contains('Lactosa')) return Colors.blue;
    if (allergen.contains('Huevo')) return Colors.yellow.shade700;
    if (allergen.contains('Cacahuete')) return Colors.orange;
    return Colors.purple;
  }

  Widget _buildTopBrands() {
    final topBrands = _stats['topBrands'] as List;
    
    if (topBrands.isEmpty) return const SizedBox();

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Marcas más escaneadas',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ...topBrands.map((entry) => ListTile(
              leading: const Icon(Icons.business),
              title: Text(entry.key),
              trailing: Text('${entry.value} veces'),
              dense: true,
            )),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentScans() {
    if (_recentScans.isEmpty) return const SizedBox();

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Últimos escaneos',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            ..._recentScans.map((scan) => ListTile(
              leading: Icon(
                scan['isSafe'] ? Icons.check_circle : Icons.warning,
                color: scan['isSafe'] ? Colors.green : Colors.red,
              ),
              title: Text(scan['productName'] ?? 'Producto'),
              subtitle: Text(scan['barcode'] ?? ''),
              dense: true,
            )),
          ],
        ),
      ),
    );
  }
}