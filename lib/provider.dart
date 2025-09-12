import 'package:flutter/material.dart';

class UserProvider with ChangeNotifier {
  String _availableLibrary = '';
  String get availableLibrary => _availableLibrary;
  void setAvailableLibrary(String library) {
    _availableLibrary = library;
    notifyListeners();
  }
}

class BookProvider with ChangeNotifier {
  List<Map<String, dynamic>> _willRentBooks = [];
  List<Map<String, dynamic>> get willRentBooks => _willRentBooks;
  List<String> _nodata = [];
  List<String> get nodata => _nodata;
  Future<void> clearNodata() async {
    _nodata.clear();
    notifyListeners();
  }

  Future<void> setNodata(List<String> nodata) async {
    _nodata = nodata;
    notifyListeners();
  }

  void addWillRentBooks(List<Map<String, dynamic>> books) {
    _willRentBooks.addAll(books);
    notifyListeners();
  }

  void clearWillRentBooks() {
    _willRentBooks.clear();
    notifyListeners();
  }

  void removeWillRentBook(String isbn13) {
    _willRentBooks.removeWhere((book) => book['isbn13'] == isbn13);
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

class ReturnProvider with ChangeNotifier {
  Map<String, dynamic> _willReturnBook = {};
  Map<String, dynamic> get willReturnBook => _willReturnBook;
  int _process = 0;
  int get process => _process;
  String _title = '';
  String get title => _title;
  String _thumbnail = '';
  String get thumbnail => _thumbnail;
  DateTime? _dueAt;
  DateTime? get dueAt => _dueAt;
  int? _daysLeft;
  int? get daysLeft => _daysLeft;
  Future<void> setWillReturnBook(Map<String, dynamic> data, String title,
      String thumbnail, DateTime? dueAt, int? daysLeft) async {
    _title = title;
    _thumbnail = thumbnail;
    _dueAt = dueAt;
    _daysLeft = daysLeft;
    _willReturnBook = data;
    notifyListeners();
  }

  void clearWillReturnBook() {
    _willReturnBook.clear();
    notifyListeners();
  }

  Future<void> setProcess(int process) async {
    _process = process;
    notifyListeners();
  }

  void incrementProcess() {
    _process++;
    notifyListeners();
  }
}
