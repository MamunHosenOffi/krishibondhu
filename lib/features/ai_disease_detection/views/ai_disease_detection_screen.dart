import 'dart:convert';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import '../../../core/theme/app_colors.dart';
import '../../authentication/models/user_model.dart';

class AiDiseaseDetectionScreen extends StatefulWidget {
  final ValueNotifier<bool> isBanglaNotifier;
  final UserModel user;

  const AiDiseaseDetectionScreen({
    super.key,
    required this.isBanglaNotifier,
    required this.user,
  });

  @override
  State<AiDiseaseDetectionScreen> createState() =>
      _AiDiseaseDetectionScreenState();
}

class _AiDiseaseDetectionScreenState extends State<AiDiseaseDetectionScreen> {
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _symptomCtrl = TextEditingController();

  Uint8List? _imageBytes;
  String _mimeType = 'image/jpeg';
  bool _isAnalyzing = false;
  String? _analysisResult;
  String? _usedModel;
  String? _errorText;

  @override
  void dispose() {
    _symptomCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? file = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (file == null) return;

      final bytes = await file.readAsBytes();
      final name = file.name.toLowerCase();
      final mime = name.endsWith('.png')
          ? 'image/png'
          : name.endsWith('.webp')
          ? 'image/webp'
          : 'image/jpeg';

      if (!mounted) return;
      setState(() {
        _imageBytes = bytes;
        _mimeType = mime;
        _analysisResult = null;
        _usedModel = null;
        _errorText = null;
      });
    } catch (_) {
      if (!mounted) return;
      final isBn = widget.isBanglaNotifier.value;
      setState(() {
        _errorText = isBn
            ? 'ছবি নির্বাচন করা যায়নি। অনুগ্রহ করে আবার চেষ্টা করুন।'
            : 'Could not pick image. Please try again.';
      });
    }
  }

  Future<void> _analyzeDisease() async {
    final isBn = widget.isBanglaNotifier.value;
    if (_imageBytes == null) {
      setState(() {
        _errorText = isBn
            ? 'অনুগ্রহ করে আগে ফসলের পাতার একটি ছবি নির্বাচন করুন।'
            : 'Please select a crop leaf image first.';
      });
      return;
    }

    final apiKey = dotenv.env['GEMINI_API_KEY']?.trim() ?? '';
    if (apiKey.isEmpty) {
      setState(() {
        _errorText = isBn
            ? '.env ফাইলে GEMINI_API_KEY পাওয়া যায়নি।'
            : 'GEMINI_API_KEY not found in .env file.';
      });
      return;
    }

    setState(() {
      _isAnalyzing = true;
      _errorText = null;
      _analysisResult = null;
      _usedModel = null;
    });

    final extraSymptoms = _symptomCtrl.text.trim();
    final prompt = isBn
        ? '''
তুমি বাংলাদেশের একজন অভিজ্ঞ কৃষি রোগ বিশেষজ্ঞ। প্রদত্ত ফসল/পাতার ছবিটি বিশ্লেষণ করো।
${extraSymptoms.isNotEmpty ? 'কৃষকের দেওয়া অতিরিক্ত তথ্য: $extraSymptoms' : ''}

নিচের ফরম্যাটে পরিষ্কারভাবে উত্তর দাও:
১. ফসল ও রোগের নাম: (সম্ভাব্য রোগ বা পোকামাকড়, যদি সুস্থ হয় তবে "সুস্থ" লিখো)
২. লক্ষণ ও কারণ:
৩. জৈব ও ঘরোয়া প্রতিকার:
৪. রাসায়নিক প্রতিকার (প্রয়োজনে, সঠিক ব্যবহারবিধিসহ):
৫. প্রতিরোধমূলক ব্যবস্থা:
'''
        : '''
You are an experienced agricultural plant pathologist in Bangladesh. Analyze the provided crop/leaf image.
${extraSymptoms.isNotEmpty ? 'Additional notes from farmer: $extraSymptoms' : ''}

Provide a clear response in the following format:
1. Crop & Disease Name: (likely disease or pest, or write "Healthy" if no issue)
2. Symptoms & Cause:
3. Organic / Home Remedy:
4. Chemical Control (if needed, with safe usage guidance):
5. Prevention:
''';

    final base64Image = base64Encode(_imageBytes!);
    final List<String> modelsToTry = [
      'gemini-3.8-flash',
      'gemini-3.5-flash',
      'gemini-3.5-flash-lite',
    ];

    Object? lastError;
    String? text;
    String? usedModel;

    for (final modelName in modelsToTry) {
      try {
        final uri = Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/$modelName:generateContent?key=$apiKey',
        );
        final res = await http
            .post(
              uri,
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'contents': [
                  {
                    'parts': [
                      {'text': prompt},
                      {
                        'inline_data': {
                          'mime_type': _mimeType,
                          'data': base64Image,
                        },
                      },
                    ],
                  },
                ],
              }),
            )
            .timeout(const Duration(seconds: 30));

        if (res.statusCode == 200) {
          final data = jsonDecode(res.body) as Map<String, dynamic>;
          final candidates = data['candidates'] as List<dynamic>?;
          final firstContent = candidates?.isNotEmpty == true
              ? (candidates!.first as Map<String, dynamic>)['content']
                    as Map<String, dynamic>?
              : null;
          final parts = firstContent?['parts'] as List<dynamic>?;
          final candidate = parts?.isNotEmpty == true
              ? (parts!.first as Map<String, dynamic>)['text']
                    ?.toString()
                    .trim()
              : null;

          if (candidate != null && candidate.isNotEmpty) {
            text = candidate;
            usedModel = modelName;
            break;
          }
        } else {
          lastError = '($modelName) ${res.statusCode}: ${res.body}';
        }
      } catch (e) {
        lastError = e;
      }
    }

    if (text == null || text.isEmpty) {
      if (!mounted) return;
      setState(() {
        _isAnalyzing = false;
        _errorText = isBn
            ? 'বিশ্লেষণ করতে সমস্যা হয়েছে:\n$lastError'
            : 'Analysis failed:\n$lastError';
      });
      return;
    }

    try {
      await FirebaseFirestore.instance.collection('disease_scans').add({
        'userId': widget.user.uid,
        'zilla': widget.user.zilla,
        'upazila': widget.user.upazila,
        'extraNotes': extraSymptoms,
        'result': text,
        'modelUsed': usedModel,
        'lang': isBn ? 'bn' : 'en',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      _analysisResult = text;
      _usedModel = usedModel;
      _isAnalyzing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: widget.isBanglaNotifier,
      builder: (context, isBn, _) {
        return Scaffold(
          backgroundColor: const Color(0xFFF6F9F7),
          appBar: AppBar(
            backgroundColor: AppColors.aiPrimary,
            foregroundColor: Colors.white,
            title: Text(
              isBn ? 'AI রোগ শনাক্তকরণ' : 'AI Disease Detection',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  height: 230,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppColors.aiPrimary.withValues(alpha: 0.3),
                      width: 1.5,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _imageBytes != null
                      ? Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.memory(_imageBytes!, fit: BoxFit.cover),
                            Positioned(
                              top: 8,
                              right: 8,
                              child: CircleAvatar(
                                backgroundColor: Colors.black54,
                                child: IconButton(
                                  icon: const Icon(
                                    Icons.close,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                  onPressed: () => setState(() {
                                    _imageBytes = null;
                                    _analysisResult = null;
                                    _usedModel = null;
                                    _errorText = null;
                                  }),
                                ),
                              ),
                            ),
                          ],
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.document_scanner_outlined,
                              size: 56,
                              color: AppColors.aiPrimary.withValues(alpha: 0.7),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              isBn
                                  ? 'ফসলের পাতার স্পষ্ট ছবি তুলুন বা নির্বাচন করুন'
                                  : 'Capture or select a clear crop leaf photo',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.grey.shade700,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _isAnalyzing
                            ? null
                            : () => _pickImage(ImageSource.camera),
                        icon: const Icon(Icons.camera_alt_outlined),
                        label: Text(isBn ? 'ক্যামেরা' : 'Camera'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.aiPrimary,
                          side: BorderSide(color: AppColors.aiPrimary),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _isAnalyzing
                            ? null
                            : () => _pickImage(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined),
                        label: Text(isBn ? 'গ্যালারি' : 'Gallery'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.aiPrimary,
                          side: BorderSide(color: AppColors.aiPrimary),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _symptomCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: isBn
                        ? 'অতিরিক্ত লক্ষণ (ঐচ্ছিক)'
                        : 'Additional symptoms (optional)',
                    hintText: isBn
                        ? 'যেমন: পাতা হলুদ হয়ে যাচ্ছে, দাগ পড়ছে...'
                        : 'e.g., yellowing leaves, brown spots...',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  onPressed: _isAnalyzing ? null : _analyzeDisease,
                  icon: _isAnalyzing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.auto_awesome),
                  label: Text(
                    _isAnalyzing
                        ? (isBn
                              ? 'AI বিশ্লেষণ করছে...'
                              : 'Analyzing with AI...')
                        : (isBn ? 'রোগ শনাক্ত করুন' : 'Detect Disease'),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.aiPrimary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                if (_errorText != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.red.shade200),
                    ),
                    child: SelectableText(
                      _errorText!,
                      style: TextStyle(color: Colors.red.shade800),
                    ),
                  ),
                ],
                if (_analysisResult != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.aiPrimary.withValues(alpha: 0.35),
                        width: 1.2,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.verified,
                              color: AppColors.aiPrimary,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                isBn
                                    ? 'AI বিশ্লেষণের ফলাফল'
                                    : 'AI Analysis Result',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.aiPrimary,
                                ),
                              ),
                            ),
                            if (_usedModel != null)
                              Text(
                                _usedModel!,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                          ],
                        ),
                        const Divider(height: 18),
                        SelectableText(
                          _analysisResult!,
                          style: const TextStyle(fontSize: 14, height: 1.55),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
