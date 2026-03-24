// ============================================================
//  models/summary.dart — Model data ringkasan
// ============================================================

class Summary {
  final int? id;
  final String url;
  final String summary;
  final String source;
  final String language;
  final bool fromCache;
  final int wordCount;
  final int transcriptWordCount;
  final DateTime createdAt;

  Summary({
    this.id,
    required this.url,
    required this.summary,
    required this.source,
    required this.language,
    this.fromCache = false,
    required this.wordCount,
    required this.transcriptWordCount,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'url': url,
        'summary': summary,
        'source': source,
        'language': language,
        'word_count': wordCount,
        'transcript_word_count': transcriptWordCount,
        'created_at': createdAt.toIso8601String(),
      };

  factory Summary.fromMap(Map<String, dynamic> map) => Summary(
        id: map['id'],
        url: map['url'],
        summary: map['summary'],
        source: map['source'],
        language: map['language'] ?? 'auto',
        wordCount: map['word_count'],
        transcriptWordCount: map['transcript_word_count'],
        createdAt: DateTime.parse(map['created_at']),
      );

  factory Summary.fromJson(Map<String, dynamic> json, String url) => Summary(
        url: url,
        summary: json['summary'],
        source: json['source'],
        language: json['language'] ?? 'auto',
        fromCache: json['from_cache'] ?? false,
        wordCount: json['word_count'],
        transcriptWordCount: json['transcript_word_count'],
        createdAt: DateTime.now(),
      );
}
