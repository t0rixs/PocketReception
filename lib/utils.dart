import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pocket_reception/user/home.dart';
import 'package:pocket_reception/login.dart';
import 'package:pocket_reception/signup.dart';
import 'package:pocket_reception/user/rent.dart' as user_rent;
import 'package:pocket_reception/user/return.dart';
import 'package:pocket_reception/user/mypage.dart';
import 'package:pocket_reception/library/rent.dart';
import 'package:pocket_reception/library/return.dart';
import 'package:pocket_reception/library/lost.dart';
import 'package:pocket_reception/library/entry.dart';
import 'package:pocket_reception/library/collection.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pocket_reception/provider.dart';

/// --- Common book item renderers ------------------------------------------------

Widget myBookList(Map<String, dynamic> book) => bookListTemplate(book, 'my');

Widget rentBookList(Map<String, dynamic> book) =>
    bookListTemplate(book, 'rent');

Widget bookListTemplate(Map<String, dynamic> book, String type) {
  return Card(
    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    elevation: 2,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(color: const Color(0xFF4CAF50).withValues(alpha: 0.3)),
    ),
    child: SizedBox(
      height: 120,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.all(12),
            child: SizedBox(
              width: 76,
              height: 96,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Color(0xFF4CAF50),
                ),
                child: Icon(Icons.book, color: Colors.white, size: 32),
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
                      ),
                      const SizedBox(height: 4),
                      Text(
                        (book['authors'] as List?)?.join(', ') ?? '',
                        style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF4CAF50).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: const Color(0xFF4CAF50).withValues(alpha: 0.2),
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.access_time,
                            size: 16, color: Color(0xFF4CAF50)),
                        SizedBox(width: 4),
                        Text('返却期限: 2025-09-05',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF4CAF50),
                              fontWeight: FontWeight.w500,
                            )),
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
  );
}

/// --- Router --------------------------------------------------------------------

final router = GoRouter(
  initialLocation: '/login',
  // ここでは最小構成として常に遷移許可。必要なら元の認証リダイレクトを戻す。
  redirect: (context, state) => null,
  routes: [
    // 図書館セクションを ShellRoute でラップ
    ShellRoute(
      builder: (context, state, child) {
        // v14 では現在の場所は state.uri から取得
        final path = state.uri.path;
        final selectedIndex = path.startsWith('/lib/rent')
            ? 1
            : path.startsWith('/lib/return')
                ? 2
                : path.startsWith('/lib/lost')
                    ? 3
                    : path.startsWith('/lib/entry')
                        ? 4
                        : 0; // /lib
        return LibraryShell(selectedIndex: selectedIndex, child: child);
      },
      routes: [
        GoRoute(path: '/lib', builder: (_, __) => CollectionPage()),
        GoRoute(path: '/lib/rent', builder: (_, __) => LibraryRentPage()),
        GoRoute(
            path: '/lib/return', builder: (_, __) => const LibraryReturnPage()),
        GoRoute(path: '/lib/lost', builder: (_, __) => const LibraryLostPage()),
        GoRoute(path: '/lib/entry', builder: (_, __) => EntryPage()),
        GoRoute(
            path: '/lib/entry/scanner',
            builder: (_, __) => LibraryBookScanner()),
        GoRoute(
            path: '/lib/entry/final-entry',
            builder: (_, __) => FinalEntryPage()),
      ],
    ),

    // ユーザーセクション
    GoRoute(path: '/user', builder: (_, __) => const UserHomeScreen()),
    GoRoute(path: '/user/rent', builder: (_, __) => user_rent.RentScreen()),
    GoRoute(path: '/user/return', builder: (_, __) => const ReturnScreen()),
    GoRoute(path: '/user/mypage', builder: (_, __) => const MypageScreen()),
    GoRoute(
        path: '/user/rent/scanner',
        builder: (_, __) => user_rent.BookScanner()),
    GoRoute(
        path: '/user/rent/final-rent',
        builder: (_, __) => user_rent.FinalRentScreen()),

    // 認証
    GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
    GoRoute(path: '/signup', builder: (_, __) => const SignupScreen()),
  ],
);

/// --- Shell (左サイドの NavigationRail を共通化) --------------------------------

class LibraryShell extends StatelessWidget {
  const LibraryShell(
      {super.key, required this.selectedIndex, required this.child});
  final int selectedIndex;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Column(
          children: [
            Expanded(
              child: NavigationRail(
                labelType: NavigationRailLabelType.all,
                selectedIndex: selectedIndex,
                onDestinationSelected: (i) {
                  const routes = [
                    '/lib',
                    '/lib/rent',
                    '/lib/return',
                    '/lib/lost',
                    '/lib/entry'
                  ];
                  context.go(routes[i]);
                },
                destinations: const [
                  NavigationRailDestination(
                      icon: Icon(Icons.book), label: Text('蔵書確認')),
                  NavigationRailDestination(
                      icon: Icon(Icons.book), label: Text('貸出履歴')),
                  NavigationRailDestination(
                      icon: Icon(Icons.assignment_return),
                      label: Text('返却処理の確認')),
                  NavigationRailDestination(
                      icon: Icon(Icons.book), label: Text('紛失/破損の確認')),
                  NavigationRailDestination(
                      icon: Icon(Icons.book), label: Text('蔵書登録')),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: IconButton(
                onPressed: () async {
                  await Supabase.instance.client.auth.signOut();
                  if (context.mounted) {
                    context.go('/login');
                  }
                },
                icon: const Icon(Icons.logout),
                tooltip: 'ログアウト',
              ),
            ),
          ],
        ),
        const VerticalDivider(thickness: 1, width: 1),
        Expanded(
          child: child,
        ),
      ],
    );
  }
}

String proxiedUrl(String original) {
  final base = "https://ifxkwijtqmkgcsxvgxqv.functions.supabase.co/books-proxy";
  return "$base?url=${Uri.encodeComponent(original.replaceFirst('http://', 'https://'))}";
}

/// テーブルカラム定義モデル
class TableColumnSpec {
  final String key; // e.g. 'thumbnail', 'title'
  final String label; // e.g. '表紙', 'タイトル'
  final double width; // e.g. 120
  final bool sortable; // whether this column is sortable

  const TableColumnSpec({
    required this.key,
    required this.label,
    required this.width,
    this.sortable = true,
  });
}

class BookTable extends StatefulWidget {
  BookTable({super.key, required this.tableProperty, required this.table});
  final List<Map<String, dynamic>> tableProperty;
  final String table;

  @override
  State<BookTable> createState() => BookTableState();
}

class BookTableState extends State<BookTable> {
  @override
  void initState() {
    super.initState();
    // rentテーブルの場合はソートキーを調整
    if (widget.table == 'rent') {
      sortBy = 'created_at'; // rentテーブルのデフォルトソート
    }
    // 初回ロード
    loadBooks(widget.table);
  }

  // フィルタリング用
  Future<void> loadBooks(String table) async {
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
      List<Map<String, dynamic>> response = [];
      if (table == 'book') {
        response = await Supabase.instance.client
            .from('book')
            .select()
            .eq('owner_id', currentUser.id) // 現在の図書館の書籍のみ取得
            .order('created_at', ascending: false);
      } else if (table == 'rent') {
        final raw = await Supabase.instance.client
            .from('rent')
            .select('''
              id,
              rent_at,
              due_at,
              returned_at,
              is_checked,
              user_id,
              created_at,
              book:book_id(
                title,
                authors,
                publisher,
                thumbnail,
                owner_id,
                isbn13,
                isbn10,
                published_at,
                created_at
              ),
              user:user_id(name, email)
            ''')
            .eq('book.owner_id', currentUser.id)
            .order('created_at', ascending: false);

        // フラット化してテーブルキーに合わせる
        response = List<Map<String, dynamic>>.from((raw as List).map((r) => {
              'id': r['id'],
              'thumbnail': r['book']?['thumbnail'],
              'title': r['book']?['title'],
              'authors': r['book']?['authors'],
              'publisher': r['book']?['publisher'],
              'isbn13': r['book']?['isbn13'],
              'isbn10': r['book']?['isbn10'],
              'published_at': r['book']?['published_at'],
              // rent 固有
              'rent_at': r['rent_at'],
              'due_at': r['due_at'],
              'returned_at': r['returned_at'],
              'is_checked': r['is_checked'] == true,
              'user_id': r['user_id'],
              'user_name': r['user']?['name'],
              'created_at': r['created_at'],
            }));
      }

      setState(() {
        books = List<Map<String, dynamic>>.from(response);
        updatePublishersList();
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

  List<Map<String, dynamic>> books = [];
  List<Map<String, dynamic>> filteredBooks = [];
  bool isLoading = true;
  String? error;
  String searchQuery = '';
  String? selectedPublisher;
  String? selectedStatus;
  String sortBy = 'created_at';
  bool sortAscending = false;

  // 出版社リスト
  List<String> publishers = [];

  void updatePublishersList() {
    final publisherSet = <String>{};
    for (final b in books) {
      final publisher = b['publisher'] as String?;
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
        final q = searchQuery.toLowerCase();
        final title = (book['title'] ?? '').toString().toLowerCase();
        final authors =
            (book['authors'] as List?)?.join(', ').toLowerCase() ?? '';
        final isbn = (book['isbn13'] ?? '').toString().toLowerCase();
        final user = (book['user_name'] ?? '').toString().toLowerCase();

        if (!title.contains(q) &&
            !authors.contains(q) &&
            !isbn.contains(q) &&
            !user.contains(q)) {
          return false;
        }
      }

      // 出版社でフィルタ
      if (selectedPublisher != null) {
        if (book['publisher'] != selectedPublisher) return false;
      }

      // 状態でフィルタ
      if (selectedStatus != null) {
        if (widget.table == 'rent') {
          final isChecked = book['is_checked'] == true;
          if (selectedStatus == '返却済み' && !isChecked) return false;
          if (selectedStatus == '貸出中' && isChecked) return false;
        } else {
          final isBroke = book['is_broke'] == true;
          if (selectedStatus == '正常' && isBroke) return false;
          if (selectedStatus == '破損' && !isBroke) return false;
        }
      }

      return true;
    }).toList();

    // ソート
    filteredBooks.sort((a, b) {
      dynamic aValue;
      dynamic bValue;

      if (widget.table == 'rent') {
        switch (sortBy) {
          case 'title':
          case 'authors':
          case 'publisher':
          case 'rent_at':
          case 'due_at':
          case 'returned_at':
          case 'created_at':
          case 'user_name':
          case 'is_checked':
            aValue = a[sortBy];
            bValue = b[sortBy];
            break;
          case 'book_id': // 互換: 書籍名表示用
            aValue = a['title'];
            bValue = b['title'];
            break;
          case 'user_id': // 互換: ユーザー名優先
            aValue = a['user_name'] ?? a['user_id'];
            bValue = b['user_name'] ?? b['user_id'];
            break;
          default:
            aValue = a[sortBy];
            bValue = b[sortBy];
        }
      } else {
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

  void onSearchChanged(String query) {
    setState(() {
      searchQuery = query;
      _applyFilters();
    });
  }

  void onPublisherChanged(String? publisher) {
    setState(() {
      selectedPublisher = publisher;
      _applyFilters();
    });
  }

  void onStatusChanged(String? status) {
    setState(() {
      selectedStatus = status;
      _applyFilters();
    });
  }

  void onSortChanged(String field) {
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
        buildTableHeader(context),
        Expanded(
          child: ListView.builder(
            itemCount: filteredBooks.length,
            itemBuilder: (context, index) {
              final book = filteredBooks[index];
              return buildTableRow(book, index, context);
            },
          ),
        ),
      ],
    );
  }

  Widget buildTableHeader(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF4CAF50).withValues(alpha: 0.1),
        border: Border(bottom: BorderSide(color: Colors.grey[300]!)),
      ),
      child: Row(
        children: [
          for (final col in widget.tableProperty)
            _buildHeaderCell(col['label'], col['key'], col['width']),
        ],
      ),
    );
  }

  Widget _buildHeaderCell(String title, String? sortField, double width) {
    final isCurrentSort = sortBy == sortField;
    return Container(
      width: width,
      padding: const EdgeInsets.all(12),
      child: GestureDetector(
        onTap: sortField != null ? () => onSortChanged(sortField) : null,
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

  Widget buildTableRow(
      Map<String, dynamic> book, int index, BuildContext context) {
    final isEven = index % 2 == 0;
    return Container(
      decoration: BoxDecoration(
        color: isEven ? Colors.white : Colors.grey[50],
        border: Border(bottom: BorderSide(color: Colors.grey[200]!)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final col in widget.tableProperty) _buildCell(book, col),
          ],
        ),
      ),
    );
  }

  Widget _buildCell(Map<String, dynamic> book, Map<String, dynamic> col) {
    final key = col['key'];
    final width = col['width'];

    if (key == 'created_at') {
      return Container(
        width: width,
        padding: const EdgeInsets.all(8),
        child: Text(
          (book['created_at']?.toString() ?? '').split('T').first,
          style: const TextStyle(fontSize: 12, color: Colors.grey),
        ),
      );
    }

    if (key == 'is_broke') {
      final isBroke = book['is_broke'] == true;
      return Container(
        width: width,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: isBroke ? Colors.orange : const Color(0xFF4CAF50),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          isBroke ? '破損' : '正常',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
          overflow: TextOverflow.ellipsis,
        ),
      );
    }

    if (key == 'authors') {
      return Container(
        width: width,
        padding: const EdgeInsets.all(8),
        child: Text(
          (book['authors'] as List?)?.join(', ') ?? '',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      );
    }

    if (key == 'rent_at' || key == 'due_at' || key == 'returned_at') {
      final v = book[key];
      return Container(
        width: width,
        padding: const EdgeInsets.all(8),
        child: Text(
          v != null ? v.toString().split('T').first : '',
          style: const TextStyle(fontSize: 12),
        ),
      );
    }

    if (key == 'book_id') {
      final title = Supabase.instance.client
          .from('book')
          .select('title')
          .eq('id', book['book_id'])
          .toString();

      return Container(
        width: width,
        padding: const EdgeInsets.all(8),
        child: Text(
          title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      );
    }

    if (key == 'user_id') {
      final userName = Supabase.instance.client
          .from('user_data')
          .select('user_name')
          .eq('id', book['user_id'])
          .toString();

      return Container(
        width: width,
        padding: const EdgeInsets.all(8),
        child: Text(
          userName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      );
    }

    if (key == 'is_checked') {
      final isChecked = book['is_checked'] == true;
      return Container(
        width: width,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: isChecked ? const Color(0xFF4CAF50) : Colors.orange,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            isChecked ? '返却済み' : '貸出中',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      );
    }

    if (key == 'thumbnail') {
      final thumb = book['thumbnail'];
      return Container(
        width: width,
        padding: const EdgeInsets.all(8),
        child: GestureDetector(
          onTap: () => showBookDetails(book, context),
          child: thumb != null && thumb.toString().isNotEmpty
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
                      proxiedUrl(thumb),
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
      );
    }

    return Container(
      width: width,
      padding: const EdgeInsets.all(8),
      child: Text(
        (book[key] ?? '').toString(),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

Future<void> showBookDetails(
    Map<String, dynamic> book, BuildContext context) async {
  // rent（フラット化済み）は rent_at を持つ
  final bool isRentRow = book.containsKey('rent_at');
  final Map<String, dynamic> bookData =
      isRentRow ? book : (book['book'] ?? book);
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
            buildDetailRow('ISBN13', bookData['isbn13']),
            buildDetailRow('ISBN10', bookData['isbn10']),
            buildDetailRow('著者', (bookData['authors'] as List?)?.join(', ')),
            buildDetailRow('出版社', bookData['publisher']),
            buildDetailRow('出版日', bookData['published_at']),
            buildDetailRow('登録日', bookData['created_at']),
            if (isRentRow) ...[
              const SizedBox(height: 8),
              const Text('貸出情報',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 8),
              buildDetailRow(
                  '借りた人', (book['user_name'] ?? book['user_id'])?.toString()),
              buildDetailRow(
                  '貸出日', book['rent_at']?.toString().split('T').first),
              buildDetailRow(
                  '返却予定日', book['due_at']?.toString().split('T').first),
              if (book['returned_at'] != null)
                buildDetailRow(
                    '返却日', book['returned_at'].toString().split('T').first),
              buildDetailRow(
                  '返却状態', book['is_checked'] == true ? '返却済み' : '貸出中'),
            ] else ...[
              buildDetailRow('状態', bookData['is_broke'] == true ? '破損' : '正常'),
            ]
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

Widget buildDetailRow(String label, String? value) {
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

Widget buildFilterPanel(BookTableProvider p, {String table = 'book'}) {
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
          onChanged: p.onSearchChanged,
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
                child: DropdownButton<String?>(
                  hint: const Text('出版社'),
                  value: p.publisher,
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('すべての出版社'),
                    ),
                    ...p.publishers
                        .map((publisher) => DropdownMenuItem<String?>(
                              value: publisher,
                              child: Text(publisher),
                            )),
                  ],
                  onChanged: p.onPublisherChanged,
                ),
              ),
              // 状態フィルター
              Container(
                margin: const EdgeInsets.only(right: 12),
                child: DropdownButton<String>(
                  hint: const Text('状態'),
                  value: p.status,
                  items: table == 'rent'
                      ? const [
                          DropdownMenuItem<String>(
                            value: null,
                            child: Text('すべての状態'),
                          ),
                          DropdownMenuItem<String>(
                            value: '貸出中',
                            child: Text('貸出中'),
                          ),
                          DropdownMenuItem<String>(
                            value: '返却済み',
                            child: Text('返却済み'),
                          ),
                        ]
                      : const [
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
                  onChanged: p.onStatusChanged,
                ),
              ),
              // クリアボタン
              ElevatedButton.icon(
                onPressed: () {
                  p.onSearchChanged('');
                  p.onPublisherChanged(null);
                  p.onStatusChanged(null);
                  p.applyFilters();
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

Widget buildStatsPanel(
    BookTableProvider p, List<Map<String, dynamic>> tableProperty,
    {String table = 'book'}) {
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
          table == 'rent'
              ? '総貸出数: ${p.books.length}冊'
              : '総蔵書数: ${p.books.length}冊',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF4CAF50),
          ),
        ),
        const SizedBox(width: 16),
        Text(
          '表示中: ${p.filteredBooks.length}冊',
          style: const TextStyle(
            fontSize: 14,
            color: Colors.grey,
          ),
        ),
        const Spacer(),
        if (table == 'rent') ...[
          Text(
            '貸出中: ${p.filteredBooks.where((b) => b['is_checked'] != true).length}冊',
            style: const TextStyle(fontSize: 12, color: Colors.orange),
          ),
          const SizedBox(width: 12),
          Text(
            '返却済み: ${p.filteredBooks.where((b) => b['is_checked'] == true).length}冊',
            style: const TextStyle(fontSize: 12, color: Color(0xFF4CAF50)),
          ),
        ] else ...[
          Text(
            '正常: ${p.filteredBooks.where((b) => b['is_broke'] != true).length}冊',
            style: const TextStyle(fontSize: 12, color: Color(0xFF4CAF50)),
          ),
          const SizedBox(width: 12),
          Text(
            '破損: ${p.filteredBooks.where((b) => b['is_broke'] == true).length}冊',
            style: const TextStyle(fontSize: 12, color: Colors.orange),
          ),
        ],
      ],
    ),
  );
}

Widget buildContent(BuildContext context, BookTableProvider p,
    List<Map<String, dynamic>> tableProperty, String table) {
  if (p.isLoading) {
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

  if (p.error != null) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error, size: 64, color: Colors.red),
          const SizedBox(height: 16),
          Text('エラーが発生しました'),
          const SizedBox(height: 8),
          Text(p.error!, style: const TextStyle(color: Colors.red)),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => p.loadBooks(),
            child: const Text('再読み込み'),
          ),
        ],
      ),
    );
  }

  if (p.books.isEmpty) {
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

  if (p.filteredBooks.isEmpty) {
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
    onRefresh: () async => p.loadBooks(),
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Container(
        width: MediaQuery.of(context).size.width * 1.3, // テーブル幅を調整
        child: BookTable(tableProperty: tableProperty, table: table),
      ),
    ),
  );
}
