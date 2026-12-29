import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/enums.dart';

/// 앱에 포함된 응원 문구 하나.
class CheerPhrase {
  const CheerPhrase({
    required this.id,
    required this.style,
    required this.times,
    required this.text,
    this.author,
  });

  factory CheerPhrase.fromJson(Map<String, dynamic> json) => CheerPhrase(
    id: json['id'] as String,
    style: CheerStyle.values.byName(json['style'] as String),
    times: {
      for (final time in json['times'] as List)
        TimeSlot.values.byName(time as String),
    },
    text: json['text'] as String,
    author: json['author'] as String?,
  );

  final String id;
  final CheerStyle style;
  final Set<TimeSlot> times;
  final String text;
  final String? author;
}

List<CheerPhrase> parsePhrases(String source) => [
  for (final item in jsonDecode(source) as List)
    CheerPhrase.fromJson(item as Map<String, dynamic>),
];

final phrasesProvider = FutureProvider<List<CheerPhrase>>(
  (ref) async => parsePhrases(
    await rootBundle.loadString('assets/content/cheers_sample.json'),
  ),
);
