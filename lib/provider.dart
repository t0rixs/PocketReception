import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class UserProvider with ChangeNotifier {
  SupabaseClient _client = Supabase.instance.client;
  SupabaseClient get client => _client;

  void setClient(SupabaseClient client) {
    _client = client;
    notifyListeners();
  }
}

class BookProvider with ChangeNotifier {
  List<Map<String, dynamic>> _willRentBooks = [];
  List<Map<String, dynamic>> get willRentBooks => _willRentBooks;
  void addWillRentBooks(List<Map<String, dynamic>> books) {
    _willRentBooks.addAll(books);
    notifyListeners();
  }

  void clearWillRentBooks() {
    _willRentBooks.clear();
    notifyListeners();
  }
}

class ExistedBookProvider with ChangeNotifier {
  List<Map<String, dynamic>> _existBooks = [];
  List<Map<String, dynamic>> get existBooks => _existBooks;
  void addExistBooks(List<Map<String, dynamic>> books) {
    _existBooks.addAll(books);
    notifyListeners();
  }

  void clearExistBooks() {
    _existBooks.clear();
    notifyListeners();
  }
}
