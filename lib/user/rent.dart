import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:pocket_reception/provider.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pocket_reception/utils.dart';
import 'package:go_router/go_router.dart';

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
            context.go('/user/rent/scanner');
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

Future<Map<String, dynamic>?> serchBook(String rawIsbn, String libId) async {
  final supabase = Supabase.instance.client;
  final response = await supabase
      .from('book')
      .select()
      .eq('isbn13', rawIsbn)
      .eq('owner_id', libId);
  return response.firstOrNull;
}

class _BookScannerState extends State<BookScanner>
    with RouteAware, WidgetsBindingObserver {
  MobileScannerController? _controller;
  final double _cameraWidth = 300.0;
  final double _cameraHeight = 200.0;
  final double _scanWidth = 200.0;
  final double _scanHeight = 80.0;
  bool _locked = false;

  @override
  void initState() {
    super.initState();
    _controller = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      facing: CameraFacing.back,
      torchEnabled: false,
    );
  }

  @override
  void dispose() {
    routeObserver.unsubscribe(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  void didPopNext() {
    debugPrint("ReturnScreen: didPopNext → データ再読込します");
    setState(() {
      Provider.of<BookProvider>(context, listen: false).clearWillRentBooks();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    routeObserver.subscribe(this, ModalRoute.of(context)!);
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
                                final libId = Provider.of<UserProvider>(context,
                                        listen: false)
                                    .availableLibrary;
                                final Map<String, dynamic>? info =
                                    await serchBook(digits, libId);
                                setState(() {
                                  _locked = true;
                                });
                                if (!context.mounted) {
                                  _locked = false;
                                  return;
                                }
                                if (info == null) {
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
                    return rentBookListWithCancel(book, context);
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
                context.go('/user/rent/final-rent');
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
    final scanLinePaint = Paint()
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
    final List<Map<String, dynamic>> errorbooks = [];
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
                    return rentBookListWithCancel(book, context);
                  },
                  itemCount: books.length,
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: TextButton(
                onPressed: () async {
                  final List<Map<String, dynamic>> registbooks = [];
                  for (int i = 0; i < books.length; i++) {
                    debugPrint('books[$i]: ${books[i]}');
                    final badbooks = await Supabase.instance.client
                        .from('rent')
                        .select('id')
                        .eq('book_id', books[i]['id'])
                        .eq('is_checked', false);
                    if (badbooks.isNotEmpty) {
                      debugPrint('errorbooks: ${books[i]}');
                      errorbooks.add(books[i]);
                      continue;
                    }
                    registbooks.add({
                      'book_id': books[i]['id'],
                      'user_id': Supabase.instance.client.auth.currentUser?.id,
                      //あとで調整可能にします
                      'due_at': DateTime.now()
                          .add(Duration(days: 14))
                          .toIso8601String(),
                    });
                  }
                  await rentBooks(registbooks, errorbooks, context);
                },
                child: const Text('借りる')),
          ),
        ],
      ),
    );
  }

  Future<void> rentBooks(List<Map<String, dynamic>> registbooks,
      List<Map<String, dynamic>> errorbooks, BuildContext context) async {
    final supabase = Supabase.instance.client;

    try {
      await supabase.from('rent').insert(registbooks);
      completionDialog(context, registbooks.length, errorbooks).then((value) {
        context.go('/user');
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('借りるエラー: ${e.toString()}')),
      );
    }
  }

  Future<void> completionDialog(BuildContext context, int count,
      List<Map<String, dynamic>> errorbooks) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.check_circle, color: const Color(0xFF4CAF50), size: 28),
            const SizedBox(width: 8),
            const Text('借りる完了'),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${count}冊の本の借りるが完了しました。',
                  style: const TextStyle(fontSize: 16)),
              Text('${errorbooks.length}冊の本の借りるが失敗しました。',
                  style: const TextStyle(fontSize: 16)),
              if (errorbooks.isNotEmpty) ...[
                const SizedBox(height: 16),
                SizedBox(
                  height: 200,
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemBuilder: (context, index) {
                      final book = errorbooks[index];
                      return _errorBookList(book);
                    },
                    itemCount: errorbooks.length,
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Provider.of<BookProvider>(context, listen: false)
                  .clearWillRentBooks();
              context.pop();
            },
            child: const Text('OK', style: TextStyle(color: Colors.grey)),
          ),
        ],
      ),
    );
  }

  Widget _errorBookList(Map<String, dynamic> book) {
    return Card(
      child: Row(
        children: [
          Text(book['title']),
        ],
      ),
    );
  }
}
