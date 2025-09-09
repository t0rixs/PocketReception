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
