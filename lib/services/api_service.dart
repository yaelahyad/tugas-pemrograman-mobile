import 'dart:convert';
import 'dart:io' as io;

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static const String fileName = 'users.json';
  static const String webStorageKey = 'users_json';
  static const int nimUserId = 1692;

  static Future<String> getJsonFilePath() async {
    if (kIsWeb) {
      return 'Browser LocalStorage (Web Chrome)\nKey: "$webStorageKey"';
    }
    final directory = await getApplicationDocumentsDirectory();
    return '${directory.path}/$fileName';
  }

  static Future<io.File?> _getLocalFile() async {
    if (kIsWeb) return null;
    final directory = await getApplicationDocumentsDirectory();
    return io.File('${directory.path}/$fileName');
  }

  static Future<List<dynamic>> _readJsonData() async {
    final prefs = await SharedPreferences.getInstance();

    if (kIsWeb) {
      final cachedJson = prefs.getString(webStorageKey);
      if (cachedJson != null && cachedJson.isNotEmpty) {
        try {
          return jsonDecode(cachedJson) as List<dynamic>;
        } catch (_) {}
      }
      await prefs.setString(webStorageKey, jsonEncode(_defaultUsers));
      return List<dynamic>.from(_defaultUsers);
    }

    try {
      final file = await _getLocalFile();
      if (file != null && await file.exists()) {
        final contents = await file.readAsString();
        if (contents.trim().isNotEmpty) {
          return jsonDecode(contents) as List<dynamic>;
        }
      }

      if (file != null) {
        await file.writeAsString(
          const JsonEncoder.withIndent('  ').convert(_defaultUsers),
        );
      }
      return List<dynamic>.from(_defaultUsers);
    } catch (_) {
      final cachedJson = prefs.getString(webStorageKey);
      if (cachedJson != null && cachedJson.isNotEmpty) {
        return jsonDecode(cachedJson) as List<dynamic>;
      }
      return List<dynamic>.from(_defaultUsers);
    }
  }

  static Future<void> _writeJsonData(List<dynamic> users) async {
    final jsonString = const JsonEncoder.withIndent('  ').convert(users);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(webStorageKey, jsonString);

    if (!kIsWeb) {
      try {
        final file = await _getLocalFile();
        if (file != null) await file.writeAsString(jsonString);
      } catch (e) {
        debugPrint('Gagal menulis file lokal: $e');
      }
    }
  }

  static Future<List<dynamic>> getUsers() async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    return _readJsonData();
  }

  static Future<Map<String, dynamic>> getUser(int id) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final users = await _readJsonData();

    final user = users.firstWhere(
      (element) => element['id'] == id,
      orElse: () => null,
    );

    if (user != null) return Map<String, dynamic>.from(user);
    throw Exception('Data pengguna dengan ID $id tidak ditemukan');
  }

  static Future<Map<String, dynamic>> createUser(
    String name,
    String email,
  ) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final users = await _readJsonData();

    int newId = nimUserId;
    final existingIds = users
        .map<int>((u) => u['id'] is int
            ? u['id'] as int
            : int.tryParse(u['id'].toString()) ?? 0)
        .toList();

    while (existingIds.contains(newId)) {
      newId++;
    }

    final newUser = <String, dynamic>{
      'id': newId,
      'name': name,
      'email': email,
      'address': <String, dynamic>{'city': 'Indonesia'},
    };

    users.add(newUser);
    await _writeJsonData(users);
    return newUser;
  }

  static Future<Map<String, dynamic>> updateUser(
    int id,
    String name,
    String email,
  ) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final users = await _readJsonData();
    final index = users.indexWhere((element) => element['id'] == id);

    if (index == -1) {
      throw Exception('Gagal memperbarui pengguna: ID $id tidak ditemukan');
    }

    final existing = Map<String, dynamic>.from(users[index]);
    existing['name'] = name;
    existing['email'] = email;
    users[index] = existing;
    await _writeJsonData(users);
    return existing;
  }

  static Future<Map<String, dynamic>> patchUser(
    int id,
    String name,
  ) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final users = await _readJsonData();
    final index = users.indexWhere((element) => element['id'] == id);

    if (index == -1) {
      throw Exception('Gagal mengubah nama pengguna: ID $id tidak ditemukan');
    }

    final existing = Map<String, dynamic>.from(users[index]);
    final updatedName = name.endsWith('- Flutter Developer')
        ? name
        : '$name - Flutter Developer';
    existing['name'] = updatedName;
    users[index] = existing;
    await _writeJsonData(users);
    return existing;
  }

  static Future<bool> deleteUser(int id) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final users = await _readJsonData();
    final index = users.indexWhere((element) => element['id'] == id);

    if (index == -1) return false;

    users.removeAt(index);
    await _writeJsonData(users);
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

    await _writeJsonData(_defaultUsers);
  }

  static final List<Map<String, dynamic>> _defaultUsers = <Map<String, dynamic>>[
    {'id': 1, 'name': 'Leanne Graham', 'email': 'Sincere@april.biz', 'address': {'city': 'Gwenborough'}},
    {'id': 2, 'name': 'Ervin Howell', 'email': 'Shanna@melissa.tv', 'address': {'city': 'Wisokyburgh'}},
    {'id': 3, 'name': 'Clementine Bauch', 'email': 'Nathan@yesenia.net', 'address': {'city': 'McKenziehaven'}},
    {'id': 4, 'name': 'Patricia Lebsack', 'email': 'Julianne.OConner@kory.org', 'address': {'city': 'South Elvis'}},
    {'id': 5, 'name': 'Chelsey Dietrich', 'email': 'Lucio_Hettinger@annie.ca', 'address': {'city': 'Roscoeview'}},
    {'id': 6, 'name': 'Mrs. Dennis Schulist', 'email': 'Karley_Dach@jasper.info', 'address': {'city': 'South Christy'}},
    {'id': 7, 'name': 'Kurtis Weissnat', 'email': 'Telly.Hoeger@billy.biz', 'address': {'city': 'Howemouth'}},
    {'id': 8, 'name': 'Nicholas Runolfsdottir V', 'email': 'Sherwood@rosamond.me', 'address': {'city': 'Aliyaview'}},
    {'id': 9, 'name': 'Glenna Reichert', 'email': 'Chaim_McDermott@dana.io', 'address': {'city': 'Bartholomebury'}},
    {'id': 10, 'name': 'Clementina DuBuque', 'email': 'Rey.Padberg@karina.biz', 'address': {'city': 'Lebsackbury'}},
  ];
}