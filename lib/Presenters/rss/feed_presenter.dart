import 'package:carb_cruncher/models/rss/feed_repository.dart';
import 'package:carb_cruncher/models/rss/rss_item.dart';
import 'package:flutter/rendering.dart';

abstract class FeedView {
  void showLoading();
  void showItems(List<RssItem> items);
  void showError(String message);
}

class FeedPresenter {
  FeedPresenter({required this.view, required this.repository});

  final FeedView view;
  final FeedRepository repository;

  bool _disposed = false;

  Future<void> loadFeed() async {
    if (_disposed) return;
    view.showLoading();
    try {
      final feeds = await repository.fetchFeeds();
      if (_disposed) return;

      // Combine the items from every feed in FeedRepository.feedUrls.
      final items = feeds.expand((feed) => feed.items).toList();
      debugPrint('Presenter: ${items.length} items, disposed=$_disposed');
      view.showItems(items);
    } catch (e) {
      if (_disposed) return;
      view.showError(e.toString());
    }
  }

  void dispose() {
    _disposed = true;
    repository.dispose();
  }
}
