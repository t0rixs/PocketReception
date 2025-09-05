import 'package:flutter/material.dart';
import 'package:pocket_reception/signup.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:pocket_reception/user/home.dart';
import 'package:pocket_reception/library/home.dart';

@override
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();

  final _mailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  @override
  void dispose() {
    _mailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Widget build(BuildContext context) {
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('ポケレスにログイン'), centerTitle: true),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                _inputbox(
                  label: 'メールアドレス',
                  field: TextFormField(
                    controller: _mailCtrl,
                    decoration: InputDecoration(
                      hintText: 'example@mail.com',
                      border: inputBorder,
                      filled: true,
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) return '入力してください';
                      return null;
                    },
                  ),
                ),
                _inputbox(
                  label: 'パスワード',
                  field: TextFormField(
                    controller: _passCtrl,
                    obscureText: true,
                    decoration: InputDecoration(
                      border: inputBorder,
                      filled: true,
                    ),
                    validator:
                        (v) => (v == null || v.isEmpty) ? '入力してください' : null,
                  ),
                ),
                const SizedBox(height: 28),
                // ボタン2つを横並び・同じ幅で
                Column(
                  children: [
                    SizedBox(
                      width: 200,
                      child: FilledButton(
                        onPressed: login, //ログインしてホーム画面に移行させる(ログインできなかったときの処理も)
                        child: const Padding(
                          padding: EdgeInsets.symmetric(vertical: 14),
                          child: Text('ログイン'),
                        ),
                      ),
                    ),
                    const SizedBox(height: 30),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('アカウントをお持ちでない方は'),
                        TextButton(
                          onPressed: onSignup,
                          child: const Text('新規登録'),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> login() async {
    final res = Supabase.instance.client;
    await res.auth.signInWithPassword(
      email: _mailCtrl.text,
      password: _passCtrl.text,
    );
    final rows =
        await Supabase.instance.client
            .from('user_data')
            .select('is_staff')
            .eq('user_id', res.auth.currentUser!.id)
            .maybeSingle();

    final isStaff = rows?['is_staff'] == true;
    if (res.auth.currentSession != null) {
      if (isStaff) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const LibraryHomeScreen()),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      }
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('ログインに失敗しました')));
      return;
    }
  }

  void onSignup() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const SignupScreen()),
    );
  }
}

Widget _inputbox({required String label, required Widget field}) {
  const labelWidth = 120.0;
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: labelWidth,
          child: Text(label, style: const TextStyle(fontSize: 16)),
        ),
        const SizedBox(width: 12),
        Expanded(child: field),
      ],
    ),
  );
}
