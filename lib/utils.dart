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
import 'package:provider/provider.dart';

/// --- Common book item renderers ------------------------------------------------

Widget myBookList(Map<String, dynamic> book) => bookListTemplate(book, 'my');

Widget rentBookList(Map<String, dynamic> book) =>
    bookListTemplate(book, 'rent');

Widget rentBookListWithCancel(Map<String, dynamic> book, BuildContext context) {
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
          // キャンセルボタン
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: IconButton(
              onPressed: () {
                Provider.of<BookProvider>(context, listen: false)
                    .removeWillRentBook(book['isbn13']);
              },
              icon: const Icon(Icons.cancel, color: Colors.red, size: 28),
              tooltip: 'キャンセル',
            ),
          ),
          // 本の画像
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
          // 本の情報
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
                        style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ],
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF4CAF50).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.access_time,
                            size: 16, color: Color(0xFF4CAF50)),
                        SizedBox(width: 4),
                        Text(
                            '返却期限: ${DateTime.now().add(Duration(days: 14)).toLocal().toString().split(' ')[0]}',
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

Widget rentBookListFinal(Map<String, dynamic> book) {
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
          // 本の画像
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
          // 本の情報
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
                        style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ],
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF4CAF50).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.access_time,
                            size: 16, color: Color(0xFF4CAF50)),
                        const SizedBox(width: 4),
                        Text(
                          '返却期限: ${DateTime.now().add(Duration(days: 14)).toLocal().toString().split(' ')[0]}}',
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
  );
}

Widget bookListTemplate(Map<String, dynamic> book, String type) {
  Future<Map<String, dynamic>> rent() async {
    final rent = await Supabase.instance.client
        .from('rent')
        .select('due_at')
        .eq('book_id', book['id'])
        .isFilter('returned_at', null)
        .single();
    final rentbook = Map<String, dynamic>.from(rent as Map<String, dynamic>);
    return rentbook;
  }

  return FutureBuilder<Map<String, dynamic>>(
    future: rent(),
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
                  child: Image.network(proxiedUrl(book['thumbnail']),
                      fit: BoxFit.cover),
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
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFF4CAF50).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color:
                                const Color(0xFF4CAF50).withValues(alpha: 0.2),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.access_time,
                                size: 16, color: Color(0xFF4CAF50)),
                            SizedBox(width: 4),
                            if (type == 'rent')
                              Text(
                                  '返却期限: ${DateTime.now().add(Duration(days: 14)).toString().split('T').first}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF4CAF50),
                                    fontWeight: FontWeight.w500,
                                  )),
                            if (type == 'my')
                              Text(
                                  '返却期限: ${snapshot.data?['due_at']?.toString().split('T').first}',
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
    },
  );
}

/// --- Router --------------------------------------------------------------------
final RouteObserver<ModalRoute<void>> routeObserver =
    RouteObserver<ModalRoute<void>>();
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
        GoRoute(path: '/lib', builder: (_, __) => const CollectionPage()),
        GoRoute(path: '/lib/rent', builder: (_, __) => const LibraryRentPage()),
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
        GoRoute(
          path: '/lib/return/process',
          builder: (_, state) {
            return LibraryReturnProcessPage(
                rentbook: state.extra as Map<String, dynamic>);
          },
        ),
      ],
    ),

    // ユーザーセクション
    GoRoute(path: '/user', builder: (_, __) => const UserHomeScreen()),
    GoRoute(path: '/user/rent', builder: (_, __) => user_rent.RentScreen()),
    GoRoute(
      path: '/user/return',
      builder: (_, __) => const ReturnScreen(),
      pageBuilder: (context, state) => NoTransitionPage(
        key: ValueKey(state.uri.toString()),
        child: const ReturnScreen(),
      ),
    ),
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
    GoRoute(
        path: '/user/return/process',
        builder: (_, __) => const ReturnPictureScreen()),
    GoRoute(
      path: '/user/return/damage',
      builder: (_, __) => ReturnDamageScreen(),
    ),
  ],
  observers: [routeObserver],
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
                  Provider.of<ReturnProvider>(context, listen: false)
                      .clearWillReturnBook();
                  Provider.of<ReturnProvider>(context, listen: false)
                      .setProcess(0);
                  context.go(routes[i]);
                },
                destinations: const [
                  NavigationRailDestination(
                      icon: Icon(Icons.book), label: Text('蔵書確認')),
                  NavigationRailDestination(
                      icon: Icon(Icons.book), label: Text('貸出の確認')),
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

/// RentTable専用コンポーネント
class RentTable extends StatefulWidget {
  const RentTable({super.key});

  @override
  State<RentTable> createState() => _RentTableState();
}

class _RentTableState extends State<RentTable> {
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
    _loadBooks();
  }

  Future<void> _loadBooks() async {
    try {
      setState(() {
        isLoading = true;
        error = null;
      });

      final currentUser = Supabase.instance.client.auth.currentUser;
      if (currentUser == null) {
        throw Exception('ログインしていません');
      }

      final response = await Supabase.instance.client
          .from('rent')
          .select('''
            *,
            book:book_id(*)
          ''')
          .eq('book.owner_id', currentUser.id)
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

      // 出版社でフィルタ
      if (selectedPublisher != null) {
        if (book['book']?['publisher'] != selectedPublisher) {
          return false;
        }
      }

      // 状態でフィルタ
      if (selectedStatus != null) {
        final isChecked = book['rent_state'] == '完了';
        if (selectedStatus == '返却済み' && !isChecked) return false;
        if (selectedStatus == '貸出中' && isChecked) return false;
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
    return Column(
      children: [
        _buildFilterPanel(),
        _buildStatsPanel(),
        Expanded(
          child: _buildContent(),
        ),
      ],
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
                        value: '貸出中',
                        child: Text('貸出中'),
                      ),
                      DropdownMenuItem<String>(
                        value: '返却済み',
                        child: Text('返却済み'),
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
            '総貸出数: ${books.length}冊',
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
            Text('貸出データを読み込み中...'),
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
              '貸出履歴がありません',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            SizedBox(height: 8),
            Text(
              '本の貸出が行われると表示されます',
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
      onRefresh: _loadBooks,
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
        color: const Color(0xFF4CAF50).withValues(alpha: 0.1),
        border: Border(bottom: BorderSide(color: Colors.grey[300]!)),
      ),
      child: Row(
        children: [
          _buildHeaderCell('表紙', 60, null),
          _buildHeaderCell('書籍名', 200, 'book_id'),
          _buildHeaderCell('借りた人', 150, 'user_id'),
          _buildHeaderCell('貸出日', 120, 'rented_at'),
          _buildHeaderCell('返却予定日', 120, 'due_at'),
          _buildHeaderCell('返却日', 120, 'returned_at'),
          _buildHeaderCell('状態', 80, 'rent_state'),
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
          // 貸出日
          _buildCell(
            Text(
              book['rented_at']?.toString().split('T').first ?? '',
              style: const TextStyle(fontSize: 12),
            ),
            120,
          ),
          // 返却予定日
          _buildCell(
            Text(
              book['due_at']?.toString().split('T').first ?? '',
              style: const TextStyle(fontSize: 12),
            ),
            120,
          ),
          // 返却日
          _buildCell(
            Text(
              book['returned_at']?.toString().split('T').first ?? '',
              style: const TextStyle(fontSize: 12),
            ),
            120,
          ),
          // 状態
          _buildCell(
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: book['rent_state'] == '完了'
                    ? const Color(0xFF4CAF50)
                    : Colors.orange,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                book['rent_state'] == '完了'
                    ? '返却完了'
                    : book['returned_at'] != null
                        ? '返却処理中'
                        : '貸出中',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            80,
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
              _buildDetailRow('ISBN13', bookData['isbn13']),
              _buildDetailRow('ISBN10', bookData['isbn10']),
              _buildDetailRow('著者', (bookData['authors'] as List?)?.join(', ')),
              _buildDetailRow('出版社', bookData['publisher']),
              _buildDetailRow('出版日', bookData['published_at']),
              const SizedBox(height: 8),
              const Text('貸出情報',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 8),
              _buildDetailRow('借りた人', book['user_id']?.toString()),
              _buildDetailRow(
                  '貸出日', book['rented_at']?.toString().split('T').first),
              _buildDetailRow(
                  '返却予定日', book['due_at']?.toString().split('T').first),
              if (book['returned_at'] != null)
                _buildDetailRow(
                    '返却日', book['returned_at'].toString().split('T').first),
              _buildDetailRow(
                '返却状態',
                book['rent_state'] == '完了'
                    ? '返却完了'
                    : book['returned_at'] != null
                        ? '返却処理中'
                        : '貸出中',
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
}

Widget appBar(BuildContext context, Text title) {
  return AppBar(
    title: title,
    centerTitle: true,
    elevation: 0,
    backgroundColor: Colors.white,
    bottom: PreferredSize(
      preferredSize: const Size.fromHeight(1),
      child: Container(
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Colors.black12, width: 1)),
          boxShadow: [
            BoxShadow(
              color: Colors.black12,
              offset: Offset(0, 1),
              blurRadius: 2,
            ),
          ],
        ),
      ),
    ),
    actions: <Widget>[
      TextButton(
        onPressed: () {
          Supabase.instance.client.auth.signOut();
          context.go('/login');
        },
        child: const Icon(Icons.logout),
      ),
    ],
  );
}

Widget bottomBar(BuildContext context, int selectedIndex) {
  return BottomNavigationBar(
    type: BottomNavigationBarType.fixed,
    currentIndex: selectedIndex,
    selectedItemColor: const Color(0xFF4CAF50), // Material Design Green
    unselectedItemColor: Colors.grey,
    items: [
      BottomNavigationBarItem(icon: Icon(Icons.home), label: 'ホーム'),
      BottomNavigationBarItem(icon: Icon(Icons.book), label: '借りる'),
      BottomNavigationBarItem(icon: Icon(Icons.assignment_return), label: '返す'),
      BottomNavigationBarItem(icon: Icon(Icons.person), label: 'マイページ'),
    ],
    onTap: (index) {
      if (index == selectedIndex) {
        return;
      }
      final routes = [
        '/user',
        '/user/rent',
        '/user/return',
        '/user/mypage',
      ];
      context.go(routes[index]);
    },
  );
}
