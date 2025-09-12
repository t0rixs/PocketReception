import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pocket_reception/utils.dart';
import 'package:go_router/go_router.dart';

class UserHomeScreen extends StatelessWidget {
  const UserHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: appBar(context, Text('借りている本')) as PreferredSizeWidget,
      body: Container(
        color: const Color(0xFF4CAF50).withValues(alpha: 0.05),
        child: FutureBuilder(
          future: _loadRentedBooks(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final rents = snapshot.data!;

            // owner_id ごとに {ownerId: [book, book, ...]} にまとめる
            final Map<String, List<Map<String, dynamic>>> byOwner = {};
            for (final r in rents) {
              final book = (r['book'] as Map?)?.cast<String, dynamic>();
              final ownerId = book?['owner_id'] as String?;
              if (book == null || ownerId == null) continue;
              (byOwner[ownerId] ??= []).add(book);
            }

            // 本を借りていない場合の空状態
            if (byOwner.isEmpty) {
              return _buildEmptyState();
            }

            // 本がある場合はスクロール可能なリスト
            return SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(top: 12),
                    itemCount: byOwner.length,
                    itemBuilder: (context, i) {
                      final entry = byOwner.entries.elementAt(i);
                      final ownerId = entry.key;
                      final books = entry.value;
                      debugPrint('byOwner: $ownerId');

                      return FutureBuilder(
                          future: libraryList(books, ownerId),
                          builder: (context, snapshot) {
                            return snapshot.data ?? const SizedBox.shrink();
                          });
                    },
                  ),
                ],
              ),
            );
          },
        ),
      ),
      bottomNavigationBar: bottomBar(context, 0),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.library_books_outlined,
              size: 64,
              color: Color(0xFF757575),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            '借りている本がありません',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Color(0xFF2E2E2E),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '本を借りると、ここに表示されます',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Future<Widget> libraryList(
      List<Map<String, dynamic>> books, String ownerId) async {
    debugPrint('ownerId: $ownerId');
    debugPrint('books: $books');
    return FutureBuilder(
        future: _getLibraryName(ownerId),
        builder: (context, snapshot) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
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
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.library_books,
                          color: Color(0xFF4CAF50),
                          size: 24,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          '${snapshot.data}図書館',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF4CAF50),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Text(
                          '${books.length}冊',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF4CAF50),
                          ),
                        ),
                        FutureBuilder(
                          future: _getReturnedBooks(books),
                          builder: (context, returnedBooks) {
                            if (!returnedBooks.hasData) {
                              return const SizedBox.shrink();
                            }
                            return Text(
                              '処理中:${returnedBooks.data?.length}冊',
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemBuilder: (context, index) {
                  return GestureDetector(
                    onTap: () {
                      _showBookDetails(books[index], context);
                    },
                    child: Card(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                            color:
                                const Color(0xFF4CAF50).withValues(alpha: 0.3)),
                      ),
                      child: SizedBox(
                        height: 120,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.start,
                          children: [
                            // 本の画像
                            Padding(
                              padding: EdgeInsets.all(12),
                              child: SizedBox(
                                width: 76,
                                height: 96,
                                child: Image.network(
                                    proxiedUrl(books[index]['thumbnail'])),
                              ),
                            ),
                            // 本の情報
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          books[index]['title'] ?? '',
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                          maxLines: 1,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          (books[index]['authors'] as List?)
                                                  ?.join(', ') ??
                                              '',
                                          style: TextStyle(
                                              fontSize: 14,
                                              color: Colors.grey[600]),
                                          overflow: TextOverflow.ellipsis,
                                          maxLines: 1,
                                        ),
                                      ],
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF4CAF50)
                                            .withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(Icons.access_time,
                                              size: 16,
                                              color: Color(0xFF4CAF50)),
                                          const SizedBox(width: 4),
                                          Text(
                                            '返却期限: ${DateTime.now().add(Duration(days: 14)).toLocal().toString().split(' ')[0]}',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: Color(0xFF4CAF50),
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
                itemCount: books.length,
              ),
            ],
          );
        });
  }

  Future<List<Map<String, dynamic>>> _getReturnedBooks(
      List<Map<String, dynamic>> books) async {
    final res = await Supabase.instance.client
        .from('rent')
        .select('*, book:book_id(*)') // book を入れ子で取得
        .eq('user_id', books[0]['user_id'])
        .neq('rent_state', '完了')
        .not('returned_at', 'is', null);
    return List<Map<String, dynamic>>.from(res as List);
  }

  Future<void> _showBookDetails(
      Map<String, dynamic> book, BuildContext context) async {
    final url = proxiedUrl(book['thumbnail'] ?? '');
    final authors = book['authors'] as List? ?? [];
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(book['title'] ?? '不明なタイトル'),
        content: SingleChildScrollView(
          child: Column(
            children: [
              Image.network(url),
              Text('タイトル: ${book['title'] ?? '不明なタイトル'}'),
              Text('著者: ${authors.join(', ')}'),
              Text('出版社: ${book['publisher'] ?? '不明な出版社'}'),
              Text('出版日: ${book['publication_date'] ?? '不明な出版日'}'),
              Text('ISBN13: ${book['isbn13'] ?? '不明なISBN13'}'),
              Text('ISBN10: ${book['isbn10'] ?? '不明なISBN10'}'),
              TextButton(
                onPressed: () {
                  _showLostApplication(book, context);
                },
                child: const Text('紛失申請する'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showLostApplication(
      Map<String, dynamic> book, BuildContext context) async {
    showDialog(
        context: context,
        builder: (context) => Dialog(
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
                                const Color(0xFFF44336).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.warning_amber_rounded,
                            color: Color(0xFFF44336),
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            '紛失申請',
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

                    // 注意メッセージ
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFEBEE),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFFF44336).withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.info_outline,
                            color: Color(0xFFF44336),
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              '紛失申請をしますか？\nこの操作は取り消せません。',
                              style: TextStyle(
                                fontSize: 14,
                                color: Color(0xFFD32F2F),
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
                              Map<String, dynamic> bookRequest = {
                                'damage': '紛失',
                              };
                              try {
                                await Supabase.instance.client
                                    .from('rent')
                                    .update({
                                  'break_request': bookRequest,
                                }).eq('id', book['id']);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('紛失申請が完了しました')),
                                );
                              } catch (e) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('紛失申請に失敗しました: $e')),
                                );
                              } finally {
                                context.pop();
                                context.pop();
                              }
                            },
                            icon: const Icon(Icons.report_problem, size: 18),
                            label: const Text('紛失申請する'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFF44336),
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
            ));
  }

  Future<List<Map<String, dynamic>>> _loadRentedBooks() async {
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) return []; // 未ログイン/復帰直後は空で返す

    final rows = await Supabase.instance.client
        .from('rent')
        .select('*, book:book_id(*)') // book を入れ子で取得
        .eq('user_id', uid)
        .isFilter('returned_at', null)
        .isFilter('break_request', null);
    debugPrint('rows: $rows');

    return List<Map<String, dynamic>>.from(rows as List);
  }

  Future<String> _getLibraryName(String libraryId) async {
    final rows = await Supabase.instance.client
        .from('lib_data')
        .select('user_name')
        .eq('user_id', libraryId);
    return rows[0]['user_name'] as String;
  }
}
