import 'package:carb_cruncher/models/rss/feed_repository.dart';
import 'package:carb_cruncher/models/rss/rss_item.dart';
import 'package:carb_cruncher/models/rss/video_item.dart';
import 'package:carb_cruncher/presenters/rss/feed_presenter.dart';
import 'package:carb_cruncher/widgets/rss/article_card.dart';
import 'package:flutter/material.dart';
import 'package:carb_cruncher/presenters/rss/feed_presenter.dart';
import 'package:carb_cruncher/presenters/rss/video_presenter.dart';
import 'package:carb_cruncher/presenters/rss/feed_presenter.dart';
import 'package:carb_cruncher/views/video_player.dart';
import 'package:url_launcher/url_launcher.dart';

const _backgroundColor = Color.fromARGB(255, 247, 231, 206);
const _primaryColor = Color(0xFF1F5DA8);

/// NutritionFacts.org articles and videos, one tab each.
class LearnPage extends StatelessWidget {
  const LearnPage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: _backgroundColor,
        appBar: AppBar(
          title: Text(
            'Learn',
            style: const TextStyle(
              fontSize: 28.0,
              fontWeight: FontWeight.bold,
              fontFamily: 'Homemade Apple',
              color: Color(0xFFB45309),
            ),
          ),
          backgroundColor: _backgroundColor,
          bottom: const TabBar(
            labelColor: _primaryColor,
            indicatorColor: _primaryColor,
            tabs: [
              Tab(icon: Icon(Icons.article_outlined), text: 'Articles'),
              Tab(icon: Icon(Icons.play_circle_outline), text: 'Videos'),
            ],
          ),
        ),
        body: const TabBarView(children: [_ArticlesTab(), _VideosTab()]),
      ),
    );
  }
}

class _ArticlesTab extends StatefulWidget {
  const _ArticlesTab();

  @override
  State<_ArticlesTab> createState() => _ArticlesTabState();
}

class _ArticlesTabState extends State<_ArticlesTab>
    with AutomaticKeepAliveClientMixin
    implements FeedView {
  late final FeedPresenter _presenter;
  List<RssItem> _items = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  bool get wantKeepAlive => true; // don't reload when switching tabs

  @override
  void initState() {
    super.initState();
    _presenter = FeedPresenter(view: this, repository: FeedRepository());
    _presenter.loadFeed();
  }

  @override
  void dispose() {
    _presenter.dispose();
    super.dispose();
  }

  @override
  void showLoading() {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
  }

  @override
  void showItems(List<RssItem> items) {
    if (!mounted) return;
    setState(() {
      _items = items;
      _isLoading = false;
      _errorMessage = null;
    });
  }

  @override
  void showError(String message) {
    if (!mounted) return;
    setState(() {
      _errorMessage = message;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return _FeedBody(
      isLoading: _isLoading,
      errorMessage: _errorMessage,
      itemCount: _items.length,
      onRefresh: _presenter.loadFeed,
      itemBuilder: (context, i) => ArticleCard(article: _items[i]),
    );
  }
}

class _VideosTab extends StatefulWidget {
  const _VideosTab();

  @override
  State<_VideosTab> createState() => _VideosTabState();
}

class _VideosTabState extends State<_VideosTab>
    with AutomaticKeepAliveClientMixin
    implements VideoView {
  late final VideoPresenter _presenter;
  List<VideoItem> _videos = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _presenter = VideoPresenter(view: this, repository: FeedRepository());
    _presenter.loadVideos();
  }

  @override
  void dispose() {
    _presenter.dispose();
    super.dispose();
  }

  @override
  void showLoading() {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
  }

  @override
  void showVideos(List<VideoItem> videos) {
    if (!mounted) return;
    setState(() {
      _videos = videos;
      _isLoading = false;
      _errorMessage = null;
    });
  }

  @override
  void showError(String message) {
    if (!mounted) return;
    setState(() {
      _errorMessage = message;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return _FeedBody(
      isLoading: _isLoading,
      errorMessage: _errorMessage,
      itemCount: _videos.length,
      onRefresh: _presenter.loadVideos,
      itemBuilder: (context, i) => _VideoCard(video: _videos[i]),
    );
  }
}

class _VideoCard extends StatelessWidget {
  final VideoItem video;

  const _VideoCard({required this.video});

  Future<void> _open(BuildContext context) async {
    final uri = Uri.tryParse(video.link);
    final opened =
        uri != null &&
        await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open this video.')),
      );
    }
  }

  static String _shortDate(String pubDate) {
    final parts = pubDate.split(' ');
    return parts.length >= 4 ? parts.sublist(1, 4).join(' ') : pubDate;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => VideoPlayerPage(video: video)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (video.thumbnailUrl.isNotEmpty)
                      Image.network(
                        video.thumbnailUrl,
                        fit: BoxFit.cover,
                        cacheWidth: 960,
                        errorBuilder: (_, _, _) => _placeholder(),
                      )
                    else
                      _placeholder(),
                    const Center(
                      child: Icon(
                        Icons.play_circle_fill,
                        size: 56,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(video.title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              _shortDate(video.pubDate),
              style: theme.textTheme.bodySmall?.copyWith(
                color: Colors.grey[700],
              ),
            ),
            if (video.description.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                video.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _placeholder() => Container(
    color: Colors.grey.shade300,
    alignment: Alignment.center,
    child: const Icon(Icons.ondemand_video, size: 48, color: Colors.grey),
  );
}

class _FeedBody extends StatelessWidget {
  final bool isLoading;
  final String? errorMessage;
  final int itemCount;
  final Future<void> Function() onRefresh;
  final IndexedWidgetBuilder itemBuilder;

  const _FeedBody({
    required this.isLoading,
    required this.errorMessage,
    required this.itemCount,
    required this.onRefresh,
    required this.itemBuilder,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading && itemCount == 0) {
      return const Center(child: CircularProgressIndicator());
    }

    if (errorMessage != null && itemCount == 0) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              ElevatedButton(onPressed: onRefresh, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.separated(
        itemCount: itemCount,
        itemBuilder: itemBuilder,
        separatorBuilder: (_, _) => const Divider(height: 1),
      ),
    );
  }
}
