import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const PracticeLogApp());

class PracticeLogApp extends StatelessWidget {
  const PracticeLogApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Practice Log',
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF375E4C)),
      useMaterial3: true,
    ),
    home: const PracticeLogPage(),
  );
}

class PracticeEntry {
  const PracticeEntry({
    required this.minutes,
    required this.activity,
    required this.createdAt,
  });

  final int minutes;
  final String activity;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
    'minutes': minutes,
    'activity': activity,
    'createdAt': createdAt.toIso8601String(),
  };

  factory PracticeEntry.fromJson(Map<String, dynamic> json) => PracticeEntry(
    minutes: json['minutes'] as int,
    activity: json['activity'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
  );
}

class PracticeLogPage extends StatefulWidget {
  const PracticeLogPage({super.key});

  @override
  State<PracticeLogPage> createState() => _PracticeLogPageState();
}

class _PracticeLogPageState extends State<PracticeLogPage> {
  static const _storageKey = 'practice_entries';
  final _formKey = GlobalKey<FormState>();
  final _minutesController = TextEditingController();
  final _activityController = TextEditingController();
  List<PracticeEntry> _entries = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadEntries();
  }

  @override
  void dispose() {
    _minutesController.dispose();
    _activityController.dispose();
    super.dispose();
  }

  Future<void> _loadEntries() async {
    final preferences = await SharedPreferences.getInstance();
    final saved = preferences.getStringList(_storageKey) ?? [];
    final entries = <PracticeEntry>[];
    for (final item in saved) {
      try {
        entries.add(
          PracticeEntry.fromJson(jsonDecode(item) as Map<String, dynamic>),
        );
      } catch (_) {
        // Skip malformed saved data so a bad record cannot block the app.
      }
    }
    if (mounted) {
      setState(() {
        _entries = entries..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        _isLoading = false;
      });
    }
  }

  Future<void> _saveEntries() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setStringList(
      _storageKey,
      _entries.map((entry) => jsonEncode(entry.toJson())).toList(),
    );
  }

  Future<void> _addEntry() async {
    if (!_formKey.currentState!.validate()) return;
    final entry = PracticeEntry(
      minutes: int.parse(_minutesController.text.trim()),
      activity: _activityController.text.trim(),
      createdAt: DateTime.now(),
    );
    setState(() => _entries = [entry, ..._entries]);
    _minutesController.clear();
    _activityController.clear();
    await _saveEntries();
  }

  Future<void> _removeEntry(PracticeEntry entry) async {
    setState(() => _entries = _entries.where((item) => item != entry).toList());
    await _saveEntries();
  }

  String _formattedDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Practice Log')),
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Log a session',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            Form(
              key: _formKey,
              child: Column(
                children: [
                  TextFormField(
                    controller: _minutesController,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Minutes practiced',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      final minutes = int.tryParse(value?.trim() ?? '');
                      if (minutes == null || minutes <= 0) {
                        return 'Enter a whole number greater than 0.';
                      }
                      if (minutes > 1440) {
                        return 'Enter 1,440 minutes or fewer.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _activityController,
                    textCapitalization: TextCapitalization.sentences,
                    onFieldSubmitted: (_) => _addEntry(),
                    decoration: const InputDecoration(
                      labelText: 'What did you practice?',
                      hintText: 'e.g. scales, chorus, or sight-reading',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Describe what you practiced.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _addEntry,
                      icon: const Icon(Icons.add),
                      label: const Text('Add practice session'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            Text(
              'Recent sessions',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Expanded(child: _buildEntries()),
          ],
        ),
      ),
    ),
  );

  Widget _buildEntries() {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_entries.isEmpty) {
      return const Center(
        child: Text('No sessions yet. Your next practice starts here.'),
      );
    }
    return ListView.separated(
      itemCount: _entries.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final entry = _entries[index];
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(vertical: 4),
          title: Text(entry.activity),
          subtitle: Text(_formattedDate(entry.createdAt)),
          leading: CircleAvatar(child: Text('${entry.minutes}m')),
          trailing: IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Delete session',
            onPressed: () => _removeEntry(entry),
          ),
        );
      },
    );
  }
}
