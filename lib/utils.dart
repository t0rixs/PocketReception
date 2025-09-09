import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pocket_reception/user/home.dart';
import 'package:pocket_reception/library/home.dart';
import 'package:pocket_reception/login.dart';
import 'package:pocket_reception/signup.dart';
import 'package:pocket_reception/user/rent.dart' as user_rent;
import 'package:pocket_reception/user/return.dart';
import 'package:pocket_reception/user/mypage.dart';
import 'package:pocket_reception/library/rent.dart';
import 'package:pocket_reception/library/return.dart';
import 'package:pocket_reception/library/lost.dart';
import 'package:pocket_reception/library/entry.dart' as library_entry;
import 'package:pocket_reception/library/collection.dart';

Widget myBook(Map<String, dynamic> book) {
  return bookTemplate(book, 'my');
}

Widget rentBook(Map<String, dynamic> book) {
  return bookTemplate(book, 'rent');
}

Widget bookTemplate(Map<String, dynamic> book, String type) {
  return Card(
    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    elevation: 2,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(color: const Color(0xFF4CAF50).withValues(alpha: 0.3)),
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
              child: const Icon(Icons.book, color: Color(0xFF4CAF50), size: 32),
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
                        (book['authors'] as List).join(', '),
                        style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF4CAF50).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: const Color(0xFF4CAF50).withValues(alpha: 0.2),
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

final router = GoRouter(
  initialLocation: '/login',
  redirect: (context, state) async {
    final client = Supabase.instance.client;
    final session = client.auth.currentSession;

    // ログインしていない場合はログインページへ
    if (session == null) {
      return state.fullPath == '/login' || state.fullPath == '/signup'
          ? null
          : '/login';
    }

    // ログインしている場合、ログイン/サインアップページにいたらホームへリダイレクト
    if (state.fullPath == '/login' || state.fullPath == '/signup') {
      try {
        // lib_dataテーブルに存在するかチェック（図書館アカウントかどうか）
        final libData = await client
            .from('lib_data')
            .select('user_id')
            .eq('user_id', session.user.id)
            .maybeSingle();

        final isLibraryAccount = libData != null;
        return isLibraryAccount ? '/lib' : '/user';
      } catch (e) {
        return '/login';
      }
    }

    return null;
  },
  routes: [
    GoRoute(path: '/user', builder: (context, state) => const UserHomeScreen()),
    GoRoute(
        path: '/user/rent',
        builder: (context, state) => user_rent.RentScreen()),
    GoRoute(path: '/user/return', builder: (context, state) => ReturnScreen()),
    GoRoute(
        path: '/user/mypage',
        builder: (context, state) => const MypageScreen()),
    GoRoute(
        path: '/lib', builder: (context, state) => const LibraryHomeScreen()),
    GoRoute(
        path: '/lib/entry/scanner',
        builder: (context, state) => library_entry.BookScanner()),
    GoRoute(
        path: '/lib/entry/final-entry',
        builder: (context, state) => library_entry.FinalEntryPage()),
    GoRoute(
        path: '/user/rent/final-rent',
        builder: (context, state) => user_rent.FinalRentScreen()),
    GoRoute(
        path: '/lib/rent',
        builder: (context, state) => const LibraryRentPage()),
    GoRoute(
        path: '/lib/return',
        builder: (context, state) => const LibraryReturnPage()),
    GoRoute(
        path: '/lib/lost',
        builder: (context, state) => const LibraryLostPage()),
    GoRoute(
        path: '/lib/entry',
        builder: (context, state) => library_entry.EntryPage()),
    GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
    GoRoute(path: '/signup', builder: (context, state) => const SignupScreen()),
  ],
);

Widget _buildSelectedPage(int selectedIndex) {
  switch (selectedIndex) {
    case 0:
      return const CollectionPage();
    case 1:
      return const LibraryRentPage();
    case 2:
      return const LibraryReturnPage();
    case 3:
      return const LibraryLostPage();
    case 4:
      return library_entry.EntryPage();
    default:
      return const CollectionPage();
  }
}

Widget libraryScreen(int selectedIndex, BuildContext context) {
  return Row(
    children: [
      NavigationRail(
        labelType: NavigationRailLabelType.all,
        selectedIndex: selectedIndex,
        onDestinationSelected: (i) {
          selectedIndex = i;
          final routes = [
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
            icon: Icon(Icons.book),
            label: Text('蔵書確認'),
          ),
          NavigationRailDestination(
            icon: Icon(Icons.book),
            label: Text('貸出の確認'),
          ),
          NavigationRailDestination(
            icon: Icon(Icons.assignment_return),
            label: Text('返却処理の確認'),
          ),
          NavigationRailDestination(
            icon: Icon(Icons.book),
            label: Text('紛失/破損の確認'),
          ),
          NavigationRailDestination(
              icon: Icon(Icons.book), label: Text('蔵書登録')),
        ],
      ),
      const VerticalDivider(thickness: 1, width: 1),
      Expanded(
        child: _buildSelectedPage(selectedIndex),
      ),
    ],
  );
}
