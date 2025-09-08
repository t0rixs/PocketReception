import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:pocket_reception/user/home.dart';
import 'package:pocket_reception/provider.dart';
import 'package:provider/provider.dart';
import 'package:pocket_reception/library/collection.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pocket_reception/user/rent.dart';

// エントリーポイント
class EntryPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('バーコードスキャン')),
      backgroundColor: Colors.white,
      body: Center(
        child: GestureDetector(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const BookScanner()),
          ),
          child: const Text('スキャナを起動'),
        ),
      ),
    );
  }
}

// Google Books API連携
Future<Map<String, dynamic>?> fetchByIsbn(String rawIsbn) async {
  final isbn = rawIsbn.replaceAll(RegExp(r'\D'), '');
  final uri = Uri.https('www.googleapis.com', '/books/v1/volumes', {
    'q': 'isbn:$isbn',
    'maxResults': '1',
    'printType': 'books',
    'projection': 'lite',
  });

  final r = await http.get(uri);
  if (r.statusCode != 200) return null;

  final m = json.decode(r.body) as Map<String, dynamic>;
  final items = (m['items'] as List?)?.cast<Map<String, dynamic>>() ?? [];
  if (items.isEmpty) return null;

  final vi = (items.first['volumeInfo'] as Map).cast<String, dynamic>();

  // ISBN抽出
  String? isbn13, isbn10;
  for (final e in (vi['industryIdentifiers'] as List?)?.cast<Map>() ?? []) {
    final t = e['type'] as String?;
    final id = e['identifier'] as String?;
    if (t == 'ISBN_13') isbn13 = id;
    if (t == 'ISBN_10') isbn10 = id;
  }
  isbn13 ??= isbn;

  // サムネイル処理
  String thumb = (vi['imageLinks']?['smallThumbnail'] ??
      vi['imageLinks']?['thumbnail'] ??
      '') as String;
  if (thumb.startsWith('http://')) {
    thumb = thumb.replaceFirst('http://', 'https://');
  }

  return {
    'isbn13': isbn13,
    'isbn10': isbn10,
    'title': vi['title'] ?? '',
    'authors': List<String>.from(vi['authors'] ?? []),
    'publisher': vi['publisher'],
    'published_at': vi['publishedDate'],
    'thumbnail': thumb,
  };
}

// バーコードスキャナー
class BookScanner extends StatefulWidget {
  const BookScanner({super.key});
  @override
  State<BookScanner> createState() => _BookScannerState();
}

class _BookScannerState extends State<BookScanner> with WidgetsBindingObserver {
  MobileScannerController? _controller;
  static const double _cameraWidth = 300.0;
  static const double _cameraHeight = 200.0;
  static const double _scanWidth = 200.0;
  static const double _scanHeight = 80.0;
  bool _locked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      facing: CameraFacing.back,
      torchEnabled: false,
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed && mounted) {
      _controller?.start();
    } else {
      _controller?.stop();
    }
  }

  @override
  void deactivate() {
    _controller?.stop();
    super.deactivate();
  }

  @override
  void activate() {
    super.activate();
    if (mounted) _controller?.start();
  }

  Future<void> _handleBarcode(String rawCode) async {
    if (_locked) return;

    final digits = rawCode.replaceAll(RegExp(r'\D'), '');
    if (!(digits.startsWith('978') || digits.startsWith('979')) ||
        (digits.length != 13 && digits.length != 10)) return;

    setState(() => _locked = true);

    try {
      final info = await fetchByIsbn(digits);
      if (!context.mounted) return;

      if (info == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('該当データなし')),
        );
        return;
      }

      final books = context.read<BookProvider>().willRentBooks;
      if (!books.any((book) => book['isbn13'] == info['isbn13'])) {
        context.read<BookProvider>().addWillRentBooks([info]);
      }
    } catch (e) {
      debugPrint('スキャンエラー: $e');
    } finally {
      setState(() => _locked = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final books = context.watch<BookProvider>().willRentBooks;

    return Scaffold(
      appBar: AppBar(title: const Text('バーコードスキャン')),
      body: Stack(
        children: [
          Column(
            children: [
              // カメラビュー
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: SizedBox(
                    width: _cameraWidth,
                    height: _cameraHeight,
                    child: Stack(
                      children: [
                        SizedBox(
                          width: double.infinity,
                          height: double.infinity,
                          child: MobileScanner(
                            controller: _controller,
                            fit: BoxFit.cover,
                            onDetect: (capture) {
                              final barcode = capture.barcodes.firstOrNull;
                              if (barcode?.rawValue != null) {
                                _handleBarcode(barcode!.rawValue!);
                              }
                            },
                          ),
                        ),
                        IgnorePointer(
                          child: CustomPaint(
                            size: Size.infinite,
                            painter: _ScannerOverlay(_scanWidth, _scanHeight),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // 情報表示
              Text('${books.length}件の本が見つかりました'),

              // 本リスト
              Expanded(
                child: ListView.builder(
                  itemCount: books.length,
                  itemBuilder: (context, index) => bookItem(books[index]),
                ),
              ),
            ],
          ),

          // 登録ボタン
          Align(
            alignment: Alignment.bottomCenter,
            child: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const FinalEntryPage()),
              ),
              child: const Text('登録する'),
            ),
          ),
        ],
      ),
    );
  }
}

// スキャナーオーバーレイ
class _ScannerOverlay extends CustomPainter {
  final double scanWidth;
  final double scanHeight;

  _ScannerOverlay(this.scanWidth, this.scanHeight);

  @override
  void paint(Canvas canvas, Size size) {
    final scanRect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: scanWidth,
      height: scanHeight,
    );

    // 緑色の枠線
    canvas.drawRRect(
      RRect.fromRectAndRadius(scanRect, const Radius.circular(8)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = const Color(0xFF4CAF50),
    );

    // スキャンライン
    final margin = scanWidth * 0.05;
    canvas.drawLine(
      Offset(scanRect.left + margin, scanRect.center.dy),
      Offset(scanRect.right - margin, scanRect.center.dy),
      Paint()
        ..strokeWidth = 2
        ..color = const Color(0xFF4CAF50),
    );
  }

  @override
  bool shouldRepaint(_ScannerOverlay oldDelegate) =>
      oldDelegate.scanWidth != scanWidth ||
      oldDelegate.scanHeight != scanHeight;
}

// 最終登録画面
class FinalEntryPage extends StatefulWidget {
  const FinalEntryPage({super.key});
  @override
  State<FinalEntryPage> createState() => _FinalEntryPageState();
}

class _FinalEntryPageState extends State<FinalEntryPage> {
  bool _isLoading = false;

  Future<void> _registerBooks() async {
    setState(() => _isLoading = true);

    try {
      final books =
          Provider.of<BookProvider>(context, listen: false).willRentBooks;

      // 重複チェック
      final duplicates = await _checkDuplicates(books);

      if (duplicates.isNotEmpty) {
        setState(() => _isLoading = false);
        final shouldProceed = await _showDuplicateDialog(duplicates, books);
        if (shouldProceed != true) return;
        setState(() => _isLoading = true);
      }

      // 通常登録
      await _insertBooks(books);
      await _showCompletionDialog(books.length);
      _navigateToCollection();
    } catch (e) {
      debugPrint('登録エラー: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('登録エラー: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<List<Map<String, dynamic>>> _checkDuplicates(
      List<Map<String, dynamic>> books) async {
    final duplicates = <Map<String, dynamic>>[];

    for (final book in books) {
      try {
        final response = await Supabase.instance.client
            .from('book')
            .select()
            .or('isbn13.eq.${book['isbn13']},title.eq.${book['title']}');

        if (response.isNotEmpty) {
          duplicates.add({
            'new_book': book,
            'existing_records': response,
          });
        }
      } catch (e) {
        debugPrint('重複チェックエラー: $e');
      }
    }

    return duplicates;
  }

  Future<bool?> _showDuplicateDialog(List<Map<String, dynamic>> duplicates,
      List<Map<String, dynamic>> books) async {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('重複する本が見つかりました'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${duplicates.length}冊の本が既にデータベースに登録されています。'),
              const SizedBox(height: 16),
              ...duplicates.map((duplicate) {
                final book = duplicate['new_book'] as Map<String, dynamic>;
                final existing = duplicate['existing_records'] as List;

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('📚 ${book['title'] ?? '不明なタイトル'}',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      Text('ISBN: ${book['isbn13'] ?? 'なし'}'),
                      Text('既存レコード数: ${existing.length}件'),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('キャンセル', style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context, false);
              _replaceBooks(duplicates, books);
            },
            child:
                const Text('重複を更新して登録', style: TextStyle(color: Colors.orange)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context, false);
              final uniqueBooks = _filterUniqueBooks(books, duplicates);
              await _upsertAllBooks(uniqueBooks);
              await _showCompletionDialog(uniqueBooks.length);
              _navigateToCollection();
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4CAF50)),
            child:
                const Text('重複本を除外して登録', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> _filterUniqueBooks(
      List<Map<String, dynamic>> books, List<Map<String, dynamic>> duplicates) {
    return books.where((book) {
      return !duplicates.any((duplicate) =>
          (duplicate['new_book'] as Map<String, dynamic>)['isbn13'] ==
          book['isbn13']);
    }).toList();
  }

  Future<void> _replaceBooks(
    List<Map<String, dynamic>> duplicates,
    List<Map<String, dynamic>> books,
  ) async {
    setState(() => _isLoading = true);
    try {
      // 1) 既存IDを収集（nullセーフに）
      final ids = <dynamic>[];
      for (final d in duplicates) {
        final recs = (d['existing_records'] as List).cast<Map>();
        for (final rec in recs) {
          final id = rec['id'];
          if (id != null) {
            ids.add(id);
          }
        }
      }

      // 2) 既存レコードをまとめて更新（created_atを現在時刻に、is_brokeをfalse）
      if (ids.isNotEmpty) {
        await Supabase.instance.client.from('book').update({
          'is_broke': false,
          'created_at': DateTime.now().toIso8601String(),
        }).inFilter('id', ids);
      }

      // 3) 新規本があるなら upsert（isbn13 一意前提）
      final vi = (books.first['volumeInfo'] as Map).cast<String, dynamic>();
      if (books.isNotEmpty) {
        String thumb = proxiedUrl(vi['imageLinks']?['smallThumbnail'] ??
            vi['imageLinks']?['thumbnail'] ??
            '');

        final rows = books
            .map((b) => {
                  'isbn13': b['isbn13'],
                  'isbn10': b['isbn10'],
                  'title': b['title'],
                  'authors': (b['authors'] as List?)?.cast<String>(),
                  'publisher': b['publisher'],
                  'published_at': _formatDateForDb(b['published_at']),
                  'thumbnail': b['thumbnail'],
                  'is_broke': false,
                })
            .where((row) => row['isbn13'] != null) // isbn13がnullでないもののみ
            .toList();

        if (rows.isNotEmpty) {
          await Supabase.instance.client
              .from('book')
              .upsert(rows, onConflict: 'isbn13');
        }
      }

      await _showCompletionDialog(books.length);
      _navigateToCollection();
    } catch (e) {
      debugPrint('重複更新エラー: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('更新エラー: $e')),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _insertBooks(List<Map<String, dynamic>> books) async {
    for (final book in books) {
      final row = _formatBookForDb(book);

      final exists = await Supabase.instance.client
          .from('book')
          .select('*')
          .eq('isbn13', book['isbn13'])
          .maybeSingle();

      if (exists == null) {
        try {
          await Supabase.instance.client.from('book').insert(row);
        } catch (e) {
          debugPrint('挿入エラー: $e');
        }
      }
    }
  }

  Future<void> _upsertAllBooks(List<Map<String, dynamic>> books) async {
    for (final book in books) {
      final row = _formatBookForDb(book);
      await Supabase.instance.client.from('book').upsert(row);
    }
  }

  Map<String, dynamic> _formatBookForDb(Map<String, dynamic> book) {
    return {
      'isbn13': book['isbn13'] as String,
      'isbn10': book['isbn10'] as String?,
      'title': book['title'] as String?,
      'authors': (book['authors'] as List?)?.cast<String>(),
      'publisher': book['publisher'] as String?,
      'published_at': _formatDateForDb(book['published_at']),
      'thumbnail': book['thumbnail'] as String?,
    };
  }

  String? _formatDateForDb(dynamic dateValue) {
    if (dateValue == null) return null;

    final dateStr = dateValue.toString();
    if (dateStr.isEmpty) return null;

    // 既に適切な形式（YYYY-MM-DD）の場合はそのまま返す
    if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(dateStr)) {
      return dateStr;
    }

    // YYYY-MM形式の場合は01日を追加
    if (RegExp(r'^\d{4}-\d{2}$').hasMatch(dateStr)) {
      return '$dateStr-01';
    }

    // YYYY形式の場合は01月01日を追加
    if (RegExp(r'^\d{4}$').hasMatch(dateStr)) {
      return '$dateStr-01-01';
    }

    // その他の不正な形式の場合はnullを返す
    debugPrint('Invalid date format: $dateStr');
    return null;
  }

  Future<void> _showCompletionDialog(int count) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.check_circle, color: const Color(0xFF4CAF50), size: 28),
            const SizedBox(width: 8),
            const Text('登録完了'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${count}冊の本の登録が完了しました。',
                style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF4CAF50).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                    color: const Color(0xFF4CAF50).withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Icon(Icons.library_books,
                      color: const Color(0xFF4CAF50), size: 20),
                  const SizedBox(width: 8),
                  const Expanded(child: Text('蔵書一覧画面に移動します')),
                ],
              ),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF4CAF50),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: const Text('OK',
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _navigateToCollection() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const CollectionPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final books =
        Provider.of<BookProvider>(context, listen: false).willRentBooks;

    return Scaffold(
      appBar: AppBar(title: const Text('登録する')),
      body: Stack(
        children: [
          Column(
            children: [
              Text('${books.length}件の本が見つかりました'),
              Expanded(
                child: ListView.builder(
                  itemCount: books.length,
                  itemBuilder: (context, index) => bookItem(books[index]),
                ),
              ),
            ],
          ),
          if (_isLoading)
            Container(
              color: Colors.black54,
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('登録中...',
                        style: TextStyle(color: Colors.white, fontSize: 18)),
                  ],
                ),
              ),
            ),
          if (!_isLoading)
            Align(
              alignment: Alignment.bottomCenter,
              child: GestureDetector(
                onTap: _registerBooks,
                child: Container(
                  margin: const EdgeInsets.all(16),
                  padding:
                      const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
                  decoration: BoxDecoration(
                    color: const Color(0xFF4CAF50),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    '最終登録',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
