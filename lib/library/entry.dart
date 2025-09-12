import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:pocket_reception/provider.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pocket_reception/utils.dart';
import 'package:go_router/go_router.dart';
import 'package:file_picker/file_picker.dart';
import 'package:csv/csv.dart';

// エントリーポイント
class EntryPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          '本の登録',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
        backgroundColor: const Color(0xFF2E7D32),
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      backgroundColor: const Color(0xFFF8F9FA),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ヘッダーセクション
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF4CAF50), Color(0xFF2E7D32)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    const Text(
                      '本の登録方法を選択',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '2つの方法から本を登録できます',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),

              // レスポンシブレイアウト
              LayoutBuilder(
                builder: (context, constraints) {
                  // タブレット・デスクトップ用の横並びレイアウト
                  if (constraints.maxWidth > 600) {
                    return Row(
                      children: [
                        Expanded(child: _buildCSVUploadCard(context)),
                        const SizedBox(width: 16),
                        Expanded(child: _buildScannerCard(context)),
                      ],
                    );
                  }
                  // モバイル用の縦並びレイアウト
                  else {
                    return Column(
                      children: [
                        _buildCSVUploadCard(context),
                        const SizedBox(height: 16),
                        _buildScannerCard(context),
                      ],
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCSVUploadCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF2196F3).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.upload_file,
                  color: Color(0xFF2196F3),
                  size: 32,
                ),
              ),
              const SizedBox(width: 16),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'CSVファイル',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF2E2E2E),
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      '一括アップロード',
                      style: TextStyle(
                        fontSize: 14,
                        color: Color(0xFF757575),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Text(
            'ISBN13の一覧をCSVファイルで一括登録できます。大量の本を効率的に登録したい場合におすすめです。',
            style: TextStyle(
              fontSize: 16,
              color: Color(0xFF5F5F5F),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 20),

          // CSVファイル用ガイド
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF2196F3).withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFF2196F3).withValues(alpha: 0.2),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: const Color(0xFF2196F3),
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'CSVファイルの形式',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF2196F3),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  '• 1列目にISBN13の数値を記載したcsvをご用意ください\n• ヘッダー行は不要です\n',
                  style: TextStyle(
                    fontSize: 13,
                    color: Color(0xFF5F5F5F),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => importCSV(context),
              icon: const Icon(Icons.cloud_upload, size: 20),
              label: const Text(
                'CSVをアップロード',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2196F3),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 2,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScannerCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFF9800).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.qr_code_scanner,
                  color: Color(0xFFFF9800),
                  size: 32,
                ),
              ),
              const SizedBox(width: 16),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'バーコードスキャン',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF2E2E2E),
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      '1冊ずつ登録',
                      style: TextStyle(
                        fontSize: 14,
                        color: Color(0xFF757575),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Text(
            'カメラで本のバーコードをスキャンして1冊ずつ登録できます。手軽に本を追加したい場合におすすめです。',
            style: TextStyle(
              fontSize: 16,
              color: Color(0xFF5F5F5F),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 20),

          // バーコードスキャン用ガイド
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFFF9800).withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFFFF9800).withValues(alpha: 0.2),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: const Color(0xFFFF9800),
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'スキャンの方法',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFFF9800),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  '• 本の裏表紙のバーコードをスキャンします\n• 裏表紙バーコードの上から1つ目を合わせてください\n• 自動的に書籍情報を取得します',
                  style: TextStyle(
                    fontSize: 13,
                    color: Color(0xFF5F5F5F),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => context.go('/lib/entry/scanner'),
              icon: const Icon(Icons.camera_alt, size: 20),
              label: const Text(
                'スキャナーを起動',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF9800),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> importCSV(BuildContext context) async {
  try {
    // ファイルピッカーでCSVファイルを選択
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv'],
      allowMultiple: false,
    );

    if (result != null && result.files.single.bytes != null) {
      // ファイルの内容を文字列として読み込み
      final bytes = result.files.single.bytes!;
      final csvString = utf8.decode(bytes);

      // CSVをパース
      List<List<dynamic>> csvData =
          const CsvToListConverter().convert(csvString);

      // インポートしたCSVデータを変数に格納
      List<Map<String, dynamic>> importedData = [];

      if (csvData.isNotEmpty) {
        // 最初の列をヘッダーとして取得
        List<String> isbn13List = csvData.map((e) => e[0].toString()).toList();
        for (var isbn13 in isbn13List) {
          final info = await fetchByIsbn(isbn13);
          if (info == null) continue;
          String? publishedDate = info['publishedDate'] as String?;
          if (publishedDate != null) {
            // 不完全な日付フォーマットを修正
            if (RegExp(r'^\d{4}$').hasMatch(publishedDate)) {
              // "2012" -> "2012-01-01"
              publishedDate = '$publishedDate-01-01';
            } else if (RegExp(r'^\d{4}-\d{2}$').hasMatch(publishedDate)) {
              // "2012-04" -> "2012-04-01"
              publishedDate = '$publishedDate-01';
            } else if (!RegExp(r'^\d{4}-\d{2}-\d{2}$')
                .hasMatch(publishedDate)) {
              // 正しい形式でない場合はnullに設定
              publishedDate = null;
            }
          }
          importedData.add(info);
          await Supabase.instance.client.from('book').insert({
            'isbn13': info['isbn13'],
            'isbn10': info['isbn10'],
            'title': info['title'],
            'authors': info['authors'],
            'publisher': info['publisher'],
            'published_at': publishedDate,
            'thumbnail': info['thumbnail'],
            'owner_id': info['owner_id']
          });
        }
        _showCompletionDialog(importedData.length, context);
      }

      // インポート完了を通知
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('CSVファイルを正常にインポートしました (${importedData.length}件)'),
            backgroundColor: Colors.green,
          ),
        );
      }

      // デバッグ用: インポートしたデータをコンソールに出力
      debugPrint('インポートしたCSVデータ: $importedData');
    } else {
      // ファイルが選択されなかった場合
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('ファイルが選択されませんでした'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  } catch (e) {
    // エラーハンドリング
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('CSVインポートエラー: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
    debugPrint('CSVインポートエラー: $e');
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
  bool _locked = false;
  bool _showBookList = false;

  @override
  Widget build(BuildContext context) {
    final books = context.watch<BookProvider>().willRentBooks;
    final screenWidth = MediaQuery.of(context).size.width;
    final isWideScreen = screenWidth > 600;

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      body: Stack(
        children: [
          // メインコンテンツ
          isWideScreen
              ? _buildWideScreenLayout(books)
              : _buildMobileLayout(books),

          // スキャン済み本リストのオーバーレイ（モバイルのみ）
          if (!isWideScreen && _showBookList && books.isNotEmpty)
            _buildBookListOverlay(books),
        ],
      ),
      floatingActionButton:
          books.isNotEmpty ? _buildFloatingActionButton(books) : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  Widget _buildMobileLayout(List<Map<String, dynamic>> books) {
    return Column(
      children: [
        // ステータスバー
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          color: books.isEmpty
              ? const Color(0xFF2196F3).withValues(alpha: 0.1)
              : const Color(0xFF4CAF50).withValues(alpha: 0.1),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                books.isEmpty ? Icons.qr_code_scanner : Icons.check_circle,
                color: books.isEmpty
                    ? const Color(0xFF2196F3)
                    : const Color(0xFF4CAF50),
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                books.isEmpty ? 'バーコードをスキャンしてください' : '${books.length}冊の本を検出済み',
                style: TextStyle(
                  color: books.isEmpty
                      ? const Color(0xFF2196F3)
                      : const Color(0xFF4CAF50),
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),

        // カメラセクション
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // カメラビュー
                Container(
                  width: double.infinity,
                  height: 300,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.3),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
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
                        // スキャンオーバーレイ
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _ScannerOverlay(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // ガイドテキスト
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.camera_alt,
                        color: Colors.white,
                        size: 32,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        '本の裏表紙のバーコードを\nスキャン枠に合わせてください',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          height: 1.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (books.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        GestureDetector(
                          onTap: () => _toggleBookList(),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF4CAF50)
                                  .withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: const Color(0xFF4CAF50)
                                    .withValues(alpha: 0.5),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.list,
                                  color: Colors.white,
                                  size: 18,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '${books.length}冊のリストを見る',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWideScreenLayout(List<Map<String, dynamic>> books) {
    return Row(
      children: [
        // 左側: カメラセクション
        Expanded(
          flex: 2,
          child: Container(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // ステータス表示
                Container(
                  margin: const EdgeInsets.only(bottom: 20),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  decoration: BoxDecoration(
                    color: books.isEmpty
                        ? const Color(0xFF2196F3).withValues(alpha: 0.9)
                        : const Color(0xFF4CAF50).withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(25),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        books.isEmpty
                            ? Icons.qr_code_scanner
                            : Icons.check_circle,
                        color: Colors.white,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        books.isEmpty
                            ? 'バーコードをスキャンしてください'
                            : '${books.length}冊の本を検出済み',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),

                // カメラビュー
                Container(
                  width: 400,
                  height: 300,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.3),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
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
                        // スキャンオーバーレイ
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _ScannerOverlay(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // ガイドテキスト
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    '本の裏表紙のバーコードを\nスキャン枠に合わせてください',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // 右側: 本リスト
        Expanded(
          flex: 1,
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(20),
                bottomLeft: Radius.circular(20),
              ),
            ),
            child: Column(
              children: [
                // ヘッダー
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: const BoxDecoration(
                    color: Color(0xFF4CAF50),
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(20),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.library_books,
                        color: Colors.white,
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'スキャン済み (${books.length}冊)',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),

                // 本リスト
                Expanded(
                  child: books.isEmpty
                      ? _buildEmptyBookList()
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: books.length,
                          itemBuilder: (context, index) =>
                              _buildBookCard(books[index], index),
                        ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBookListOverlay(List<Map<String, dynamic>> books) {
    return GestureDetector(
      onTap: () => _toggleBookList(),
      child: Container(
        color: Colors.black.withValues(alpha: 0.5),
        child: DraggableScrollableSheet(
          initialChildSize: 0.6,
          minChildSize: 0.3,
          maxChildSize: 0.9,
          builder: (context, scrollController) => Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
            ),
            child: Column(
              children: [
                // ハンドル
                Container(
                  margin: const EdgeInsets.only(top: 8),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),

                // ヘッダー
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.library_books,
                        color: Color(0xFF4CAF50),
                        size: 28,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'スキャン済みの本 (${books.length}冊)',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF2E2E2E),
                        ),
                      ),
                    ],
                  ),
                ),

                // 本リスト
                Expanded(
                  child: ListView.builder(
                    controller: scrollController,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: books.length,
                    itemBuilder: (context, index) =>
                        _buildBottomSheetBookItem(books[index], index),
                  ),
                ),

                // 登録ボタン
                Container(
                  padding: const EdgeInsets.all(20),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        _toggleBookList();
                        context.go('/lib/entry/final-entry');
                      },
                      icon: const Icon(Icons.check, color: Colors.white),
                      label: Text(
                        '${books.length}冊を登録',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF4CAF50),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 2,
                      ),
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

  void _toggleBookList() {
    setState(() {
      _showBookList = !_showBookList;
    });
  }

  Widget _buildEmptyBookList() {
    return Center(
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
            'まだ本がスキャンされていません',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'バーコードをスキャンして\n本を追加してください',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBookCard(Map<String, dynamic> book, int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF4CAF50).withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFF4CAF50).withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          // 番号
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: const Color(0xFF4CAF50),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Center(
              child: Text(
                '${index + 1}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),

          // 本情報
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  book['title'] ?? '不明なタイトル',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF2E2E2E),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  (book['authors'] as List?)?.join(', ') ?? '著者不明',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF757575),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),

          // 削除ボタン
          IconButton(
            onPressed: () => _removeBook(index),
            icon: const Icon(
              Icons.close,
              color: Color(0xFFF44336),
              size: 18,
            ),
            constraints: const BoxConstraints(
              minWidth: 32,
              minHeight: 32,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomSheetBookItem(Map<String, dynamic> book, int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF4CAF50).withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFF4CAF50).withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          // サムネイル
          Container(
            width: 50,
            height: 60,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              color: Colors.grey[200],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: book['thumbnail'] != null
                  ? Image.network(
                      book['thumbnail'],
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.book,
                        color: Color(0xFF757575),
                      ),
                    )
                  : const Icon(
                      Icons.book,
                      color: Color(0xFF757575),
                    ),
            ),
          ),
          const SizedBox(width: 16),

          // 本情報
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  book['title'] ?? '不明なタイトル',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF2E2E2E),
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  (book['authors'] as List?)?.join(', ') ?? '著者不明',
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF757575),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF4CAF50),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '#${index + 1}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 削除ボタン
          IconButton(
            onPressed: () => _removeBook(index),
            icon: const Icon(
              Icons.delete_outline,
              color: Color(0xFFF44336),
              size: 24,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFloatingActionButton(List<Map<String, dynamic>> books) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF4CAF50), Color(0xFF2E7D32)],
        ),
        borderRadius: BorderRadius.circular(28),
      ),
      child: FloatingActionButton.extended(
        onPressed: () => context.go('/lib/entry/final-entry'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        icon: const Icon(
          Icons.check,
          color: Colors.white,
        ),
        label: Text(
          '${books.length}冊を登録',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  void _removeBook(int index) {
    final provider = context.read<BookProvider>();
    final books = provider.willRentBooks;
    if (index < books.length) {
      final isbn13 = books[index]['isbn13'];
      if (isbn13 != null) {
        provider.removeWillRentBook(isbn13);
      }
    }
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
    final screenWidth = MediaQuery.of(context).size.width;
    final isWideScreen = screenWidth > 600;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          '本の登録確認',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
        backgroundColor: const Color(0xFF4CAF50),
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.library_books, size: 18),
                const SizedBox(width: 6),
                Text(
                  '${books.length}冊',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      backgroundColor: const Color(0xFFF5F5F5),
      body: Stack(
        children: [
          // メインコンテンツ
          isWideScreen
              ? _buildWideScreenLayout(books)
              : _buildMobileLayout(books),

          // ローディング画面
          if (_isLoading) _buildLoadingOverlay(),
        ],
      ),
      floatingActionButton:
          !_isLoading ? _buildFloatingActionButton(books) : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  Widget _buildMobileLayout(List<Map<String, dynamic>> books) {
    return Column(
      children: [
        // ステータスヘッダー
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF4CAF50), Color(0xFF2E7D32)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              const Icon(
                Icons.check_circle_outline,
                color: Colors.white,
                size: 48,
              ),
              const SizedBox(height: 12),
              const Text(
                '登録準備完了',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${books.length}冊の本を図書館に登録します',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),

        // 本リスト
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.list_alt,
                      color: Color(0xFF4CAF50),
                      size: 24,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      '登録予定の本',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF2E2E2E),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF4CAF50).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${books.length}冊',
                        style: const TextStyle(
                          color: Color(0xFF4CAF50),
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: ListView.builder(
                    itemCount: books.length,
                    itemBuilder: (context, index) =>
                        _buildBookCard(books[index], index),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWideScreenLayout(List<Map<String, dynamic>> books) {
    return Row(
      children: [
        // 左側: ステータスとアクション
        Expanded(
          flex: 1,
          child: Container(
            padding: const EdgeInsets.all(40),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF4CAF50), Color(0xFF2E7D32)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 8,
                  offset: const Offset(2, 0),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.check_circle_outline,
                  color: Colors.white,
                  size: 80,
                ),
                const SizedBox(height: 24),
                const Text(
                  '登録準備完了',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  '${books.length}冊の本を\n図書館に登録します',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 18,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 40),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.info_outline,
                        color: Colors.white,
                        size: 32,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        '登録について',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '右側の本リストを確認し、\n問題なければ登録ボタンを\n押してください。',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontSize: 14,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // 右側: 本リスト
        Expanded(
          flex: 2,
          child: Container(
            padding: const EdgeInsets.all(32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.list_alt,
                      color: Color(0xFF4CAF50),
                      size: 28,
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      '登録予定の本',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF2E2E2E),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF4CAF50).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.library_books,
                            color: Color(0xFF4CAF50),
                            size: 18,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${books.length}冊',
                            style: const TextStyle(
                              color: Color(0xFF4CAF50),
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Expanded(
                  child: ListView.builder(
                    itemCount: books.length,
                    itemBuilder: (context, index) =>
                        _buildBookCard(books[index], index),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBookCard(Map<String, dynamic> book, int index) {
    debugPrint('book: $book');
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(
          color: const Color(0xFF4CAF50).withValues(alpha: 0.1),
        ),
      ),
      child: Row(
        children: [
          // 番号とサムネイル
          Container(
            width: 60,
            height: 80,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              color: Colors.grey[100],
            ),
            child: Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: book['thumbnail'] != null
                      ? Image.network(
                          proxiedUrl(book['thumbnail']),
                          width: double.infinity,
                          height: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              const Icon(
                            Icons.book,
                            color: Color(0xFF757575),
                            size: 32,
                          ),
                        )
                      : const Icon(
                          Icons.book,
                          color: Color(0xFF757575),
                          size: 32,
                        ),
                ),
                Positioned(
                  top: 4,
                  left: 4,
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: const Color(0xFF4CAF50),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: Text(
                        '${index + 1}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),

          // 本情報
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  book['title'] ?? '不明なタイトル',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF2E2E2E),
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Text(
                  (book['authors'] as List?)?.join(', ') ?? '著者不明',
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF757575),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                if (book['isbn13'] != null) ...[
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2196F3).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'ISBN: ${book['isbn13']}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF2196F3),
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // 確認アイコン
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF4CAF50).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.check_circle,
              color: Color(0xFF4CAF50),
              size: 24,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingOverlay() {
    return Container(
      color: Colors.black.withValues(alpha: 0.7),
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(32),
          margin: const EdgeInsets.all(40),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 60,
                height: 60,
                child: CircularProgressIndicator(
                  strokeWidth: 4,
                  valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF4CAF50)),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                '本を登録中...',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF2E2E2E),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'しばらくお待ちください',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFloatingActionButton(List<Map<String, dynamic>> books) {
    return Container(
      margin: const EdgeInsets.all(16),
      child: SizedBox(
        width: double.infinity,
        child: Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF4CAF50), Color(0xFF2E7D32)],
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF4CAF50).withValues(alpha: 0.4),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ElevatedButton.icon(
            onPressed: _entryBooks,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            icon: const Icon(
              Icons.cloud_upload,
              color: Colors.white,
              size: 24,
            ),
            label: Text(
              '${books.length}冊を図書館に登録',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _entryBooks() async {
    setState(() => _isLoading = true);
    try {
      final nodata = Provider.of<BookProvider>(context, listen: false).nodata;
      List<Map<String, dynamic>> books =
          Provider.of<BookProvider>(context, listen: false).willRentBooks;
      debugPrint('登録する本: ${books}');

      if (nodata) {
        books = await _showAdjustDialog(books, context) ?? [];
      }

      // 通常登録
      final booksForDb = books.map((book) => _formatBookForDb(book)).toList();
      debugPrint('登録する本: ${booksForDb}');

      await Supabase.instance.client.from('book').insert(booksForDb);
      await _showCompletionDialog(books.length, context);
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
}

Future<void> _showCompletionDialog(int count, BuildContext context) async {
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
          Text('${count}冊の本の登録が完了しました。', style: const TextStyle(fontSize: 16)),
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
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
      ],
    ),
  );
}

Future<List<Map<String, dynamic>>?> _showAdjustDialog(
    List<Map<String, dynamic>> books, BuildContext context) async {
  return showDialog<List<Map<String, dynamic>>>(
      context: context,
      builder: (context) => AlertDialog(
            title: Text('一部データが欠損している本があります'),
            content: SizedBox(
              height: 200,
              child: ListView.builder(
                itemBuilder: (context, index) =>
                    rentBookList(books[index], context),
                itemCount: books.length,
              ),
            ),
          ));
}

Future<Map<String, dynamic>> rent(
    Map<String, dynamic> book, BuildContext context) async {
  final rent = await Supabase.instance.client
      .from('rent')
      .select('due_at')
      .eq('book_id', book['id'])
      .isFilter('returned_at', null)
      .single();
  final rentbook = Map<String, dynamic>.from(rent as Map<String, dynamic>);
  bool nodata = Provider.of<BookProvider>(context, listen: false).nodata;
  if (rentbook['title'] == null) {
    nodata = true;
  } else if (rentbook['authors'] == null) {
    nodata = true;
  } else if (rentbook['publisher'] == null) {
    nodata = true;
  } else if (rentbook['published_at'] == null) {
    nodata = true;
  }
  Provider.of<BookProvider>(context, listen: false).setNodata(nodata);
  return rentbook;
}

Widget rentBookList(Map<String, dynamic> book, BuildContext context) {
  return FutureBuilder<Map<String, dynamic>>(
    future: rent(book, context),
    builder: (context, snapshot) {
      return Card(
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
                  child: Image.network(
                    proxiedUrl(book['thumbnail']),
                  ),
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
      );
    },
  );
}

// スキャナーオーバーレイ
class _ScannerOverlay extends CustomPainter {
  _ScannerOverlay();

  @override
  void paint(Canvas canvas, Size size) {
    // オーバーレイの背景（半透明の黒）
    final backgroundPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.5);

    // スキャンエリアのサイズを動的に計算
    final scanWidth = size.width * 0.7;
    final scanHeight = size.height * 0.25;

    final scanRect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: scanWidth,
      height: scanHeight,
    );

    // 背景を描画（スキャンエリア以外）
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(Rect.fromLTWH(0, 0, size.width, size.height)),
        Path()
          ..addRRect(
              RRect.fromRectAndRadius(scanRect, const Radius.circular(12))),
      ),
      backgroundPaint,
    );

    // スキャンエリアの枠線
    final framePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = const Color(0xFF4CAF50);

    canvas.drawRRect(
      RRect.fromRectAndRadius(scanRect, const Radius.circular(12)),
      framePaint,
    );

    // 中央のスキャンライン
    final scanLinePaint = Paint()
      ..strokeWidth = 2
      ..color = const Color(0xFF4CAF50).withValues(alpha: 0.8);

    final margin = scanWidth * 0.1;
    canvas.drawLine(
      Offset(scanRect.left + margin, scanRect.center.dy),
      Offset(scanRect.right - margin, scanRect.center.dy),
      scanLinePaint,
    );
  }

  @override
  bool shouldRepaint(_ScannerOverlay oldDelegate) => false;
}
