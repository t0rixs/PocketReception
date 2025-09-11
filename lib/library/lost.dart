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
  List<Map<String, dynamic>> filteredBooks = [];
  bool isLoading = true;
  String? error;
  String searchQuery = '';
  String? selectedPublisher;
  String? selectedStatus;
  String sortBy = 'rented_at';
  bool sortAscending = false;

  // 出版社リスト
  List<String> publishers = [];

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

      final response = await Supabase.instance.client
          .from('rent')
          .select('''
            *,
            book:book_id(*)
          ''')
          .eq('book.owner_id', currentUser!.id)
          .not('break_request', 'is', null)
          .not('rent_state', 'is', null)
          .not('rent_state', 'is', '完了')
          .order('rented_at', ascending: false);

      setState(() {
        books = List<Map<String, dynamic>>.from(response);
        _updatePublishersList();
        _applyFilters();
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        error = e.toString();
        isLoading = false;
      });
    }
  }

  void _updatePublishersList() {
    final publisherSet = <String>{};
    for (final book in books) {
      final publisher = book['book']?['publisher'] as String?;
      if (publisher != null && publisher.isNotEmpty) {
        publisherSet.add(publisher);
      }
    }
    publishers = publisherSet.toList()..sort();
  }

  void _applyFilters() {
    filteredBooks = books.where((book) {
      // 検索クエリでフィルタ
      if (searchQuery.isNotEmpty) {
        final title = (book['book']?['title'] as String? ?? '').toLowerCase();
        final authors = ((book['book']?['authors'] as List?)?.join(', ') ?? '')
            .toLowerCase();
        final isbn = (book['book']?['isbn13'] as String? ?? '').toLowerCase();
        final query = searchQuery.toLowerCase();

        if (!title.contains(query) &&
            !authors.contains(query) &&
            !isbn.contains(query)) {
          return false;
        }
      }

      return true;
    }).toList();

    // ソート
    filteredBooks.sort((a, b) {
      dynamic aValue;
      dynamic bValue;

      switch (sortBy) {
        case 'title':
          aValue = a['book']?['title'];
          bValue = b['book']?['title'];
          break;
        case 'authors':
          aValue = a['book']?['authors'];
          bValue = b['book']?['authors'];
          break;
        case 'publisher':
          aValue = a['book']?['publisher'];
          bValue = b['book']?['publisher'];
          break;
        case 'book_id':
          aValue = a['book']?['title'];
          bValue = b['book']?['title'];
          break;
        case 'user_id':
          aValue = a['user_id'];
          bValue = b['user_id'];
          break;
        default:
          aValue = a[sortBy];
          bValue = b[sortBy];
      }

      if (aValue == null && bValue == null) return 0;
      if (aValue == null) return sortAscending ? -1 : 1;
      if (bValue == null) return sortAscending ? 1 : -1;

      int comparison;
      if (aValue is String && bValue is String) {
        comparison = aValue.compareTo(bValue);
      } else if (aValue is List && bValue is List) {
        comparison = aValue.join(', ').compareTo(bValue.join(', '));
      } else {
        comparison = aValue.toString().compareTo(bValue.toString());
      }

      return sortAscending ? comparison : -comparison;
    });
  }

  void _onSortChanged(String field) {
    setState(() {
      if (sortBy == field) {
        sortAscending = !sortAscending;
      } else {
        sortBy = field;
        sortAscending = true;
      }
      _applyFilters();
    });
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
            '総紛失/破損数: ${books.length}冊',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF4CAF50),
            ),
          ),
          const SizedBox(width: 16),
          Text(
            '表示中: ${filteredBooks.length}冊',
            style: const TextStyle(
              fontSize: 14,
              color: Colors.grey,
            ),
          ),
          const Spacer(),
          Text(
            '貸出中: ${filteredBooks.where((b) => b['rent_state'] == null).length}冊',
            style: const TextStyle(fontSize: 12, color: Colors.orange),
          ),
          const SizedBox(width: 12),
          Text(
            '返却処理中: ${filteredBooks.where((b) => b['rent_state'] != null && b['rent_state'] != '完了').length}冊',
            style: const TextStyle(fontSize: 12, color: Colors.orange),
          ),
          const SizedBox(width: 12),
          Text(
            '返却済み: ${filteredBooks.where((b) => b['rent_state'] == '完了').length}冊',
            style: const TextStyle(fontSize: 12, color: Color(0xFF4CAF50)),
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

    if (filteredBooks.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              '検索条件に一致する貸出がありません',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            SizedBox(height: 8),
            Text(
              'フィルター条件を変更してください',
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
                  itemCount: filteredBooks.length,
                  itemBuilder: (context, index) {
                    final book = filteredBooks[index];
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
          _buildHeaderCell('表紙', 60, null),
          _buildHeaderCell('書籍名', 200, 'book_id'),
          _buildHeaderCell('借りた人', 150, 'user_id'),
          _buildHeaderCell('紛失日', 120, 'returned_at'),
          _buildHeaderCell('状態', 80, null),
          _buildHeaderCell('申告者', 150, null),
        ],
      ),
    );
  }

  Widget _buildHeaderCell(String title, double width, String? sortField) {
    final isCurrentSort = sortBy == sortField;

    return Container(
      width: width,
      padding: const EdgeInsets.all(12),
      child: GestureDetector(
        onTap: sortField != null ? () => _onSortChanged(sortField) : null,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (sortField != null)
              Icon(
                isCurrentSort
                    ? (sortAscending
                        ? Icons.arrow_upward
                        : Icons.arrow_downward)
                    : Icons.sort,
                size: 16,
                color: isCurrentSort ? const Color(0xFF4CAF50) : Colors.grey,
              ),
          ],
        ),
      ),
    );
  }

  Future<Widget> _buildTableRow(Map<String, dynamic> book, int index) async {
    final isEven = index % 2 == 0;
    String reportUserId;
    if (book['break_request'] != null) {
      await Supabase.instance.client
          .from('user_data')
          .select('user_name')
          .eq('user_id', book['user_id'])
          .maybeSingle()
          .then((value) => value?['user_name']?.toString() ?? '');
    } else if (book['rent_state'] != null) {
      reportUserId = '図書館';
    }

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
              onTap: () => _showBookDetails(book),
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
              book['user_id']?.toString() ?? '',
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
              book['break_request']?['damage'] ?? '不明',
              style: const TextStyle(fontSize: 12),
            ),
            120,
          ),
          // 申告者
          _buildCell(
            Text(
              book['']?.toString() ?? '',
              style: const TextStyle(fontSize: 12),
            ),
            150,
          ),
        ],
      ),
    );
  }

  Widget _buildCell(Widget child, double width) {
    return Container(
      width: width,
      padding: const EdgeInsets.all(8),
      child: child,
    );
  }

  Future<void> _showBookDetails(Map<String, dynamic> book) async {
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
}
