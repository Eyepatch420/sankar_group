import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/quote_model.dart';

class QuoteService {
  static const String _quoteKey = 'cached_quote';
  
  QuoteModel? _cachedQuote;

  QuoteModel? getCachedQuote() {
    return _cachedQuote;
  }

  Future<QuoteModel> fetchQuote() async {
    try {
      final response = await http.get(Uri.parse('https://api.quotable.io/random'));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final quote = QuoteModel.fromJson(data);
        _cachedQuote = quote;
        _saveToPrefs(quote);
        return quote;
      } else {
        throw Exception('Failed to load quote');
      }
    } catch (e) {
      final fromPrefs = await _loadFromPrefs();
      if (fromPrefs != null) return fromPrefs;
      rethrow;
    }
  }

  Future<void> _saveToPrefs(QuoteModel quote) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_quoteKey, json.encode(quote.toJson()));
  }

  Future<QuoteModel?> _loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final quoteStr = prefs.getString(_quoteKey);
    if (quoteStr != null) {
      return QuoteModel.fromJson(json.decode(quoteStr));
    }
    return null;
  }

  Future<void> clearCache() async {
    _cachedQuote = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_quoteKey);
  }
}
