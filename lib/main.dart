import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart';

import 'summary.dart';

void main() {
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(home: ArticleView());
  }
}

// The Model is the source-of-truth for your app's data and is responsible for low-level tasks such as making
//HTTP requests, caching data,
// or managing system resources such as used by a Flutter plugin.
//A model doesn't usually need to import Flutter libraries.
class ArticleModel {
  Future<Summary> getRandomArticleSummary({String lang = 'en'}) async {
    final uri = Uri.https(
      '$lang.wikipedia.org',
      '/api/rest_v1/page/random/summary',
    );
    final response = await get(uri);
    if (response.statusCode != 200) {
      throw HttpException('Failed to update resource');
    }
    return Summary.fromJson(jsonDecode(response.body));
  }

  /// Uses Wikipedia's langlinks API to find the title of [canonicalTitle]
  /// (written in [fromLang] Wikipedia) in [toLang] Wikipedia.
  Future<String?> getArticleTitleInLanguage(
    String canonicalTitle, {
    required String fromLang,
    required String toLang,
  }) async {
    final uri = Uri.https('$fromLang.wikipedia.org', '/w/api.php', {
      'action': 'query',
      'titles': canonicalTitle,
      'prop': 'langlinks',
      'lllang': toLang,
      'format': 'json',
    });
    final response = await get(uri);
    if (response.statusCode != 200) return null;
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final pages = (data['query']?['pages'] as Map<String, dynamic>?);
    if (pages == null) return null;
    final page = pages.values.first as Map<String, dynamic>;
    final langlinks = page['langlinks'] as List?;
    if (langlinks == null || langlinks.isEmpty) return null;
    return langlinks.first['*'] as String?;
  }

  /// Fetches the article summary for [title] from [lang] Wikipedia.
  Future<Summary> getArticleSummaryByTitle(String title, String lang) async {
    final encodedTitle = Uri.encodeComponent(title);
    final uri = Uri.https(
      '$lang.wikipedia.org',
      '/api/rest_v1/page/summary/$encodedTitle',
    );
    final response = await get(uri);
    if (response.statusCode != 200) {
      throw HttpException('Article not available in this language');
    }
    return Summary.fromJson(jsonDecode(response.body));
  }
}

// When developers talk about state-management in Flutter,
// they're essentially referring to the pattern
// by which your app updates the data it needs to render
// correctly and then tells Flutter to re-render the UI with
//that new data.

// In MVVM, this responsibility falls to the ViewModel layer,
// which sits between and connects your UI to your Model layer.
// In Flutter, ViewModels use Flutter's ChangeNotifier class to
// notify the UI when data changes.

// To use ChangeNotifier, extend it in your state management class
//to gain access to the notifyListeners() method, which triggers UI
// rebuilds when called.
class ArticleViewModel extends ChangeNotifier {
  final ArticleModel model;
  Summary? summary;
  String? errorMessage;
  bool loading = false;
  String selectedLang = 'ar';

  ArticleViewModel(this.model) {
    getRandomArticleSummary();
  }

  Future<void> getRandomArticleSummary() async {
    loading = true;
    notifyListeners();
    try {
      summary = await model.getRandomArticleSummary(lang: selectedLang);
      print('Article loaded: ${summary!.titles.normalized}');
      errorMessage = null;
    } on HttpException catch (error) {
      print('Error loading article: ${error.message}');
      errorMessage = error.message;
      summary = null;
    }
    loading = false;
    notifyListeners();
  }

  Future<void> toggleLanguage() async {
    final targetLang = selectedLang == 'en' ? 'ar' : 'en';
    selectedLang = targetLang;

    if (summary == null) {
      // No article yet — just fetch a random one in the new language.
      await getRandomArticleSummary();
      return;
    }

    // Try to find and load the same article in the new language.
    loading = true;
    notifyListeners();
    try {
      final currentTitle = summary!.titles.canonical;
      final currentLang = summary!.lang;
      final translatedTitle = await model.getArticleTitleInLanguage(
        currentTitle,
        fromLang: currentLang,
        toLang: targetLang,
      );
      if (translatedTitle != null) {
        summary = await model.getArticleSummaryByTitle(
          translatedTitle,
          targetLang,
        );
      }
      // If no langlink found, keep the current article as-is.
      errorMessage = null;
    } on HttpException catch (e) {
      // Translation fetch failed — keep current article, show a brief error.
      errorMessage = e.message;
    } finally {
      loading = false;
      notifyListeners();
    }
  }
}

class ArticleView extends StatelessWidget {
  ArticleView({super.key});

  final ArticleViewModel viewModel = ArticleViewModel(ArticleModel());

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, child) {
        final isArabic = viewModel.selectedLang == 'ar';
        return Scaffold(
          appBar: AppBar(
            title: Text(isArabic ? 'ويكيبيديا' : 'Wikipedia'),
            actions: [
              Tooltip(
                message: isArabic ? 'Switch to English' : 'التبديل إلى العربية',
                child: TextButton.icon(
                  onPressed: viewModel.loading
                      ? null
                      : viewModel.toggleLanguage,
                  icon: Text(
                    isArabic ? '🇬🇧' : '🇾🇪',
                    style: const TextStyle(fontSize: 20),
                  ),
                  label: Text(
                    isArabic ? 'EN' : 'عربي',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
          body: switch ((
            viewModel.loading,
            viewModel.summary,
            viewModel.errorMessage,
          )) {
            (true, _, _) => const Center(child: CircularProgressIndicator()),
            (false, _, String message) => Center(child: Text(message)),
            (false, null, null) => const Center(
              child: Text('An unknown error has occurred'),
            ),
            (false, Summary summary, null) => ArticlePage(
              summary: summary,
              lang: viewModel.selectedLang,
              nextArticleCallback: viewModel.getRandomArticleSummary,
            ),
          },
        );
      },
    );
  }
}

class ArticlePage extends StatelessWidget {
  const ArticlePage({
    super.key,
    required this.summary,
    required this.nextArticleCallback,
    required this.lang,
  });

  final Summary summary;
  final Future<void> Function() nextArticleCallback;
  final String lang;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        children: [
          ArticleWidget(summary: summary),
          ElevatedButton(
            onPressed: nextArticleCallback,
            child: Text(lang == 'ar' ? 'مقالة عشوائية' : 'Next random article'),
          ),
        ],
      ),
    );
  }
}

class ArticleWidget extends StatelessWidget {
  const ArticleWidget({super.key, required this.summary});

  final Summary summary;

  @override
  Widget build(BuildContext context) {
    final textDirection = summary.dir == 'rtl'
        ? TextDirection.rtl
        : TextDirection.ltr;
    return Directionality(
      textDirection: textDirection,
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          spacing: 10.0,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (summary.hasImage) Image.network(summary.preferredSource!),
            Text(
              summary.titles.normalized,
              style: TextTheme.of(context).displaySmall,
            ),
            if (summary.description != null)
              Text(
                summary.description!,
                style: TextTheme.of(context).bodySmall,
              ),
            Text(summary.extract),
          ],
        ),
      ),
    );
  }
}
