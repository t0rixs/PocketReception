import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:go_router/go_router.dart';

@override
class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameCtrl = TextEditingController();
  final _mailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _mailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Widget build(BuildContext context) {
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
    );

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

    return Scaffold(
      appBar: AppBar(title: const Text('ユーザー登録'), centerTitle: true),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                _inputbox(
                  label: 'ユーザーネーム',
                  field: TextFormField(
                    controller: _nameCtrl,
                    decoration: InputDecoration(
                      hintText: 'ユーザーネーム',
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
                  label: 'メールアドレス',
                  field: TextFormField(
                    controller: _mailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      hintText: 'example@mail.com',
                      border: inputBorder,
                      filled: true,
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) return '入力してください';
                      final ok = RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(v);
                      return ok ? null : 'メール形式で入力してください';
                    },
                  ),
                ),
                _inputbox(
                  label: 'パスワード',
                  field: TextFormField(
                    controller: _passCtrl,
                    obscureText: true,
                    decoration: InputDecoration(
                      hintText: '6文字以上',
                      border: inputBorder,
                      filled: true,
                    ),
                    validator: (v) =>
                        (v == null || v.isEmpty) ? '入力してください' : null,
                  ),
                ),
                const SizedBox(height: 28),
                // ボタン2つを横並び・同じ幅で
                Column(
                  children: [
                    SizedBox(
                      width: 200,
                      child: FilledButton(
                        onPressed: signup, //サインアップして登録完了できたらログイン画面に移行させる
                        child: const Padding(
                          padding: EdgeInsets.symmetric(vertical: 14),
                          child: Text('サインアップ'),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: onLogin,
                      child: const Text('既存アカウントでログイン'),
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

  Future<void> signup() async {
    if (_passCtrl.text.length < 6) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('パスワードは6文字以上で入力してください')));
      return;
    }
    if (_formKey.currentState!.validate()) {
      await Supabase.instance.client.auth.signUp(
        email: _mailCtrl.text,
        password: _passCtrl.text,
      );
      final u = Supabase.instance.client.auth.currentUser;
      await Supabase.instance.client.from('user_data').insert({
        'user_id': u!.id,
        'user_name': _nameCtrl.text,
        'mail_address': u.email,
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('登録が完了しました')));
      context.go('/login');
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('入力内容を確認してください')));
    }
  }

  void onLogin() {
    context.go('/login');
  }
}
