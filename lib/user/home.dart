import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pocket_reception/login.dart';
import 'package:pocket_reception/user/mypage.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) {
            switch (index) {
              case 1:
                // TODO: RentScreenの実装後に修正

                return const HomeScreen(); // 一時的に同じ画面に遷移
              case 2:
                // TODO: ReturnScreenの実装後に修正
                return const HomeScreen(); // 一時的に同じ画面に遷移
              case 3:
                // TODO: MypageScreenの実装後に修正
                return const MypageScreen(); // 一時的に同じ画面に遷移
              default:
                return const HomeScreen();
            }
          },
        ),
      );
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
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const LoginScreen()),
          );
        },
        child: const Icon(Icons.logout),
      ),
    ],
  );
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Widget bookList() {
      return Card(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: const Color(0xFF4CAF50).withValues(alpha: 0.3),
          ),
        ),
        child: Container(
          height: 120,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Container(
                  width: 76,
                  height: 96,
                  decoration: BoxDecoration(
                    color: const Color(0xFF4CAF50).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: const Color(0xFF4CAF50).withValues(alpha: 0.2),
                    ),
                  ),
                  child: const Icon(
                    Icons.book,
                    color: Color(0xFF4CAF50),
                    size: 32,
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
                            '正欲',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '朝井リョウ',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF4CAF50).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: const Color(0xFF4CAF50).withOpacity(0.2),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.access_time,
                              size: 16,
                              color: Color(0xFF4CAF50),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '返却期限: 2025-09-05',
                              style: TextStyle(
                                fontSize: 12,
                                color: const Color(0xFF4CAF50),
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

    Widget libraryList() {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF4CAF50).withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFF4CAF50).withOpacity(0.2),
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
                  '浜松市中央図書館',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF4CAF50),
                  ),
                ),
              ],
            ),
          ),
          ListView(shrinkWrap: true, children: [bookList(), bookList()]),
        ],
      );
    }

    return Scaffold(
      appBar: appBar(context, const Text('借りている本')) as PreferredSizeWidget,
      body: Container(
        color: const Color(0xFF4CAF50).withOpacity(0.05),
        child: SingleChildScrollView(
          child: Column(
            children: [
              const SizedBox(height: 12),
              ListView(
                shrinkWrap: true,
                children: [libraryList(), libraryList()],
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: bottomBar(context, 0),
    );
  }
}
