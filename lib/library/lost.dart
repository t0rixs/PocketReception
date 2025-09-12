import 'package:flutter/material.dart';
import 'package:pocket_reception/utils.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:go_router/go_router.dart';

class LibraryLostPage extends StatelessWidget {
  const LibraryLostPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('紛失/破損記録'),
      ),
      body: const LostTable(),
    );
  }
}

class LostTable extends StatefulWidget {
  const LostTable({super.key});

  @override
  State<LostTable> createState() => _LostTableState();
}

class _LostTableState extends State<LostTable> {
  List<Map<String, dynamic>> books = [];
  bool isLoading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    _loadReportBooks();
  }

  Future<void> _loadReportBooks() async {
    try {
      setState(() {
        isLoading = true;
        error = null;
      });

      final currentUser = Supabase.instance.client.auth.currentUser;

      final res = await Supabase.instance.client
          .from('rent')
          .select('''
            *,
            book:book_id(*)
          ''')
          .eq('book.owner_id', currentUser!.id)
          .not('break_request', 'is', null)
          .neq('rent_state', '保留')
          .neq('break_request->>treatment', '弁償請求')
          .neq('break_request->>treatment', '廃棄')
          .neq('break_request->>treatment', '補修')
          .order('rented_at', ascending: false);
      final res1 = await Supabase.instance.client
          .from('rent')
          .select('''
            *,
            book:book_id(*)
          ''')
          .not('rent_state', 'is', null)
          .neq('rent_state', '保留')
          .neq('rent_state', '完了')
          .or('break_request->>treatment.is.null,'
              'break_request->>treatment.not.in.(弁償請求,廃棄,補修)')
          .order('rented_at', ascending: false);
      // responseとresponse2を合体させて一つのリストにする
      final allRecords = [
        ...res as List,
        ...res1 as List,
      ];

      // 同じIDのレコードを統合（最初に見つかったものを保持）
      final Map<String, Map<String, dynamic>> uniqueRecords = {};
      for (final record in allRecords) {
        final recordMap = Map<String, dynamic>.from(record as Map);
        final id = recordMap['id'] as int?;
        if (id != null && !uniqueRecords.containsKey(id)) {
          uniqueRecords[id.toString()] = recordMap;
        }
      }

      final response = uniqueRecords.values.toList();

      setState(() {
        books = List<Map<String, dynamic>>.from(response);
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        error = e.toString();
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildStatsPanel(),
        Expanded(
          child: _buildContent(),
        ),
      ],
    );
  }

  Widget _buildStatsPanel() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      decoration: BoxDecoration(
        color: const Color(0xFF4CAF50).withValues(alpha: 0.1),
        border: Border(bottom: BorderSide(color: Colors.grey[300]!)),
      ),
      child: Row(
        children: [
          Icon(Icons.library_books, color: const Color(0xFF4CAF50)),
          const SizedBox(width: 8),
          Text(
            '処理中書籍数: ${books.length}冊',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF4CAF50),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    if (isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: Color(0xFF4CAF50)),
            SizedBox(height: 16),
            Text('紛失/破損データを読み込み中...'),
          ],
        ),
      );
    }

    if (error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text('エラーが発生しました'),
            const SizedBox(height: 8),
            Text(error!, style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadReportBooks,
              child: const Text('再読み込み'),
            ),
          ],
        ),
      );
    }

    if (books.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.book_outlined, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              '紛失/破損記録がありません',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            SizedBox(height: 8),
            Text(
              '本の紛失/破損が行われると表示されます',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadReportBooks,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Container(
          width: MediaQuery.of(context).size.width * 1.3,
          child: Column(
            children: [
              _buildTableHeader(),
              Expanded(
                child: ListView.builder(
                  itemCount: books.length,
                  itemBuilder: (context, index) {
                    final book = books[index];
                    return FutureBuilder<Widget>(
                      future: _buildTableRow(book, index),
                      builder: (context, snapshot) {
                        return snapshot.data ?? const SizedBox.shrink();
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTableHeader() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF4CAF50).withValues(alpha: 0.1),
        border: Border(bottom: BorderSide(color: Colors.grey[300]!)),
      ),
      child: Row(
        children: [
          _buildHeaderCell('表紙', 60),
          _buildHeaderCell('書籍名', 200),
          _buildHeaderCell('借りた人', 150),
          _buildHeaderCell('紛失日', 120),
          _buildHeaderCell('破損種類', 120),
          _buildHeaderCell('申告者', 150),
          _buildHeaderCell('操作', 150),
        ],
      ),
    );
  }

  Widget _buildHeaderCell(String title, double width) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(12),
      child: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 14,
          color: Color(0xFF4CAF50),
        ),
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Future<Widget> _buildTableRow(Map<String, dynamic> book, int index) async {
    final isEven = index % 2 == 0;
    String reportUserName = '';
    String reason = '';
    String where = '';
    String damage = '';
    Map<String, dynamic>? user = {};
    final List<String> damege_type = ['破れ', '滲み', '書き込み', 'その他'];

    Future<void> _confirm(String title) async {
      showDialog(
          context: context,
          builder: (context) {
            return Dialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Container(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // ヘッダー
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color:
                                const Color(0xFFFF9800).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            title == '補修'
                                ? Icons.build
                                : title == '廃棄'
                                    ? Icons.delete
                                    : Icons.request_page,
                            color: const Color(0xFFFF9800),
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            '確認',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF2E2E2E),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // 注意メッセージ
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF3E0),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFFFF9800).withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.info_outline,
                            color: Color(0xFFFF9800),
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              '$titleしますか？\nこの操作は取り消せません。',
                              style: const TextStyle(
                                fontSize: 14,
                                color: Color(0xFFE65100),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // ボタン
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              context.pop();
                            },
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text('キャンセル'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              final rentdb =
                                  Supabase.instance.client.from('rent');
                              final bookdb =
                                  Supabase.instance.client.from('book');
                              await rentdb.update({
                                'break_request': {
                                  'treatment': title,
                                },
                              }).eq('id', book['id']);
                              context.pop();
                              context.pop();
                              if (title == '補修') {
                                await rentdb.update({
                                  '': {
                                    'rent_state': '完了',
                                  },
                                }).eq('id', book['id']);
                                context.go(
                                    '/library/collection?ts=${DateTime.now().millisecondsSinceEpoch}');
                              } else if (title == '廃棄') {
                                await rentdb.update({
                                  'rent_state': '完了',
                                }).eq('id', book['id']);
                                context.go(
                                    '/library/collection?ts=${DateTime.now().millisecondsSinceEpoch}');
                              } else if (title == '弁償請求') {
                                await bookdb.delete().eq('id', book['id']);
                              } else if (title == '弁償請求') {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                      content: Text('弁償機能は未実装です(廃棄として処理します)')),
                                );
                                await bookdb.delete().eq('id', book['id']);
                                context.go(
                                    '/library/collection?ts=${DateTime.now().millisecondsSinceEpoch}');
                              }
                            },
                            icon: Icon(
                              title == '補修'
                                  ? Icons.build
                                  : title == '廃棄'
                                      ? Icons.delete
                                      : Icons.request_page,
                              size: 18,
                            ),
                            label: Text('はい'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFFF9800),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          });
    }

    Future<Widget> _load() async {
      // 借り手名は rent 行に含まれる user_id から直接取得する
      final String? userId = book['user_id'] as String?;
      if (userId != null) {
        final userRow = await Supabase.instance.client
            .from('user_data')
            .select('user_name')
            .eq('user_id', userId)
            .maybeSingle();
        if (userRow != null) {
          user = Map<String, dynamic>.from(userRow as Map);
          reportUserName = user?['user_name']?.toString() ?? '';
        }
      }
      // それでも空なら図書館側処理として表示
      if (book['rent_state'] != null) {
        reportUserName = '図書館';
      }
      debugPrint('book row: $book');
      return Container(
        decoration: BoxDecoration(
          color: isEven ? Colors.white : Colors.grey[50],
          border: Border(bottom: BorderSide(color: Colors.grey[200]!)),
        ),
        child: Row(
          children: [
            // 表紙
            _buildCell(
              GestureDetector(
                onTap: () => _showBookDetails(book, context),
                child: book['book']?['thumbnail'] != null
                    ? Container(
                        width: 40,
                        height: 50,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(4),
                          color: Colors.grey[300],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: Image.network(
                            proxiedUrl(book['book']['thumbnail']),
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                width: 40,
                                height: 50,
                                color: Colors.grey[300],
                                child: const Icon(Icons.book, size: 20),
                              );
                            },
                          ),
                        ),
                      )
                    : Container(
                        width: 40,
                        height: 50,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(4),
                          color: Colors.grey[300],
                        ),
                        child: const Icon(Icons.book, size: 20),
                      ),
              ),
              60,
            ),
            // 書籍名
            _buildCell(
              Text(
                book['book']?['title'] ?? '不明なタイトル',
                style: const TextStyle(fontWeight: FontWeight.w500),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              200,
            ),
            // 借りた人
            _buildCell(
              Text(
                user?['user_name']?.toString() ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              150,
            ),
            // 紛失日
            _buildCell(
              Text(
                book['returned_at']?.toString().split('T').first ?? '',
                style: const TextStyle(fontSize: 12),
              ),
              120,
            ),
            // 破損種類
            _buildCell(
              Text(
                book['break_request']?['damage'] ?? '確認中',
                style: const TextStyle(fontSize: 12),
              ),
              120,
            ),
            // 申告者
            _buildCell(
              Text(
                reportUserName,
                style: const TextStyle(fontSize: 12),
              ),
              150,
            ),

            ElevatedButton.icon(
              onPressed: () {
                //図書館側チェック
                if (book['rent_state'] == '自己申告') {
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: Text('確認完了処理'),
                      content: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            '破損種類',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF4CAF50),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 4),
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey[400]!),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: damage.isEmpty ? null : damage,
                                hint: const Text('破損種類を選択してください'),
                                items: damege_type
                                    .map((e) => DropdownMenuItem(
                                        value: e, child: Text(e)))
                                    .toList(),
                                onChanged: (value) {
                                  setState(() {
                                    damage = value ?? '破れ';
                                  });
                                },
                                isExpanded: true,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                } else {
                  showDialog(
                    context: context,
                    builder: (context) => Dialog(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Container(
                        width: 200,
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // ヘッダー
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF4CAF50)
                                        .withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.assignment,
                                    color: Color(0xFF4CAF50),
                                    size: 24,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                const Expanded(
                                  child: Text(
                                    '処置方法',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF2E2E2E),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),

                            // 説明文
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE8F5E8),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFF4CAF50)
                                      .withValues(alpha: 0.3),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.info_outline,
                                    color: Color(0xFF4CAF50),
                                    size: 20,
                                  ),
                                  const SizedBox(width: 12),
                                  const Expanded(
                                    child: Text(
                                      '破損した本の処置方法を選択してください',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Color(0xFF2E7D32),
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),

                            // 処置方法ボタン
                            Column(
                              children: [
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    onPressed: () {
                                      context.pop();
                                      _confirm('補修');
                                    },
                                    icon: const Icon(Icons.build, size: 18),
                                    label: const Text('補修'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF4CAF50),
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 12),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      elevation: 2,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    onPressed: () {
                                      context.pop();
                                      _confirm('廃棄');
                                    },
                                    icon: const Icon(Icons.delete, size: 18),
                                    label: const Text('廃棄'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFFF44336),
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 12),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      elevation: 2,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    onPressed: () {
                                      context.pop();
                                      _confirm('弁償請求');
                                    },
                                    icon: const Icon(Icons.request_page,
                                        size: 18),
                                    label: const Text('弁償請求'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFFFF9800),
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 12),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      elevation: 2,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4CAF50),
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
                elevation: 2,
              ),
              icon: const Icon(Icons.check_circle, size: 16),
              label: Text(
                (book['rent_state'] == '自己申告') ? '確認完了処理' : '処理開始',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
      );
    }

    return FutureBuilder<Widget>(
        future: _load(),
        builder: (context, snapshot) {
          return snapshot.data ?? const SizedBox.shrink();
        });
  }
}

Widget _buildCell(Widget child, double width) {
  return Container(
    width: width,
    padding: const EdgeInsets.all(8),
    child: child,
  );
}

Future<void> _showBookDetails(
    Map<String, dynamic> book, BuildContext context) async {
  final bookData = book['book'] ?? {};
  final thumbnail = bookData['thumbnail'];
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(bookData['title'] ?? '不明なタイトル'),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (thumbnail != null) ...[
              Center(
                child: Container(
                  constraints: const BoxConstraints(
                    maxWidth: 150,
                    maxHeight: 200,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: Colors.grey[300],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      proxiedUrl(thumbnail),
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          width: 120,
                          height: 180,
                          color: Colors.grey[300],
                          child: const Icon(Icons.book, size: 48),
                        );
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            const SizedBox(height: 8),
            const Text('貸出情報',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            _buildDetailRow('借りた人', book['user_id']?.toString()),
            _buildDetailRow(
                '貸出日', book['rented_at']?.toString().split('T').first),
            if (book['returned_at'] != null)
              _buildDetailRow(
                  '返却日', book['returned_at'].toString().split('T').first),
            _buildDetailRow('破損種類', book['break_request']?['damage'] ?? '不明'),
            _buildDetailRow('破損箇所', book['break_request']?['where'] ?? '不明'),
            _buildDetailRow('破損理由', book['break_request']?['reason'] ?? '不明'),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => context.pop(),
          child: const Text('閉じる'),
        ),
      ],
    ),
  );
}

Widget _buildDetailRow(String label, String? value) {
  if (value == null || value.isEmpty) return const SizedBox.shrink();

  return Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 80,
          child: Text(
            '$label:',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
        ),
        Expanded(
          child: Text(value),
        ),
      ],
    ),
  );
}
