import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:pocket_reception/user/home.dart';
import 'package:pocket_reception/provider.dart';
import 'package:provider/provider.dart';

class RentScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('バーコードスキャン')),
      bottomNavigationBar: bottomBar(context, 1),
      backgroundColor: Colors.white,
      body: Center(
        child: GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const BookScanner()),
            );
          },
          child: const Text('スキャナを起動'),
        ),
      ),
    );
  }
}

String proxiedUrl(String original) {
  final base = "https://ifxkwijtqmkgcsxvgxqv.functions.supabase.co/books-proxy";
  return "$base?url=${Uri.encodeComponent(original.replaceFirst('http://', 'https://'))}";
}

class BookScanner extends StatefulWidget {
  const BookScanner({super.key});
  @override
  State<BookScanner> createState() => _BookScannerState();
}

Future<Map<String, dynamic>?> fetchByIsbn(String rawIsbn) async {
  final isbn = rawIsbn.replaceAll(RegExp(r'\D'), '');
  final uri = Uri.https('www.googleapis.com', '/books/v1/volumes', {
    'q': 'isbn:$isbn',
    'maxResults': '1',
    'printType': 'books',
    'projection': 'lite',
    // 'key': 'YOUR_API_KEY', // 匿名試験なら外す
  });

  final r = await http.get(uri);
  if (r.statusCode != 200) {
    debugPrint('BooksAPI error: ${r.statusCode} ${r.body}');
    return null;
  }

  final m = json.decode(r.body) as Map<String, dynamic>;
  final items = (m['items'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
  if (items.isEmpty) return null;

  final item = items.first;
  final vi = (item['volumeInfo'] as Map).cast<String, dynamic>();

  String? isbn13, isbn10;
  for (final e
      in (vi['industryIdentifiers'] as List?)?.cast<Map>() ?? const []) {
    final t = e['type'] as String?;
    final id = e['identifier'] as String?;
    if (t == 'ISBN_13') isbn13 = id;
    if (t == 'ISBN_10') isbn10 = id;
  }
  isbn13 ??= isbn; // フォールバック

  String thumb =
      (vi['imageLinks']?['smallThumbnail'] ??
              vi['imageLinks']?['thumbnail'] ??
              '')
          as String;
  if (thumb.startsWith('http://'))
    thumb = thumb.replaceFirst('http://', 'https://');

  return {
    'isbn13': isbn13,
    'isbn10': isbn10,
    'title': vi['title'] ?? '',
    'authors': List<String>.from(vi['authors'] ?? const []),
    'publisher': vi['publisher'],
    'publishedDate': vi['publishedDate'],
    'thumbnail': thumb,
    'infoLink': vi['infoLink'],
    'previewLink': vi['previewLink'],
    'googleId': item['id'],
    'selfLink': item['selfLink'],
    'volumeInfo': vi, // 生データも保持したい場合
  };
}

class _BookScannerState extends State<BookScanner> with WidgetsBindingObserver {
  MobileScannerController? _controller;
  final double _cameraWidth = 300.0;
  final double _cameraHeight = 200.0;
  final double _scanWidth = 200.0;
  final double _scanHeight = 80.0;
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
    switch (state) {
      case AppLifecycleState.resumed:
        // アプリがフォーカスを取得したときにカメラを開始
        if (mounted) {
          _controller?.start();
        }
        break;
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
        // アプリがフォーカスを失ったときにカメラを停止
        _controller?.stop();
        break;
      case AppLifecycleState.hidden:
        break;
    }
  }

  @override
  void deactivate() {
    // 画面から離れる時にカメラを停止
    _controller?.stop();
    super.deactivate();
  }

  @override
  void activate() {
    // 画面に戻った時にカメラを再開
    super.activate();
    if (mounted) {
      _controller?.start();
    }
  }

  @override
  Widget build(BuildContext context) {
    // カメラビューの中央に照準を配置
    final centerX = _cameraWidth / 2;
    final centerY = _cameraHeight / 2;
    final books = context.watch<BookProvider>().willRentBooks;
    final roi = Rect.fromCenter(
      center: Offset(centerX, centerY),
      width: _scanWidth,
      height: _scanHeight,
    );
    return Scaffold(
      bottomNavigationBar: bottomBar(context, 1),
      appBar: AppBar(title: const Text('バーコードスキャン')),
      body: Stack(
        children: [
          Column(
            children: [
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: SizedBox(
                    width: _cameraWidth,
                    height: _cameraHeight,
                    child: Stack(
                      children: [
                        // カメラビューを全画面表示
                        SizedBox(
                          width: double.infinity,
                          height: double.infinity,
                          child: MobileScanner(
                            controller: _controller,
                            fit: BoxFit.cover,
                            onDetect: (capture) async {
                              if (_locked) return;

                              final barcode = capture.barcodes.firstOrNull;
                              final raw = barcode?.rawValue;
                              if (raw == null) return;

                              // ISBNのみを拾う（EAN-13=書籍は多くが978/979で始まる）
                              final digits = raw.replaceAll(RegExp(r'\D'), '');
                              if (!(digits.startsWith('978') ||
                                      digits.startsWith('979')) ||
                                  (digits.length != 13 && digits.length != 10))
                                return;
                              try {
                                final Map<String, dynamic>? info =
                                    await fetchByIsbn(digits);
                                setState(() {
                                  _locked = true;
                                });
                                if (!context.mounted) {
                                  _locked = false;
                                  return;
                                }
                                if (info == null) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('該当データなし')),
                                  );
                                  _locked = false;
                                  return;
                                }
                                if (!books.any(
                                  (element) =>
                                      element['isbn13'] == info['isbn13'],
                                )) {
                                  setState(() {
                                    context
                                        .read<BookProvider>()
                                        .addWillRentBooks([info]);
                                  });
                                } else {
                                  debugPrint('isbn13: ${info['isbn13']}');
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('既に登録されています')),
                                  );
                                }
                              } catch (e) {
                                debugPrint('error: $e');
                                _locked = false;
                              } finally {
                                _locked = false;
                              }
                            },
                          ),
                        ),

                        IgnorePointer(
                          child: CustomPaint(
                            size: Size.infinite,
                            painter: _CutoutPainter(
                              roi,
                              _scanWidth,
                              _scanHeight,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Text('${books.length}件の本が見つかりました'),
              Text("Debug: ${_locked}"),
              Expanded(
                child: ListView.builder(
                  itemBuilder: (context, index) {
                    final book = books[index];
                    return bookItem(book);
                  },
                  itemCount: books.length,
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const FinalRentScreen(),
                  ),
                );
              },
              child: const Text('借りる'),
            ),
          ),
        ],
      ),
    );
  }
}

class _CutoutPainter extends CustomPainter {
  _CutoutPainter(this.roi, this.scanWidth, this.scanHeight);
  final Rect roi;
  final double scanWidth;
  final double scanHeight;
  @override
  void paint(Canvas c, Size s) {
    // カメラビューの中央に照準を配置（渡された値を使用）
    final centerX = s.width / 2;
    final centerY = s.height / 2;
    final scanRect = Rect.fromCenter(
      center: Offset(centerX, centerY),
      width: scanWidth,
      height: scanHeight,
    );

    // 緑色の照準枠線
    c.drawRRect(
      RRect.fromRectAndRadius(scanRect, const Radius.circular(8)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = const Color(0xFF4CAF50),
    );

    // 中央のスキャンライン（バーコードスキャナ風）
    final scanLinePaint =
        Paint()
          ..strokeWidth = 2
          ..color = const Color(0xFF4CAF50);
    final margin = scanWidth * 0.05; // スキャン幅の5%のマージン
    c.drawLine(
      Offset(scanRect.left + margin, scanRect.center.dy),
      Offset(scanRect.right - margin, scanRect.center.dy),
      scanLinePaint,
    );
  }

  @override
  bool shouldRepaint(_CutoutPainter old) =>
      old.roi != roi ||
      old.scanWidth != scanWidth ||
      old.scanHeight != scanHeight;
}

class FinalRentScreen extends StatelessWidget {
  const FinalRentScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final bookProvider = Provider.of<BookProvider>(context, listen: false);
    final books = bookProvider.willRentBooks;
    return Scaffold(
      appBar: AppBar(title: Text('借りる')),
      body: Stack(
        children: [
          Column(
            children: [
              Text('${books.length}件の本が見つかりました'),

              Expanded(
                child: ListView.builder(
                  itemBuilder: (context, index) {
                    final book = books[index];
                    return bookItem(book);
                  },
                  itemCount: books.length,
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: TextButton(onPressed: () {}, child: const Text('借りる')),
          ),
        ],
      ),
    );
  }
}
