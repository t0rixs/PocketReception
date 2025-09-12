import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:pocket_reception/provider.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pocket_reception/utils.dart';
import 'package:go_router/go_router.dart';

// エントリーポイント
class EntryPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('バーコードスキャン')),
      backgroundColor: Colors.white,
      body: Center(
        child: GestureDetector(
          onTap: () => context.go('/lib/entry/scanner'),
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
  final ownerId = Supabase.instance.client.auth.currentUser?.id;

  return {
    'isbn13': isbn13,
    'isbn10': isbn10,
    'owner_id': ownerId,
    'title': vi['title'] ?? '',
    'authors': List<String>.from(vi['authors'] ?? []),
    'publisher': vi['publisher'],
    'published_at': vi['publishedDate'],
    'thumbnail': thumb,
  };
}

// バーコードスキャナー
class LibraryBookScanner extends StatefulWidget {
  const LibraryBookScanner({super.key});
  @override
  State<LibraryBookScanner> createState() => _LibraryBookScannerState();
}

class _LibraryBookScannerState extends State<LibraryBookScanner>
    with WidgetsBindingObserver {
  MobileScannerController? _controller;
  static const double _cameraWidth = 300.0;
  static const double _cameraHeight = 200.0;
  static const double _scanWidth = 200.0;
  static const double _scanHeight = 80.0;
  bool _locked = false;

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
                  itemBuilder: (context, index) =>
                      rentBookList(books[index], context),
                ),
              ),
            ],
          ),

          // 登録ボタン
          Align(
            alignment: Alignment.bottomCenter,
            child: TextButton(
              onPressed: () => context.go('/lib/entry/final-entry'),
              child: const Text('登録する'),
            ),
          ),
        ],
      ),
    );
  }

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
}

// 最終登録画面
class FinalEntryPage extends StatefulWidget {
  const FinalEntryPage({super.key});
  @override
  State<FinalEntryPage> createState() => _FinalEntryPageState();
}

class _FinalEntryPageState extends State<FinalEntryPage> {
  bool _isLoading = false;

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
                  itemBuilder: (context, index) =>
                      rentBookList(books[index], context),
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
                onTap: _entryBooks,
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

  Future<void> _entryBooks() async {
    setState(() => _isLoading = true);
    try {
      List<Map<String, dynamic>> books =
          Provider.of<BookProvider>(context, listen: false).willRentBooks;

      final nodata = Provider.of<BookProvider>(context, listen: false).nodata;
      await checkNodata(books, context);
      debugPrint('登録する本: ${books}');

      if (nodata.isNotEmpty) {
        books = await _showAdjustDialog(books) ?? [];
      }

      // 通常登録
      final booksForDb = books.map((book) => _formatBookForDb(book)).toList();
      debugPrint('登録する本: ${booksForDb}');

      await Supabase.instance.client.from('book').insert(booksForDb);
      await _showCompletionDialog(books.length);
      context.go('/lib');
    } catch (e) {
      debugPrint('登録エラー: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('登録エラー: $e')),
      );
    } finally {
      Provider.of<BookProvider>(context, listen: false).clearWillRentBooks();
      setState(() => _isLoading = false);
    }
  }

  Map<String, dynamic> _formatBookForDb(Map<String, dynamic> book) {
    final currentUser = Supabase.instance.client.auth.currentUser;
    return {
      'isbn13': book['isbn13'] as String,
      'isbn10': book['isbn10'] as String?,
      'title': book['title'] as String?,
      'authors': (book['authors'] as List?)?.cast<String>(),
      'publisher': book['publisher'] as String?,
      'thumbnail': book['thumbnail'] as String?,
      'owner_id': currentUser?.id,
    };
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
            onPressed: () => context.pop(),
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

  Future<List<Map<String, dynamic>>?> _showAdjustDialog(
      List<Map<String, dynamic>> books) async {
    return showDialog<List<Map<String, dynamic>>>(
        context: context,
        builder: (context) => AlertDialog(
              title: Text('一部データが欠損している本があります'),
              content: SizedBox(
                height: 200,
                child: ListView.builder(
                  itemBuilder: (context, index) =>
                      nodataBookList(books[index], context),
                  itemCount: books.length,
                ),
              ),
            ));
  }
}

Future<void> checkNodata(
    List<Map<String, dynamic>> books, BuildContext context) async {
  List<String> nodata =
      await Provider.of<BookProvider>(context, listen: false).nodata;
  for (final book in books) {
    if (book['title'] == null) {
      nodata.add(book['id']);
    } else if (book['authors'] == null) {
      nodata.add(book['id']);
    } else if (book['publisher'] == null) {
      nodata.add(book['id']);
    } else if (book['published_at'] == null) {
      nodata.add(book['id']);
    }
  }
  await Provider.of<BookProvider>(context, listen: false).setNodata(nodata);
}

Widget rentBookList(Map<String, dynamic> book, BuildContext context) {
  return Card(
    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    elevation: 2,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(color: const Color(0xFF4CAF50).withValues(alpha: 0.3)),
    ),
    child: SizedBox(
      height: 120,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.all(12),
            child: SizedBox(
              height: 96,
              child: Image.network(proxiedUrl(book['thumbnail']),
                  fit: BoxFit.cover),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        book['title'] ?? '',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        (book['authors'] as List?)?.join(', ') ?? '',
                        style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

Widget nodataBookList(Map<String, dynamic> book, BuildContext context) {
  final nodata = Provider.of<BookProvider>(context, listen: false).nodata;
  if (nodata.contains(book['id'])) {
    return const SizedBox.shrink();
  }
  return Consumer<BookProvider>(
    builder: (context, provider, child) => GestureDetector(
      onTap: () async {
        book = await _bookinfoChanger(book, context);
        nodata.remove(book['id']);
        await Provider.of<BookProvider>(context, listen: false)
            .setNodata(nodata);
      },
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side:
              BorderSide(color: const Color(0xFF4CAF50).withValues(alpha: 0.3)),
        ),
        child: SizedBox(
          height: 120,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.all(12),
                child: SizedBox(
                  height: 96,
                  child: Image.network(proxiedUrl(book['thumbnail']),
                      fit: BoxFit.cover),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            book['title'] ?? 'タイトル:未設定',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                          const SizedBox(height: 4),
                          if (book['authors'] != null)
                            Text(
                              ('著者:未設定'),
                              style: TextStyle(
                                  fontSize: 14, color: Colors.grey[600]),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          if (book['publisher'] != null)
                            Text(
                              ('出版社:未設定'),
                              style: TextStyle(
                                  fontSize: 14, color: Colors.grey[600]),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          if (book['published_at'] != null)
                            Text(
                              ('出版日:未設定'),
                              style: TextStyle(
                                  fontSize: 14, color: Colors.grey[600]),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Future<Map<String, dynamic>> _bookinfoChanger(
    Map<String, dynamic> book, BuildContext context) async {
  AlertDialog(
    title: Text('本の情報を変更します'),
    actions: [
      if (book['title'] != null)
        TextField(
          decoration: InputDecoration(hintText: 'タイトル'),
          onChanged: (value) {
            book['title'] = value;
          },
        ),
      if (book['authors'] != null)
        TextField(
          decoration: InputDecoration(
            hintText: '著者',
          ),
          onChanged: (value) {
            book['authors'] = value;
          },
        ),
      if (book['publisher'] != null)
        TextField(
          decoration: InputDecoration(
            hintText: '出版社',
          ),
          onChanged: (value) {
            book['publisher'] = value;
          },
        ),
      if (book['published_at'] != null)
        TextField(
          decoration: InputDecoration(
            hintText: '出版日',
          ),
          onChanged: (value) {
            book['published_at'] = value;
          },
        ),
    ],
  );
  return book;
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
