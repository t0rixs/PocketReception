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
    final library = Supabase.instance.client
        .from('lib_data')
        .select('user_name')
        .eq('user_id',
            Provider.of<UserProvider>(context, listen: false).availableLibrary)
        .maybeSingle;

    return Scaffold(
      appBar: AppBar(title: const Text('バーコードスキャン')),
      bottomNavigationBar: bottomBar(context, 1),
      backgroundColor: Colors.white,
      body: Container(
        color: const Color(0xFF4CAF50).withValues(alpha: 0.05),
        child: FutureBuilder(
            future: library(),
            builder: (context, snapshot) {
              return Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),
                    Container(
                      margin: const EdgeInsets.only(bottom: 20),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF4CAF50).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFF4CAF50).withValues(alpha: 0.2),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.library_books,
                            color: Color(0xFF4CAF50),
                            size: 24,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            '${snapshot.data?['user_name'] ?? ''}図書館で本を借りる',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF4CAF50),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child: GestureDetector(
                          onTap: () {
                            context.go('/user/rent/scanner');
                          },
                          child: Card(
                            elevation: 4,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(32),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                gradient: LinearGradient(
                                  colors: [
                                    const Color(0xFF4CAF50)
                                        .withValues(alpha: 0.1),
                                    const Color(0xFF4CAF50)
                                        .withValues(alpha: 0.05),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                              ),
                              child: const Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.qr_code_scanner,
                                    size: 80,
                                    color: Color(0xFF4CAF50),
                                  ),
                                  SizedBox(height: 24),
                                  Text(
                                    'バーコードスキャナを起動',
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF4CAF50),
                                    ),
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    '本のバーコードをスキャンして借りる手続きを開始します',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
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

Future<Map<String, dynamic>?> serchBook(
    String rawIsbn, String libId, BuildContext context) async {
  final supabase = Supabase.instance.client;
  final response = await supabase.from('book').select().eq('isbn13', rawIsbn);
  for (final book in response) {
    if (book['owner_id'] == libId) {
      return book;
    }
  }
  //ハッカソン用
  errorDialog(context, '別の図書館の本の可能性があります');
  return null;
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

  bool _snackLock = false;

  Future<void> showSnack(BuildContext ctx, String msg) async {
    if (_snackLock) return;
    _snackLock = true;
    final c =
        ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(msg)));
    await c.closed; // 閉じるまで待機
    _snackLock = false;
  }

  @override
  Widget build(BuildContext context) {
    final availableLibrary =
        Provider.of<UserProvider>(context, listen: false).availableLibrary;
    final willrentbooks = context.watch<BookProvider>().willRentBooks;
    Future<int> _load() async {
      final uid = await Supabase.instance.client.auth.currentUser?.id;
      final libremain = await Supabase.instance.client
          .from('lib_data')
          .select('max_rent')
          .eq('user_id', availableLibrary);
      final bookremain = libremain[0]['max_rent'] as num;
      final rentbooks = await Supabase.instance.client
          .from('rent')
          .select('id')
          .eq('user_id', uid!)
          .neq('rent_state', '完了')
          .isFilter('returned_at', null);
      final rentcount = rentbooks.length;
      debugPrint('bookremain: ${bookremain.toInt()} - $rentcount');
      debugPrint('willrentbooks: ${willrentbooks.length}');
      debugPrint('snapshot.data: ${bookremain.toInt() - rentcount}');

      return bookremain.toInt() - rentcount - willrentbooks.length;
    }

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
      appBar: AppBar(
          title: const Text('本のスキャン'),
          leading: IconButton(
            onPressed: () {
              context.go('/user/rent');
            },
            icon: const Icon(Icons.arrow_back),
          )),
      backgroundColor: const Color(0xFF4CAF50).withValues(alpha: 0.05),
      body: Stack(
        children: [
          FutureBuilder(
            future: _load(),
            initialData: 0,
            builder: (context, snapshot) {
              debugPrint('snapshot.data: ${snapshot.data}');
              return Column(
                children: [
                  // カメラセクション
                  Container(
                    margin: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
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
                                  final remain = await _load();
                                  if (_locked) return;

                                  final barcode = capture.barcodes.firstOrNull;
                                  final raw = barcode?.rawValue;
                                  if (raw == null) return;

                                  // ISBNのみを拾う（EAN-13=書籍は多くが978/979で始まる）
                                  final digits =
                                      raw.replaceAll(RegExp(r'\D'), '');
                                  if (!(digits.startsWith('978') ||
                                          digits.startsWith('979')) ||
                                      (digits.length != 13 &&
                                          digits.length != 10)) return;
                                  try {
                                    final libId = Provider.of<UserProvider>(
                                            context,
                                            listen: false)
                                        .availableLibrary;

                                    Map<String, dynamic>? info;
                                    if (remain > 0) {
                                      info = await serchBook(
                                          digits, libId, context);
                                    }

                                    setState(() {
                                      _locked = true;
                                    });
                                    if (remain <= 0) {
                                      showSnack(context, '貸出上限に達しました');
                                      _locked = false;
                                      return;
                                    }
                                    if (!context.mounted) {
                                      _locked = false;
                                      return;
                                    }
                                    if (info == null) {
                                      _locked = false;
                                      errorDialog(context, '該当データなし');
                                      return;
                                    }
                                    if (!books.any(
                                      (element) =>
                                          element['isbn13'] == info!['isbn13'],
                                    )) {
                                      setState(() {
                                        context
                                            .read<BookProvider>()
                                            .addWillRentBooks([info!]);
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

                  // 本の件数表示
                  Container(
                    margin:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: books.isEmpty
                          ? Colors.grey.withValues(alpha: 0.1)
                          : const Color(0xFF4CAF50).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: books.isEmpty
                            ? Colors.grey.withValues(alpha: 0.2)
                            : const Color(0xFF4CAF50).withValues(alpha: 0.2),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          books.isEmpty ? Icons.search : Icons.book_outlined,
                          color: books.isEmpty
                              ? Colors.grey
                              : const Color(0xFF4CAF50),
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          books.isEmpty
                              ? 'バーコードをスキャンしてください'
                              : 'あと${snapshot.data!}冊借りることができます',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: books.isEmpty
                                ? Colors.grey[600]
                                : const Color(0xFF4CAF50),
                          ),
                        )
                      ],
                    ),
                  ),

                  // 本のリスト
                  Expanded(
                    child: books.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.qr_code_scanner,
                                  size: 64,
                                  color: Colors.grey[400],
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  '本のバーコードをスキャンして\n借りる本を追加してください',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ],
                            ),
                          )
                        : Container(
                            margin: const EdgeInsets.symmetric(horizontal: 8),
                            child: ListView.builder(
                              itemBuilder: (context, index) {
                                final book = books[index];
                                return rentBookListWithCancel(book, context);
                              },
                              itemCount: books.length,
                            ),
                          ),
                  ),
                ],
              );
            },
          ),

          // 借りるボタン
          if (books.isNotEmpty)
            Positioned(
              bottom: 20,
              left: 16,
              right: 16,
              child: ElevatedButton(
                onPressed: () {
                  context.go('/user/rent/final-rent');
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4CAF50),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 4,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.book, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      '${books.length}冊の本を借りる',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

Widget errorDialog(BuildContext context, String message) {
  return AlertDialog(
    title: Text('エラー'),
    content: Text(message),
    actions: [
      TextButton(
          onPressed: () {
            context.pop();
          },
          child: Text('OK')),
    ],
  );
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
      appBar: AppBar(
        title: const Text('借りる確認'),
        leading: IconButton(
          onPressed: () {
            context.go('/user/rent/scanner');
          },
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      backgroundColor: const Color(0xFF4CAF50).withValues(alpha: 0.05),
      body: Stack(
        children: [
          Column(
            children: [
              // ヘッダー情報
              Container(
                margin: const EdgeInsets.all(16),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFF4CAF50).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFF4CAF50).withValues(alpha: 0.2),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.check_circle_outline,
                      color: Color(0xFF4CAF50),
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '${books.length}冊の本を借りる準備ができました',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF4CAF50),
                      ),
                    ),
                  ],
                ),
              ),

              // 注意事項
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Colors.orange.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: Colors.orange[700],
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '返却期限は2週間後です。期限内に必ず返却してください。',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.orange[700],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // 本のリスト
              Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  child: ListView.builder(
                    padding: const EdgeInsets.only(bottom: 100), // ボタン分の余白
                    itemBuilder: (context, index) {
                      final book = books[index];
                      return rentBookListFinal(book);
                    },
                    itemCount: books.length,
                  ),
                ),
              ),
            ],
          ),

          // 借りるボタン
          Positioned(
            bottom: 20,
            left: 16,
            right: 16,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // キャンセルボタン
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () {
                      context.go('/user/rent/scanner');
                    },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      side: const BorderSide(color: Colors.grey),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      '戻って本を追加/削除',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                // 確定ボタン
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      final List<Map<String, dynamic>> registbooks = [];
                      for (int i = 0; i < books.length; i++) {
                        debugPrint('books[$i]: ${books[i]}');
                        final badbooks = await Supabase.instance.client
                            .from('rent')
                            .select('id')
                            .eq('book_id', books[i]['id'])
                            .neq('rent_state', '完了');
                        if (badbooks.isNotEmpty) {
                          debugPrint('errorbooks: ${books[i]}');
                          errorbooks.add(books[i]);
                          continue;
                        }
                        registbooks.add({
                          'book_id': books[i]['id'],
                          'user_id':
                              Supabase.instance.client.auth.currentUser?.id,
                          //あとで調整可能にします
                          'due_at': DateTime.now()
                              .add(const Duration(days: 14))
                              .toIso8601String(),
                        });
                      }
                      await rentBooks(registbooks, errorbooks, context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4CAF50),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 4,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.check, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          '${books.length}冊の本を借りる',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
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
                const Text('借りるに失敗した本のリスト'),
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
