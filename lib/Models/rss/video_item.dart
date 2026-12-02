import 'package:xml/xml.dart';

/// One video from the NutritionFacts.org videos feed
/// (https://nutritionfacts.org/videos/feed/).
class VideoItem {
  final String title;
  final String link;
  final String commentsUrl;
  final String author;
  final String pubDate;
  final String guid;
  final String description;
  final String content;
  final String commentRssUrl;
  final int commentCount;

  /// Thumbnail image (from <media:content medium="image">).
  final String thumbnailUrl;

  /// The video file itself (from <enclosure>).
  final String videoUrl;
  final String videoType; // e.g. video/mp4, video/quicktime
  final int videoSizeBytes;

  /// Topics from <media:keywords>, e.g. ["How Not to Hurt", "pain"].
  final List<String> keywords;

  const VideoItem({
    required this.title,
    required this.link,
    required this.commentsUrl,
    required this.author,
    required this.pubDate,
    required this.guid,
    required this.description,
    required this.content,
    required this.commentRssUrl,
    required this.commentCount,
    required this.thumbnailUrl,
    required this.videoUrl,
    required this.videoType,
    required this.videoSizeBytes,
    required this.keywords,
  });

  /// The video file without the Blubrry tracking redirect.
  /// Apple's player needs a server that supports byte-range requests,
  /// and the redirect doesn't.
  String get directVideoUrl => videoUrl.replaceFirst(
    'https://media.blubrry.com/nutritionfacts/',
    'https://',
  );

  /// Parses a single <item>...</item> string.
  factory VideoItem.fromXml(String xml) =>
      VideoItem.fromElement(XmlDocument.parse(xml).rootElement);

  /// Parses an <item> element that has already been parsed.
  factory VideoItem.fromElement(XmlElement item) {
    String text(String name) => item.getElement(name)?.innerText.trim() ?? '';

    final enclosure = item.getElement('enclosure');
    final image = item
        .findElements('media:content')
        .firstWhere(
          (e) => e.getAttribute('medium') == 'image',
          orElse: () => XmlElement(XmlName('media:content')),
        );

    final keywords = text('media:keywords')
        .split(',')
        .map((k) => k.trim())
        .where((k) => k.isNotEmpty)
        .toList();

    final author = text('dc:creator');

    return VideoItem(
      title: text('title'),
      link: text('link'),
      commentsUrl: text('comments'),
      author: author.isEmpty ? 'NutritionFacts.org author' : author,
      pubDate: text('pubDate'),
      guid: text('guid'),
      description: text('description'),
      content: text('content:encoded'),
      commentRssUrl: text('wfw:commentRss'),
      commentCount: int.tryParse(text('slash:comments')) ?? 0,
      thumbnailUrl: image.getAttribute('url') ?? '',
      videoUrl: enclosure?.getAttribute('url') ?? '',
      videoType: enclosure?.getAttribute('type') ?? '',
      videoSizeBytes:
          int.tryParse(enclosure?.getAttribute('length') ?? '') ?? 0,
      keywords: keywords,
    );
  }

  /// Parses a whole videos feed into a list of videos.
  static List<VideoItem> listFromFeed(String feedXml) {
    final channel = XmlDocument.parse(feedXml).findAllElements('channel').first;
    return channel.findElements('item').map(VideoItem.fromElement).toList();
  }
}
