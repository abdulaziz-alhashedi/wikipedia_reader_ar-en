# 📖 Wikipedia Reader

A Flutter app that lets you browse random Wikipedia articles in **English** and **Arabic**, with automatic RTL support and live cross-language article translation powered by Wikipedia's own APIs — no external translation service required.

---

## ✨ Features

- 📰 **Random article browser** — fetches a random Wikipedia article on launch and on demand
- 🌐 **English ↔ Arabic switching** — toggle languages from the AppBar at any time
- 🔄 **Same article, new language** — when you switch language, the app fetches the *same article* translated, using Wikipedia's langlinks API
- ↔️ **Automatic RTL layout** — Arabic articles are displayed right-to-left automatically, driven by the `dir` field returned by the API
- 🖼️ **Article images** — displays the article's original image when available (PNG/JPG/JPEG)
- ⚡ **Loading & error states** — spinner while fetching, descriptive error messages on failure

---

## 🏗️ Architecture — MVVM

The app follows the **Model–View–ViewModel (MVVM)** pattern:

```
lib/
├── main.dart       # Model, ViewModel, and all View widgets
└── summary.dart    # Data models: Summary, TitlesSet, ImageFile
```

| Layer | Class | Responsibility |
|---|---|---|
| **Model** | `ArticleModel` | HTTP requests to the Wikipedia REST API |
| **ViewModel** | `ArticleViewModel` | State management with `ChangeNotifier`; exposes loading, summary, error, and language state |
| **View** | `ArticleView`, `ArticlePage`, `ArticleWidget` | UI rendering; rebuilds via `ListenableBuilder` |

---

## 🌐 APIs Used

All data comes from Wikipedia's free, no-auth public APIs:

| API | Endpoint | Purpose |
|---|---|---|
| REST v1 random summary | `GET /{lang}.wikipedia.org/api/rest_v1/page/random/summary` | Fetch a random article |
| REST v1 summary by title | `GET /{lang}.wikipedia.org/api/rest_v1/page/summary/{title}` | Fetch a specific article |
| MediaWiki langlinks | `GET /{lang}.wikipedia.org/w/api.php?action=query&prop=langlinks` | Look up the same article's title in another language |

> No API key or authentication is required.

---

## 🚀 Getting Started

### Prerequisites

- [Flutter SDK](https://flutter.dev/docs/get-started/install) `>=3.11.0`
- Dart SDK `>=3.11.0`
- An internet connection (all data is fetched live)

### Install & Run

```bash
# Clone the repo
git clone <your-repo-url>
cd wikipedia_reader

# Install dependencies
flutter pub get

# Run on your connected device or emulator
flutter run
```

### Build

```bash
# Android APK
flutter build apk

# iOS (requires macOS + Xcode)
flutter build ios
```

---

## 📦 Dependencies

| Package | Version | Purpose |
|---|---|---|
| [`http`](https://pub.dev/packages/http) | `^1.6.0` | HTTP client for Wikipedia API calls |
| `flutter_lints` | `^6.0.0` | Recommended Dart/Flutter lint rules |

---

## 🗂️ Data Model

### `Summary`
The main data object returned by the Wikipedia REST API.

| Field | Type | Description |
|---|---|---|
| `titles` | `TitlesSet` | Canonical, normalized, and display titles |
| `pageid` | `int` | Wikipedia page ID |
| `extract` | `String` | Plain-text article excerpt |
| `extractHtml` | `String` | HTML article excerpt |
| `lang` | `String` | Language code, e.g. `"en"`, `"ar"` |
| `dir` | `String` | Text direction: `"ltr"` or `"rtl"` |
| `description` | `String?` | Short Wikidata description |
| `thumbnail` | `ImageFile?` | Thumbnail image |
| `originalImage` | `ImageFile?` | Full-size image |

---

## 🌍 Language Support

| Language | Code | Wikipedia domain | Text direction |
|---|---|---|---|
| English | `en` | `en.wikipedia.org` | LTR |
| Arabic | `ar` | `ar.wikipedia.org` | RTL |

When switching languages, the app:
1. Calls the **langlinks** API to resolve the article title in the target language
2. Fetches the full article from the target Wikipedia domain
3. If no translation exists, the current article remains on screen

---

## 📄 License

This project is for educational purposes. Wikipedia content is available under the [Creative Commons Attribution-ShareAlike License](https://creativecommons.org/licenses/by-sa/4.0/).
