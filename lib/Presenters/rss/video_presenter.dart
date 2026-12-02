import 'package:carb_cruncher/models/rss/feed_repository.dart';
import 'package:carb_cruncher/models/rss/video_item.dart';

abstract class VideoView {
  void showLoading();
  void showVideos(List<VideoItem> videos);
  void showError(String message);
}

class VideoPresenter {
  VideoPresenter({required this.view, required this.repository});

  final VideoView view;
  final FeedRepository repository;

  bool _disposed = false;

  Future<void> loadVideos() async {
    if (_disposed) return;
    view.showLoading();
    try {
      final videos = await repository.fetchVideos();
      if (_disposed) return;
      view.showVideos(videos);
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
