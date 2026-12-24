import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConstants {
  static SupabaseClient? _client;

  static SupabaseClient? get client => _client;

  static Future<void> initialize({
    required String url,
    required String publishableKey,
  }) async {
    await Supabase.initialize(url: url, publishableKey: publishableKey);
    _client = Supabase.instance.client;
  }
}
