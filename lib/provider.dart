import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class UserProvider with ChangeNotifier {
  SupabaseClient _client = Supabase.instance.client;
  SupabaseClient get client => _client;

  void setClient(SupabaseClient client) {
    _client = client;
    notifyListeners();
  }
}
