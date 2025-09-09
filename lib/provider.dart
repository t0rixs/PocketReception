import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/scheduler.dart';

class UserProvider with ChangeNotifier {
  String _availableLibrary = '';
  String get availableLibrary => _availableLibrary;
  void setAvailableLibrary(String library) {
    if (library == _availableLibrary) return;
    _availableLibrary = library;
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

class BookTableProvider with ChangeNotifier {
  void _safeNotify() {
    final phase = SchedulerBinding.instance.schedulerPhase;
    // If we're in the middle of a frame build, defer the notification
    if (phase == SchedulerPhase.persistentCallbacks ||
        phase == SchedulerPhase.midFrameMicrotasks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!disposed) notifyListeners();
      });
    } else {
      if (!disposed) notifyListeners();
    }
  }

  bool disposed = false;
  @override
  void dispose() {
    disposed = true;
    super.dispose();
  }

  // state
  List<Map<String, dynamic>> _books = [];
  List<Map<String, dynamic>> _filtered = [];
  bool _loading = false;
  String? _error;
  bool _hasLoadedOnce = false;

  // filters
  String _query = '';
  String? _publisher;
  String? _status; // '正常' / '破損' / null
  String _sortBy = 'created_at';
  bool _asc = false;

  // getters
  List<Map<String, dynamic>> get books => _books;
  List<Map<String, dynamic>> get filteredBooks => _filtered;
  bool get isLoading => _loading;
  String? get error => _error;
  String? get selectedPublisher => _publisher;
  String? get selectedStatus => _status;
  String get sortBy => _sortBy;
  bool get sortAscending => _asc;
  bool get hasLoadedOnce => _hasLoadedOnce;
  void setHasLoadedOnce(bool hasLoadedOnce) {
    _hasLoadedOnce = hasLoadedOnce;
    _safeNotify();
  }

  List<String> get publishers {
    final s = <String>{};
    for (final b in _books) {
      final p = b['publisher'] as String?;
      if (p != null && p.isNotEmpty) s.add(p);
    }
    final l = s.toList()..sort();
    return l;
  }

  // public APIs ---------------------------------------------------------------

  void setSearch(String q) {
    _query = q;
    _applyFilters();
  }

  void setPublisher(String? p) {
    _publisher = p;
    _applyFilters();
  }

  void setStatus(String? s) {
    _status = s;
    _applyFilters();
  }

  void setSort(String field) {
    if (_sortBy == field) {
      _asc = !_asc;
    } else {
      _sortBy = field;
      _asc = true;
    }
    _applyFilters();
  }

  // internal ------------------------------------------------------------------
  void _applyFilters() {
    _filtered = _books.where((b) {
      // query
      if (_query.isNotEmpty) {
        final q = _query.toLowerCase();
        final title = (b['title'] as String? ?? '').toLowerCase();
        final authors =
            ((b['authors'] as List?)?.join(', ') ?? '').toLowerCase();
        final isbn = (b['isbn13'] as String? ?? '').toLowerCase();
        if (!(title.contains(q) || authors.contains(q) || isbn.contains(q))) {
          return false;
        }
      }
      // publisher
      if (_publisher != null && b['publisher'] != _publisher) return false;

      // status
      if (_status != null) {
        final broke = b['is_broke'] == true;
        if (_status == '正常' && broke) return false;
        if (_status == '破損' && !broke) return false;
      }
      return true;
    }).toList();

    _filtered.sort((a, b) {
      final av = a[_sortBy];
      final bv = b[_sortBy];
      int cmp;
      if (av == null && bv == null)
        cmp = 0;
      else if (av == null)
        cmp = -1;
      else if (bv == null)
        cmp = 1;
      else if (av is String && bv is String)
        cmp = av.compareTo(bv);
      else if (av is List && bv is List)
        cmp = av.join(', ').compareTo(bv.join(', '));
      else
        cmp = av.toString().compareTo(bv.toString());
      return _asc ? cmp : -cmp;
    });
    _safeNotify();
  }

  void setSortBy(String sortBy) {
    _sortBy = sortBy;
    _safeNotify();
  }

  void setSortAscending(bool sortAscending) {
    _asc = sortAscending;
    _safeNotify();
  }

  String? get publisher => _publisher;
  void setSelectedPublisher(String publisher) {
    _publisher = publisher;
    _safeNotify();
  }

  String _searchQuery = '';
  String? get searchQuery => _searchQuery;
  void onSearchChanged(String query) {
    _searchQuery = query;
    _safeNotify();
  }

  String? get status => _status;
  void setSelectedStatus(String status) {
    _status = status;
    _safeNotify();
  }

  void onPublisherChanged(String? publisher) {
    _publisher = publisher;
    _safeNotify();
  }

  void onStatusChanged(String? status) {
    _status = status;
    _safeNotify();
  }

  void applyFilters() {
    _applyFilters();
  }

  void loadBooks() {
    _loadBooks();
  }

  Future<void> _loadBooks() async {
    _loading = true;
    _error = null;
    _safeNotify();
    try {
      final uid = Supabase.instance.client.auth.currentUser?.id;
      if (uid == null) throw Exception('not signed in');

      final rows = await Supabase.instance.client
          .from('book')
          .select('*')
          .eq('owner_id', uid)
          .order('created_at', ascending: false);

      _books = List<Map<String, dynamic>>.from(rows as List);
      _applyFilters();
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      _safeNotify();
    }
  }

  void init() {
    _loadBooks();
  }
}
