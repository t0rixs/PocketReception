import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pocket_reception/utils.dart';
import 'package:go_router/go_router.dart';

Widget bottomBar(BuildContext context, int selectedIndex) {
  final scrprefs = SharedPreferences.getInstance();
  scrprefs.then((value) => value.setInt('selectedIndex', selectedIndex));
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

class UserHomeScreen extends StatelessWidget {
  const UserHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: appBar(context, const Text('借りている本')) as PreferredSizeWidget,
      body: Container(
        color: const Color(0xFF4CAF50).withValues(alpha: 0.05),
        child: SingleChildScrollView(
          child: Column(
            children: [
              const SizedBox(height: 12),
              FutureBuilder(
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

                  return ListView.builder(
                    shrinkWrap: true,
                    padding: const EdgeInsets.only(top: 12),
                    itemCount: byOwner.length,
                    itemBuilder: (context, i) {
                      final entry = byOwner.entries.elementAt(i);
                      final ownerId = entry.key;
                      final books = entry.value;

                      return FutureBuilder(
                          future: libraryList(books, [ownerId], i),
                          builder: (context, snapshot) {
                            return snapshot.data ?? const SizedBox.shrink();
                          });
                    },
                  );
                },
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: bottomBar(context, 0),
    );
  }

  Future<Widget> libraryList(List<Map<String, dynamic>> books,
      List<String> libraryList, int index) async {
    return FutureBuilder(
        future: _getLibraryName(libraryList[index]),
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
              ),
              ListView.builder(
                shrinkWrap: true,
                itemBuilder: (context, index) {
                  return myBookList(books[index]);
                },
                itemCount: books.length,
              ),
            ],
          );
        });
  }

  Future<List<Map<String, dynamic>>> _loadRentedBooks() async {
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) return []; // 未ログイン/復帰直後は空で返す

    final rows = await Supabase.instance.client
        .from('rent')
        .select('*, book:book_id(*)') // book を入れ子で取得
        .eq('user_id', uid);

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
