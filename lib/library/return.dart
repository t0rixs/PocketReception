import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pocket_reception/utils.dart';

class LibraryReturnPage extends StatelessWidget {
  const LibraryReturnPage({super.key});

  Future<List<Map<String, dynamic>>> _load() async {
    final c = Supabase.instance.client;
    final uid = c.auth.currentUser!.id;

    // 返却済みの貸出データを取得（返却処理対象）
    final rentsRaw = await c
        .from('rent')
        .select()
        .eq('book.owner_id', uid)
        .eq('is_checked', false)
        .not('returned_at', 'is', null);

    return List<Map<String, dynamic>>.from(rentsRaw as List);
  }

  // 返却からの経過日を計算
  int _calculateDaysSinceReturn(String? returnedAt) {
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
      appBar: AppBar(title: const Text('返却処理の確認')),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _load(),
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(child: Text('読み込みエラー: ${snap.error}'));
          }
          final rentbooks = snap.data ?? [];
          debugPrint('rentbooks: $rentbooks');
          if (rentbooks.isEmpty) {
            return const Center(child: Text('返却処理対象データなし'));
          }
          return _buildContent(rentbooks);
        },
      ),
    );
  }

  Widget _buildContent(List<Map<String, dynamic>> rentbooks) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Container(
        width: 900, // 固定幅
        child: Column(
          children: [
            _buildTableHeader(),
            Expanded(
              child: ListView.builder(
                itemCount: rentbooks.length,
                itemBuilder: (context, index) {
                  final rentbook = rentbooks[index];
                  return _buildTableRow(rentbook, index);
                },
              ),
            ),
          ],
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
        ),
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget _buildTableRow(Map<String, dynamic> rentbook, int index) {
    final isEven = index % 2 == 0;
    final bookData = Supabase.instance.client
        .from('book')
        .select('*')
        .eq('id', rentbook['book_id'])
        .single()
        .then((value) {
      final userData = Supabase.instance.client
          .from('user_data')
          .select('user_name')
          .eq('id', rentbook['user_id'])
          .single()
          .then((userName) {
        final daysSinceReturn =
            _calculateDaysSinceReturn(rentbook['returned_at']);

        return Container(
          decoration: BoxDecoration(
            color: isEven ? Colors.white : Colors.grey[50],
            border: Border(bottom: BorderSide(color: Colors.grey[200]!)),
          ),
          child: Row(
            children: [
              // 表紙
              _buildCell(
                _buildThumbnail(value['thumbnail']),
                80,
              ),
              // タイトル
              _buildCell(
                Text(
                  value['title'] ?? '不明なタイトル',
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
                  userName['user_name']?.toString() ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                200,
              ),
              // 返却処理開始ボタン
              _buildCell(
                ElevatedButton(
                  onPressed: () {
                    // TODO: 返却処理画面への遷移を実装
                    // context.go('/lib/return/process/${book['id']}');
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4CAF50),
                    foregroundColor: Colors.white,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  ),
                  child: const Text(
                    '処理開始',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
                150,
              ),
            ],
          ),
        );
      });
    });
    return Center(child: CircularProgressIndicator());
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
