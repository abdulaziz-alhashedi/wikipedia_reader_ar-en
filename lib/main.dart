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
    // Instantiate your `ArticleViewModel` to test its HTTP requests.
    final viewModel = ArticleViewModel(ArticleModel());

    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(
          title: const Text('Wikipedia Flutter'),
        ),
        body: const Center(
          child: Text('Check console for article data'),
        ),
      ),
    );
  }
}




// The Model is the source-of-truth for your app's data and is responsible for low-level tasks such as making 
//HTTP requests, caching data,
// or managing system resources such as used by a Flutter plugin. 
//A model doesn't usually need to import Flutter libraries.
class ArticleModel {
  Future<Summary> getRandomArticleSummary() async {
    final uri = Uri.https(
      'en.wikipedia.org',
      '/api/rest_v1/page/random/summary',
    );
    final response = await get(uri);

    if (response.statusCode != 200) {
      throw HttpException('Failed to update resource');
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

  ArticleViewModel(this.model) {
    getRandomArticleSummary();
  }

  Future<void> getRandomArticleSummary() async {
  loading = true;
  notifyListeners();
  try {
    summary = await model.getRandomArticleSummary();
    print('Article loaded: ${summary!.titles.normalized}'); // Temporary
    errorMessage = null; // Clear any previous errors.
  } on HttpException catch (error) {
    print('Error loading article: ${error.message}'); // Temporary
    errorMessage = error.message;
    summary = null;
  }
  loading = false;
  notifyListeners();
}

}

