import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'rss_feed.dart';
import 'video_item.dart';

class FeedRepository {
  FeedRepository({http.Client? client}) : _client = client ?? http.Client();

  static final articlesUrl = Uri.parse('https://nutritionfacts.org/feed');
  static final videosUrl = Uri.parse('https://nutritionfacts.org/videos/feed');

  /// Feeds shown on the Articles tab.
  static final feedUrls = [articlesUrl];

  final http.Client _client;

  Future<String> _get(Uri url) async {
    debugPrint('Fetching $url');
    final sw = Stopwatch()..start();
    final response = await _client.get(url);
    debugPrint(
      'Got $url (${response.statusCode}, '
      '${response.bodyBytes.length} bytes) in ${sw.elapsedMilliseconds} ms',
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to load $url (HTTP ${response.statusCode})');
    }
    return utf8.decode(response.bodyBytes);
  }

  Future<RssFeed> fetchFeed(Uri url) async {
    final body = await _get(url);
    final sw = Stopwatch()..start();
    final feed = RssFeed.parse(body);
    debugPrint('Parsed $url in ${sw.elapsedMilliseconds} ms');
    return feed;
  }

  Future<List<VideoItem>> fetchVideos() async =>
      VideoItem.listFromFeed(await _get(videosUrl));

  Future<List<RssFeed>> fetchFeeds() async {
    final results = await Future.wait(
      feedUrls.map((url) async {
        try {
          return await fetchFeed(url);
        } catch (e, stack) {
          debugPrint('Feed $url failed: $e\n$stack');
          return null;
        }
      }),
    );

    final feeds = results.whereType<RssFeed>().toList();
    if (feeds.isEmpty) throw Exception('Failed to load any feeds');
    return feeds;
  }

  void dispose() {
    _client.close();
  }
}
