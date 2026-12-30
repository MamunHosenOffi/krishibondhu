import 'package:cloud_firestore/cloud_firestore.dart';

class AgriTipModel {
  final String id;
  final String titleBn;
  final String titleEn;
  final String descriptionBn;
  final String descriptionEn;
  final String categoryBn;
  final String categoryEn;
  final String sourceName; // e.g., BRRI, BARI, DAE, FAO, Admin
  final String season;
  final String? pdfUrl;
  final List<String> tags; // PDF-এর ভেতরের মূল বিষয়/কীওয়ার্ড সার্চের জন্য
  final bool isInternational;
  final DateTime createdAt;

  const AgriTipModel({
    required this.id,
    required this.titleBn,
    required this.titleEn,
    required this.descriptionBn,
    required this.descriptionEn,
    required this.categoryBn,
    required this.categoryEn,
    this.sourceName = 'কৃষিবন্ধু টিম',
    this.season = 'সারাবছর',
    this.pdfUrl,
    this.tags = const [],
    this.isInternational = false,
    required this.createdAt,
  });

  String title(bool isBn) => isBn ? titleBn : titleEn;
  String description(bool isBn) => isBn ? descriptionBn : descriptionEn;
  String category(bool isBn) => isBn ? categoryBn : categoryEn;

  bool matchesQuery(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return titleBn.toLowerCase().contains(q) ||
        titleEn.toLowerCase().contains(q) ||
        descriptionBn.toLowerCase().contains(q) ||
        descriptionEn.toLowerCase().contains(q) ||
        categoryBn.toLowerCase().contains(q) ||
        categoryEn.toLowerCase().contains(q) ||
        sourceName.toLowerCase().contains(q) ||
        tags.any((t) => t.toLowerCase().contains(q));
  }

  factory AgriTipModel.fromMap(Map<String, dynamic> map, String docId) {
    DateTime parsedDate = DateTime.now();
    final rawDate = map['createdAt'];
    if (rawDate is Timestamp) {
      parsedDate = rawDate.toDate();
    } else if (rawDate is String) {
      parsedDate = DateTime.tryParse(rawDate) ?? DateTime.now();
    }

    final rawTags = map['tags'];
    final List<String> parsedTags = rawTags is List
        ? rawTags
              .map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toList()
        : <String>[];

    final titleFallback = (map['title'] ?? '').toString().trim();
    final descFallback = (map['description'] ?? map['content'] ?? '')
        .toString()
        .trim();
    final catFallback = (map['category'] ?? 'অ্যাডমিন গাইড').toString().trim();

    final resolvedTitleBn = (map['titleBn'] ?? titleFallback).toString().trim();
    final resolvedTitleEn = (map['titleEn'] ?? resolvedTitleBn)
        .toString()
        .trim();
    final resolvedDescBn = (map['descriptionBn'] ?? descFallback)
        .toString()
        .trim();
    final resolvedDescEn = (map['descriptionEn'] ?? resolvedDescBn)
        .toString()
        .trim();

    return AgriTipModel(
      id: docId,
      titleBn: resolvedTitleBn,
      titleEn: resolvedTitleEn.isEmpty ? resolvedTitleBn : resolvedTitleEn,
      descriptionBn: resolvedDescBn,
      descriptionEn: resolvedDescEn.isEmpty ? resolvedDescBn : resolvedDescEn,
      categoryBn: (map['categoryBn'] ?? catFallback).toString().trim(),
      categoryEn: (map['categoryEn'] ?? catFallback).toString().trim(),
      sourceName: (map['sourceName'] ?? map['authorName'] ?? 'Admin')
          .toString()
          .trim(),
      season: (map['season'] ?? 'সারাবছর').toString().trim(),
      pdfUrl: map['pdfUrl']?.toString().trim(),
      tags: parsedTags,
      isInternational: map['isInternational'] == true,
      createdAt: parsedDate,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'titleBn': titleBn,
      'titleEn': titleEn,
      'descriptionBn': descriptionBn,
      'descriptionEn': descriptionEn,
      'categoryBn': categoryBn,
      'categoryEn': categoryEn,
      'sourceName': sourceName,
      'season': season,
      if (pdfUrl != null && pdfUrl!.isNotEmpty) 'pdfUrl': pdfUrl,
      'tags': tags,
      'isInternational': isInternational,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
