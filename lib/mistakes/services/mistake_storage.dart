import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/mistake_item.dart';

class MistakeStorage {
  const MistakeStorage();

  static const storageKey = 'mistake_notebook_items_v1';

  Future<List<MistakeItem>> loadItems() async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList(storageKey) ?? const [];
    final loaded =
        rawList
            .map((item) => jsonDecode(item) as Map<String, dynamic>)
            .map(MistakeItem.fromJson)
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return loaded;
  }

  Future<void> saveItems(List<MistakeItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = items.map((item) => jsonEncode(item.toJson())).toList();
    await prefs.setStringList(storageKey, rawList);
  }
}
