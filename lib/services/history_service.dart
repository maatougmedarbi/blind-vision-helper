import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ScanRecord {
  final String denomination;
  final DateTime timestamp;
  final String imagePath;

  ScanRecord({
    required this.denomination,
    required this.timestamp,
    this.imagePath = '',
  });

  Map<String, dynamic> toJson() => {
    'denomination': denomination,
    'timestamp': timestamp.toIso8601String(),
    'imagePath': imagePath,
  };

  factory ScanRecord.fromJson(Map<String, dynamic> json) => ScanRecord(
    denomination: json['denomination'],
    timestamp: DateTime.parse(json['timestamp']),
    imagePath: json['imagePath'] ?? '',
  );
}

class HistoryService extends ChangeNotifier {
  final List<ScanRecord> _records = [];
  static const String _key = 'scan_history';

  List<ScanRecord> get records => List.unmodifiable(_records);

  HistoryService() {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw != null) {
      final list = jsonDecode(raw) as List;
      _records.clear();
      _records.addAll(list.map((e) => ScanRecord.fromJson(e)));
      notifyListeners();
    }
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode(_records.map((r) => r.toJson()).toList()),
    );
  }

  Future<void> addRecord(ScanRecord record) async {
    _records.insert(0, record);
    if (_records.length > 50) _records.removeLast();
    notifyListeners();
    await _save();
  }

  Future<void> removeRecord(int index) async {
    if (index >= 0 && index < _records.length) {
      _records.removeAt(index);
      notifyListeners();
      await _save();
    }
  }

  Future<void> clearAll() async {
    _records.clear();
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }

  ScanRecord? get lastRecord => _records.isNotEmpty ? _records.first : null;
}