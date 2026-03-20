// lib/main.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const ScamAlertApp());
}

class ScamAlertApp extends StatelessWidget {
  const ScamAlertApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Scam Alert',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.red.shade700,
          brightness: Brightness.light,
        ),
        cardTheme: CardThemeData(
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        ),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
          filled: true,
        ),
        chipTheme: ChipThemeData(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
        ),
      ),
      home: const ScamAlertHome(),
    );
  }
}

class ScamReport {
  final String number;
  final String type;
  final String? note;
  final DateTime date;

  ScamReport({
    required this.number,
    required this.type,
    this.note,
    DateTime? date,
  }) : date = date ?? DateTime.now();

  Map<String, dynamic> toMap() => {
    'number': number,
    'type': type,
    'note': note,
    'date': date.toIso8601String(),
  };

  factory ScamReport.fromMap(Map<String, dynamic> map) {
    return ScamReport(
      number: map['number'] as String,
      type: map['type'] as String,
      note: map['note'] as String?,
      date: DateTime.parse(map['date'] as String),
    );
  }
}

class ScamAlertHome extends StatefulWidget {
  const ScamAlertHome({super.key});

  @override
  State<ScamAlertHome> createState() => _ScamAlertHomeState();
}

class _ScamAlertHomeState extends State<ScamAlertHome> with SingleTickerProviderStateMixin {
  final _numberController = TextEditingController();
  final _noteController = TextEditingController();
  String? _currentNumber;
  List<ScamReport> _reports = [];
  List<String> _searchHistory = [];
  bool _isChecking = false;
  double _animationValue = 0.0;
  late AnimationController _animController;

  static const scamTypes = [
    'Fraud',
    'Spam',
    'Phishing',
    'Robocall',
    'Impersonation',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
  }

  @override
  void dispose() {
    _numberController.dispose();
    _noteController.dispose();
    _animController.dispose();
    super.dispose();
  }

  int getReportCount(String number) {
    return _reports.where((r) => r.number == number).length;
  }

  String? getMostCommonType() {
    if (_reports.isEmpty) return null;
    final counts = <String, int>{};
    for (final r in _reports) {
      counts[r.type] = (counts[r.type] ?? 0) + 1;
    }
    return counts.entries.reduce((a, b) => a.value > b.value ? a : b).key;
  }

  int getTotalReports() => _reports.length;

  void _checkNumber() async {
    final number = _numberController.text.trim();
    if (number.isEmpty) return;

    setState(() {
      _isChecking = true;
      _currentNumber = number;
      _animationValue = 0;
    });

    // Fake network delay
    await Future.delayed(const Duration(milliseconds: 600));

    // Add to history (most recent first)
    if (number.isNotEmpty && !_searchHistory.contains(number)) {
      setState(() {
        _searchHistory.insert(0, number);
        if (_searchHistory.length > 5) _searchHistory.removeLast();
      });
    }

    setState(() => _isChecking = false);

    // Trigger star animation
    _animController.forward(from: 0);
  }

  void _reportNumber() async {
    final number = _currentNumber ?? _numberController.text.trim();
    if (number.isEmpty) return;

    String? selectedType;

    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Report Scam'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Number: $number'),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(
                  labelText: 'Scam Type',
                  border: OutlineInputBorder(),
                ),
                items: scamTypes
                    .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                    .toList(),
                onChanged: (v) => selectedType = v,
                validator: (v) => v == null ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _noteController,
                decoration: const InputDecoration(
                  labelText: 'Note (optional)',
                  border: OutlineInputBorder(),
                ),
                maxLines: 2,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (selectedType != null) {
                  setState(() {
                    _reports.add(ScamReport(
                      number: number,
                      type: selectedType!,
                      note: _noteController.text.trim().isEmpty
                          ? null
                          : _noteController.text.trim(),
                    ));
                  });
                  _noteController.clear();
                  Navigator.pop(context);
                  HapticFeedback.mediumImpact();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Thank you for reporting $number')),
                  );
                }
              },
              child: const Text('Report'),
            ),
          ],
        );
      },
    );
  }

  int _getStarCount(int count) {
    if (count <= 2) return 1;
    if (count <= 5) return 2;
    if (count <= 10) return 3;
    if (count <= 20) return 4;
    return 5;
  }

  Widget _buildStars(int count) {
    final starCount = _getStarCount(count);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        return ScaleTransition(
          scale: Tween<double>(begin: 0.4, end: 1.0).animate(
            CurvedAnimation(
              parent: _animController,
              curve: Interval(i * 0.15, 0.4 + i * 0.15, curve: Curves.elasticOut),
            ),
          ),
          child: Icon(
            i < starCount ? Icons.star_rounded : Icons.star_border_rounded,
            color: i < starCount ? Colors.amber : Colors.grey.shade300,
            size: 36,
          ),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final count = _currentNumber != null ? getReportCount(_currentNumber!) : 0;
    final isScam = count > 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Scam Alert'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 16, 24, 8),
              child: Text(
                'Check if a number is reported as scam',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
                textAlign: TextAlign.center,
              ),
            ),

            // Input + history chips
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _numberController,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      labelText: 'Phone number',
                      prefixIcon: const Icon(Icons.phone),
                      suffixIcon: _isChecking
                          ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        ),
                      )
                          : null,
                    ),
                    onSubmitted: (_) => _checkNumber(),
                  ),
                  if (_searchHistory.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _searchHistory.map((num) {
                        return ActionChip(
                          label: Text(num),
                          avatar: const Icon(Icons.history, size: 18),
                          onPressed: () {
                            _numberController.text = num;
                            _checkNumber();
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Check button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: FilledButton.icon(
                icon: const Icon(Icons.search),
                label: const Text('Check Number', style: TextStyle(fontSize: 16)),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: _isChecking ? null : _checkNumber,
              ),
            ),

            const SizedBox(height: 24),

            // Result Card
            if (_currentNumber != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Card(
                  color: isScam ? Colors.red.shade50 : Colors.green.shade50,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Icon(
                          isScam ? Icons.dangerous_rounded : Icons.verified_rounded,
                          size: 64,
                          color: isScam ? Colors.red.shade700 : Colors.green.shade700,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          isScam ? 'Scam Detected' : 'Looks Safe',
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: isScam ? Colors.red.shade800 : Colors.green.shade800,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          isScam
                              ? '$count ${count == 1 ? "report" : "reports"}'
                              : 'No reports found',
                          style: const TextStyle(fontSize: 18),
                        ),
                        if (isScam) ...[
                          const SizedBox(height: 16),
                          _buildStars(count),
                        ],
                        if (!isScam) ...[
                          const SizedBox(height: 16),
                          Text(
                            'Always stay cautious – absence of reports doesn’t guarantee safety.',
                            style: TextStyle(color: Colors.grey.shade700),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),

            if (_currentNumber != null && count > 0) ...[
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.flag),
                  label: const Text('Report this number'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: BorderSide(color: Colors.red.shade400),
                    foregroundColor: Colors.red.shade700,
                  ),
                  onPressed: _reportNumber,
                ),
              ),
            ],

            const SizedBox(height: 32),

            // Statistics
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Statistics', style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 16),
                      _StatRow('Total reported numbers', _reports.map((r) => r.number).toSet().length.toString()),
                      _StatRow('Total reports', getTotalReports().toString()),
                      _StatRow('Most common type', getMostCommonType() ?? '—'),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Recent reports
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Recent Reports',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            if (_reports.isEmpty)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text('No reports yet')),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                itemCount: _reports.length,
                itemBuilder: (context, index) {
                  final report = _reports[index];
                  final count = getReportCount(report.number);
                  final color = count > 10
                      ? Colors.red
                      : count > 3
                      ? Colors.orange
                      : Colors.amber;

                  return Card(
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: color.withOpacity(0.15),
                        foregroundColor: color,
                        child: const Icon(Icons.warning_amber_rounded),
                      ),
                      title: Text(
                        report.number,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text('${report.type} • ${count}x reported'),
                      trailing: Text(
                        '${report.date.day}/${report.date.month}/${report.date.year}',
                        style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  final String label;
  final String value;

  const _StatRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 15)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}