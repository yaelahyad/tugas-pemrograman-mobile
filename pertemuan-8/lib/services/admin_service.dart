import 'dart:convert';
import 'dart:io' as io;

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/admin.dart';

class AdminService {
  static const String fileName = 'admins.json';
  static const String webStorageKey = 'admins_json';
  static const int primaryAdminId = 985;

  static Future<io.File?> _getLocalFile() async {
    if (kIsWeb) return null;
    final directory = await getApplicationDocumentsDirectory();
    return io.File('${directory.path}/$fileName');
  }

  static Future<List<Map<String, dynamic>>> _readJsonData() async {
    final prefs = await SharedPreferences.getInstance();

    if (kIsWeb) {
      final cachedJson = prefs.getString(webStorageKey);
      if (cachedJson != null && cachedJson.isNotEmpty) {
        try {
          final list = jsonDecode(cachedJson) as List<dynamic>;
          return list
              .map((item) => Map<String, dynamic>.from(item as Map))
              .toList();
        } catch (_) {}
      }
      await prefs.setString(webStorageKey, jsonEncode(_defaultAdmins));
      return List<Map<String, dynamic>>.from(_defaultAdmins);
    }

    try {
      final file = await _getLocalFile();
      if (file != null && await file.exists()) {
        final contents = await file.readAsString();
        if (contents.trim().isNotEmpty) {
          final list = jsonDecode(contents) as List<dynamic>;
          return list
              .map((item) => Map<String, dynamic>.from(item as Map))
              .toList();
        }
      }

      if (file != null) {
        await file.writeAsString(
          const JsonEncoder.withIndent('  ').convert(_defaultAdmins),
        );
      }
      return List<Map<String, dynamic>>.from(_defaultAdmins);
    } catch (_) {
      final cachedJson = prefs.getString(webStorageKey);
      if (cachedJson != null && cachedJson.isNotEmpty) {
        final list = jsonDecode(cachedJson) as List<dynamic>;
        return list
            .map((item) => Map<String, dynamic>.from(item as Map))
            .toList();
      }
      return List<Map<String, dynamic>>.from(_defaultAdmins);
    }
  }

  static Future<void> _writeJsonData(
    List<Map<String, dynamic>> admins,
  ) async {
    final jsonString = const JsonEncoder.withIndent('  ').convert(admins);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(webStorageKey, jsonString);

    if (!kIsWeb) {
      try {
        final file = await _getLocalFile();
        if (file != null) await file.writeAsString(jsonString);
      } catch (e) {
        debugPrint('Gagal menulis file lokal admin: $e');
      }
    }
  }

  static Future<List<Admin>> getAdmins() async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final rawList = await _readJsonData();
    return rawList.map((json) => Admin.fromJson(json)).toList();
  }

  static Future<Admin> getAdmin(int id) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final rawList = await _readJsonData();

    final found = rawList.firstWhere(
      (element) => element['id'] == id,
      orElse: () => <String, dynamic>{},
    );

    if (found.isNotEmpty) return Admin.fromJson(found);
    throw Exception('Data Admin dengan ID $id tidak ditemukan');
  }

  static Future<bool> deleteAdmin(int id) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final rawList = await _readJsonData();
    final index = rawList.indexWhere((element) => element['id'] == id);

    if (index == -1) return false;

    rawList.removeAt(index);
    await _writeJsonData(rawList);
    return true;
  }

  static Future<void> resetToDefault() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(webStorageKey);

    if (!kIsWeb) {
      try {
        final file = await _getLocalFile();
        if (file != null && await file.exists()) await file.delete();
      } catch (_) {}
    }

    await _writeJsonData(_defaultAdmins);
  }

  static final List<Map<String, dynamic>> _defaultAdmins =
      <Map<String, dynamic>>[
    {
      'id': 985,
      'name': 'Ziyad Admin Utama',
      'email': 'ziyad.admin@finpay.id',
      'department': 'System Engineering',
    },
    {
      'id': 986,
      'name': 'Rina Kartika',
      'email': 'rina.ops@finpay.id',
      'department': 'IT Operations',
    },
    {
      'id': 987,
      'name': 'Budi Santoso',
      'email': 'budi.sec@finpay.id',
      'department': 'Cyber Security',
    },
  ];
}