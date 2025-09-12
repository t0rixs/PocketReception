import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pocket_reception/utils.dart';
import 'package:go_router/go_router.dart';

class LibraryReturnPage extends StatelessWidget {
  const LibraryReturnPage({super.key});

  Future<List<Map<String, dynamic>>> _loadLeft(BuildContext context) async {
    final c = Supabase.instance.client;

    // オーナー（ログインユーザ）が所有する本に紐づく、未チェック・未返却の貸出を JOIN で一発取得
    final rentsRaw = await c
        .from('rent')
        .select('''
          id, user_id, book_id, returned_at, front_cover, back_cover, shelf_location,
          book:book_id ( id, title, thumbnail, owner_id )
        ''')
        .eq('book.owner_id', c.auth.currentUser!.id)
        .isFilter('rent_state', null)
        .not('returned_at', 'is', null);

    return List<Map<String, dynamic>>.from(rentsRaw as List);
  }

  Future<List<Map<String, dynamic>>> _loadRight(BuildContext context) async {
    final c = Supabase.instance.client;
    final res = await c
        .from('rent')
        .select('''
          id, user_id, book_id, returned_at, front_cover, back_cover, shelf_location,
          book:book_id ( id, title, thumbnail, owner_id )
        ''')
        .eq('book.owner_id', c.auth.currentUser!.id)
        .not('rent_state', 'is', null)
        .not('rent_state', 'is', '完了')
        .not('returned_at', 'is', null);

    return List<Map<String, dynamic>>.from(res as List);
  }

  // 返却からの経過日を計算
  int calculateDaysSinceReturn(String? returnedAt) {
    if (returnedAt == null) return 0;
    try {
      final returnDate = DateTime.parse(returnedAt);
      final now = DateTime.now();
      final difference = now.difference(returnDate);
      return difference.inDays;
    } catch (e) {
      return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('返却処理の確認'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 1,
      ),
      backgroundColor: const Color(0xFFF5F5F5),
      body: Row(
        children: [
          _buildLeft(context),
          _buildRight(context),
        ],
      ),
    );
  }

  Widget _buildRight(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _loadRight(context),
      builder: (context, snap) {
        return Column(
          children: [
            for (final rentbook in snap.data ?? [])
              _buildHoldingCard(rentbook, context),
          ],
        );
      },
    );
  }

  Widget _buildHoldingCard(
      Map<String, dynamic> rentbook, BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(8),
      child: Row(
        children: [
          _buildThumbnail(rentbook['thumbnail']),
          Expanded(
            child: Column(
              children: [
                Text(rentbook['title']),
              ],
            ),
          ),
          _buildFinalButton(rentbook, context),
        ],
      ),
    );
  }

  Widget _buildFinalButton(
      Map<String, dynamic> rentbook, BuildContext context) {
    final c = Supabase.instance.client;
    return ElevatedButton(
      onPressed: () {
        AlertDialog(
          content: SizedBox(
            width: 400,
            height: 400,
            child: Text('本の状態は正常ですか？'),
          ),
          actions: [
            ElevatedButton(
              onPressed: () async {
                await c
                    .from('rent')
                    .update({'rent_state': '完了'}).eq('id', rentbook['id']);
                context.pop();
              },
              child: const Text('問題なし'),
            ),
          ],
        );
      },
      child: const Text('処理開始'),
    );
  }

  Widget _buildLeft(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _loadLeft(context),
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(
            child: CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF4CAF50)),
            ),
          );
        }
        if (snap.hasError) {
          return Center(
            child: Container(
              padding: const EdgeInsets.all(20),
              margin: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, color: Colors.red, size: 48),
                  const SizedBox(height: 16),
                  Text(
                    '読み込みエラー',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.red,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('${snap.error}'),
                ],
              ),
            ),
          );
        }
        final rentbooks = snap.data ?? [];
        debugPrint('rentbooks: $rentbooks');
        if (rentbooks.isEmpty) {
          return Center(
            child: Container(
              padding: const EdgeInsets.all(40),
              margin: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.assignment_turned_in,
                    size: 64,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '返却処理対象データなし',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '現在、返却確認が必要な本はありません',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[500],
                    ),
                  ),
                ],
              ),
            ),
          );
        }
        return _buildContent(rentbooks);
      },
    );
  }

  Widget _buildContent(List<Map<String, dynamic>> rentbooks) {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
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
          // ヘッダー情報
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF4CAF50).withValues(alpha: 0.1),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.assignment_return,
                  color: Color(0xFF4CAF50),
                  size: 24,
                ),
                const SizedBox(width: 12),
                Text(
                  '返却確認待ち: ${rentbooks.length}件',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF4CAF50),
                  ),
                ),
              ],
            ),
          ),
          // テーブル
          Expanded(
            child: Align(
              alignment: Alignment.topLeft,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: 900, // 固定幅
                  child: Column(
                    children: [
                      _buildTableHeader(),
                      Expanded(
                        child: ListView.builder(
                          itemCount: rentbooks.length,
                          itemBuilder: (context, index) {
                            final rent = rentbooks[index];
                            final book = (rent['book'] as Map?)
                                    ?.cast<String, dynamic>() ??
                                const {};
                            final thumbnail =
                                book['thumbnail'] as String? ?? '';
                            final title = book['title'] as String? ?? '';
                            return _buildTableRow(
                                rent, index, context, thumbnail, title);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTableHeader() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF4CAF50).withValues(alpha: 0.15),
        border: Border(bottom: BorderSide(color: Colors.grey[300]!)),
      ),
      child: Row(
        children: [
          _buildHeaderCell('表紙', 80),
          _buildHeaderCell('タイトル', 250),
          _buildHeaderCell('返却からの経過日', 120),
          _buildHeaderCell('ユーザー名', 200),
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

  Widget _buildTableRow(Map<String, dynamic> rentbook, int index,
      BuildContext context, String thumbnail, String title) {
    final isEven = index % 2 == 0;
    final daysSinceReturn = calculateDaysSinceReturn(rentbook['returned_at']);

    return FutureBuilder<String>(
        future: Supabase.instance.client
            .from('user_data')
            .select('user_name')
            .eq('user_id', rentbook['user_id'])
            .maybeSingle()
            .then((value) => value?['user_name']?.toString() ?? ''),
        builder: (context, snapshot) {
          return Container(
            decoration: BoxDecoration(
              color: isEven ? Colors.white : const Color(0xFFFAFAFA),
              border: Border(bottom: BorderSide(color: Colors.grey[200]!)),
            ),
            child: Row(
              children: [
                // 表紙
                _buildCell(
                  _buildThumbnail(thumbnail),
                  80,
                ),
                // タイトル
                _buildCell(
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w500),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  250,
                ),
                // 返却からの経過日
                _buildCell(
                  Text(
                    '${daysSinceReturn}日',
                    style: TextStyle(
                      fontSize: 14,
                      color: daysSinceReturn > 7 ? Colors.red : Colors.black87,
                      fontWeight: daysSinceReturn > 7
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                  120,
                ),

                // ユーザー名
                _buildCell(
                  Text(
                    snapshot.data ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  200,
                ),
                // 返却処理開始ボタン
                _buildCell(
                  ElevatedButton.icon(
                    onPressed: () {
                      context.push('/lib/return/process', extra: rentbook);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4CAF50),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                      elevation: 2,
                    ),
                    icon: const Icon(Icons.check_circle, size: 16),
                    label: const Text(
                      '処理開始',
                      style:
                          TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                    ),
                  ),
                  150,
                ),
              ],
            ),
          );
        });
  }

  Widget _buildCell(Widget child, double width) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(8),
      child: child,
    );
  }

  Widget _buildThumbnail(String? thumbnail) {
    if (thumbnail != null && thumbnail.isNotEmpty) {
      return Container(
        width: 40,
        height: 50,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(4),
          color: Colors.grey[300],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: Image.network(
            proxiedUrl(thumbnail),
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
      );
    } else {
      return Container(
        width: 40,
        height: 50,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(4),
          color: Colors.grey[300],
        ),
        child: const Icon(Icons.book, size: 20),
      );
    }
  }
}

class LibraryReturnProcessPage extends StatefulWidget {
  LibraryReturnProcessPage({super.key, required this.rentbook});
  final Map<String, dynamic> rentbook;

  @override
  State<LibraryReturnProcessPage> createState() =>
      _LibraryReturnProcessPageState();
}

class _LibraryReturnProcessPageState extends State<LibraryReturnProcessPage> {
  final c = Supabase.instance.client;
  int page = 1;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: appBar(context, const Text('返却処理')) as PreferredSizeWidget,
      body: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              (page > 1)
                  ? GestureDetector(
                      onTap: () {
                        setState(() {
                          page--;
                        });
                      },
                      child: Container(
                        width: 100,
                        height: 100,
                        child: const Icon(Icons.arrow_back_ios),
                      ),
                    )
                  : const SizedBox(
                      width: 100,
                      height: 100,
                    ),
              Container(
                width: 400,
                child: Image.network(c.storage
                    .from('public_bucket')
                    .getPublicUrl(widget.rentbook[page == 1
                            ? 'front_cover'
                            : page == 2
                                ? 'back_cover'
                                : 'shelf_location'] ??
                        '')),
              ),
              (page < 3)
                  ? GestureDetector(
                      onTap: () {
                        setState(() {
                          page++;
                        });
                      },
                      child: Container(
                        width: 100,
                        height: 100,
                        child: const Icon(Icons.arrow_forward_ios),
                      ),
                    )
                  : const SizedBox(
                      width: 100,
                      height: 100,
                    ),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              ElevatedButton(
                  onPressed: () async {
                    await c.from('rent').update({'rent_state': '完了'}).eq(
                        'id', widget.rentbook['id']);
                    context.go(
                        '/lib/return?ts=${DateTime.now().millisecondsSinceEpoch}');
                  },
                  child: const Text('返却処理を完了する')),
              ElevatedButton(
                  onPressed: () {
                    showDialog(
                        context: context,
                        builder: (context) =>
                            _holdingReturn(widget.rentbook['shelf_location']));
                  },
                  child: const Text('保留する')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _holdingReturn(String picture) {
    String reason = '';
    return AlertDialog(
      content: SizedBox(
        width: 400,
        height: 400,
        child: TextField(
          decoration: InputDecoration(
            hintText: '保留理由を入力してください',
            border: OutlineInputBorder(),
          ),
          onChanged: (value) {
            setState(() {
              reason = value;
            });
          },
          autofocus: true,
        ),
      ),
      actions: [
        ElevatedButton(
            onPressed: () async {
              await c.from('rent').update({'rent_state': reason}).eq(
                  'id', widget.rentbook['id']);
              context.pop();
              context.pushReplacement(
                  '/lib/return?ts=${DateTime.now().millisecondsSinceEpoch}');
            },
            child: const Text('OK')),
      ],
    );
  }
}
