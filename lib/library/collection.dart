import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pocket_reception/user/rent.dart';
import 'package:go_router/go_router.dart';

class CollectionPage extends StatefulWidget {
  const CollectionPage({super.key});

  @override
  State<CollectionPage> createState() => _CollectionPageState();
}

class _CollectionPageState extends State<CollectionPage> {
  List<Map<String, dynamic>> books = [];
  List<Map<String, dynamic>> filteredBooks = [];
  bool isLoading = true;
  String? error;

  // フィルタリング用
  String searchQuery = '';
  String? selectedPublisher;
  String? selectedStatus;
  String sortBy = 'created_at';
  bool sortAscending = false;

  // 出版社リスト
  List<String> publishers = [];

  @override
  void initState() {
    super.initState();
    _loadBooks();
  }

  Future<void> _loadBooks() async {
    try {
      setState(() {
        isLoading = true;
        error = null;
      });

      // 現在ログインしている図書館のIDを取得
      final currentUser = Supabase.instance.client.auth.currentUser;
      if (currentUser == null) {
        throw Exception('ログインしていません');
      }

      final response = await Supabase.instance.client
          .from('book')
          .select()
          .eq('owner_id', currentUser.id) // 現在の図書館の書籍のみ取得
          .order('created_at', ascending: false);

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
      final publisher = book['publisher'] as String?;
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
        final title = (book['title'] as String? ?? '').toLowerCase();
        final authors =
            ((book['authors'] as List?)?.join(', ') ?? '').toLowerCase();
        final isbn = (book['isbn13'] as String? ?? '').toLowerCase();
        final query = searchQuery.toLowerCase();

        if (!title.contains(query) &&
            !authors.contains(query) &&
            !isbn.contains(query)) {
          return false;
        }
      }

      // 出版社でフィルタ
      if (selectedPublisher != null) {
        if (book['publisher'] != selectedPublisher) {
          return false;
        }
      }

      // 状態でフィルタ
      if (selectedStatus != null) {
        final isBroke = book['is_broke'] == true;
        if (selectedStatus == '正常' && isBroke) return false;
        if (selectedStatus == '破損' && !isBroke) return false;
      }

      return true;
    }).toList();

    // ソート
    filteredBooks.sort((a, b) {
      dynamic aValue = a[sortBy];
      dynamic bValue = b[sortBy];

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

  void _onSearchChanged(String query) {
    setState(() {
      searchQuery = query;
      _applyFilters();
    });
  }

  void _onPublisherChanged(String? publisher) {
    setState(() {
      selectedPublisher = publisher;
      _applyFilters();
    });
  }

  void _onStatusChanged(String? status) {
    setState(() {
      selectedStatus = status;
      _applyFilters();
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('蔵書一覧'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadBooks,
          ),
        ],
      ),
      body: Column(
        children: [
          _buildFilterPanel(),
          _buildStatsPanel(),
          Expanded(
            child: _buildContent(),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterPanel() {
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        border: Border(bottom: BorderSide(color: Colors.grey[300]!)),
      ),
      child: Column(
        children: [
          // 検索バー
          TextField(
            onChanged: _onSearchChanged,
            decoration: InputDecoration(
              hintText: 'タイトル、著者、ISBNで検索...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: Colors.grey[300]!),
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
          ),
          const SizedBox(height: 12),
          // フィルターオプション
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                // 出版社フィルター
                Container(
                  margin: const EdgeInsets.only(right: 12),
                  child: DropdownButton<String>(
                    hint: const Text('出版社'),
                    value: selectedPublisher,
                    items: [
                      const DropdownMenuItem<String>(
                        value: null,
                        child: Text('すべての出版社'),
                      ),
                      ...publishers.map((publisher) => DropdownMenuItem<String>(
                            value: publisher,
                            child: Text(publisher),
                          )),
                    ],
                    onChanged: _onPublisherChanged,
                  ),
                ),
                // 状態フィルター
                Container(
                  margin: const EdgeInsets.only(right: 12),
                  child: DropdownButton<String>(
                    hint: const Text('状態'),
                    value: selectedStatus,
                    items: const [
                      DropdownMenuItem<String>(
                        value: null,
                        child: Text('すべての状態'),
                      ),
                      DropdownMenuItem<String>(
                        value: '正常',
                        child: Text('正常'),
                      ),
                      DropdownMenuItem<String>(
                        value: '破損',
                        child: Text('破損'),
                      ),
                    ],
                    onChanged: _onStatusChanged,
                  ),
                ),
                // クリアボタン
                ElevatedButton.icon(
                  onPressed: () {
                    setState(() {
                      searchQuery = '';
                      selectedPublisher = null;
                      selectedStatus = null;
                      _applyFilters();
                    });
                  },
                  icon: const Icon(Icons.clear),
                  label: const Text('クリア'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey[200],
                    foregroundColor: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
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
            '総蔵書数: ${books.length}冊',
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
            '正常: ${filteredBooks.where((b) => b['is_broke'] != true).length}冊',
            style: const TextStyle(fontSize: 12, color: Color(0xFF4CAF50)),
          ),
          const SizedBox(width: 12),
          Text(
            '破損: ${filteredBooks.where((b) => b['is_broke'] == true).length}冊',
            style: const TextStyle(fontSize: 12, color: Colors.orange),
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
            Text('蔵書データを読み込み中...'),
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
              onPressed: _loadBooks,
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
              '蔵書がありません',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            SizedBox(height: 8),
            Text(
              '本を登録してください',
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
              '検索条件に一致する本がありません',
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
      onRefresh: _loadBooks,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Container(
          width: MediaQuery.of(context).size.width * 1.3, // テーブル幅を調整
          child: Column(
            children: [
              _buildTableHeader(),
              Expanded(
                child: ListView.builder(
                  itemCount: filteredBooks.length,
                  itemBuilder: (context, index) {
                    final book = filteredBooks[index];
                    return _buildTableRow(book, index);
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
        color: const Color(0xFF4CAF50).withOpacity(0.1),
        border: Border(bottom: BorderSide(color: Colors.grey[300]!)),
      ),
      child: Row(
        children: [
          _buildHeaderCell('表紙', 60, 'thumbnail'),
          _buildHeaderCell('タイトル', 200, 'title'),
          _buildHeaderCell('著者', 150, 'authors'),
          _buildHeaderCell('出版社', 120, 'publisher'),
          _buildHeaderCell('出版日', 100, 'published_at'),
          _buildHeaderCell('状態', 80, 'is_broke'),
          _buildHeaderCell('登録日', 100, 'created_at'),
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

  Widget _buildTableRow(Map<String, dynamic> book, int index) {
    final isEven = index % 2 == 0;

    return Container(
      decoration: BoxDecoration(
        color: isEven ? Colors.white : Colors.grey[50],
        border: Border(bottom: BorderSide(color: Colors.grey[200]!)),
      ),
      child: Row(
        children: [
          _buildCell(
            GestureDetector(
              onTap: () => _showBookDetails(book),
              child: book['thumbnail'] != null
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
                          proxiedUrl(book['thumbnail']),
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
          _buildCell(
            Text(
              book['title'] ?? '不明なタイトル',
              style: const TextStyle(fontWeight: FontWeight.w500),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            200,
          ),
          _buildCell(
            Text(
              (book['authors'] as List?)?.join(', ') ?? '',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            150,
          ),
          _buildCell(
            Text(
              book['publisher'] ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            120,
          ),
          _buildCell(
            Text(
              book['published_at'] ?? '',
              style: const TextStyle(fontSize: 12),
            ),
            100,
          ),
          _buildCell(
            GestureDetector(
              onTap: () => _toggleBookStatus(book),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: book['is_broke'] == true
                      ? Colors.orange
                      : const Color(0xFF4CAF50),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  book['is_broke'] == true ? '破損' : '正常',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            80,
          ),
          _buildCell(
            Text(
              book['created_at']?.toString().split('T').first ?? '',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            100,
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
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(book['title'] ?? '不明なタイトル'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (book['thumbnail'] != null) ...[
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
                        proxiedUrl(book['thumbnail']),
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
              _buildDetailRow('ISBN13', book['isbn13']),
              _buildDetailRow('ISBN10', book['isbn10']),
              _buildDetailRow('著者', (book['authors'] as List?)?.join(', ')),
              _buildDetailRow('出版社', book['publisher']),
              _buildDetailRow('出版日', book['published_at']),
              _buildDetailRow('登録日', book['created_at']),
              _buildDetailRow(
                '状態',
                book['is_broke'] == true ? '破損' : '正常',
              ),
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

  Future<void> _toggleBookStatus(Map<String, dynamic> book) async {
    try {
      final currentStatus = book['is_broke'];
      final newStatus = currentStatus != true; // null または false の場合は true に

      await Supabase.instance.client
          .from('book')
          .update({'is_broke': newStatus}).eq('id', book['id']);

      // ローカルデータを即座に更新
      setState(() {
        book['is_broke'] = newStatus;
        _applyFilters(); // フィルターを再適用
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            newStatus ? '破損状態に変更しました' : '正常状態に変更しました',
          ),
          backgroundColor: newStatus ? Colors.orange : const Color(0xFF4CAF50),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('状態の変更に失敗しました: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
