import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:fl_chart/fl_chart.dart';

class AIHelperScreen extends StatefulWidget {
  @override
  _AIHelperScreenState createState() => _AIHelperScreenState();
}

class _AIHelperScreenState extends State<AIHelperScreen> {
  late final GenerativeModel _model;
  String _output = '';
  File? _selectedFile;
  List<PieChartSectionData> _pieChartData = [];
  int _atsScore = 0;
  bool _isLoading = false;
  bool _isPickingFile = false; // ✅ FIX

  final List<String> _atsKeywords = [
    "python",
    "java",
    "communication",
    "leadership",
    "project management",
    "teamwork",
    "data analysis",
    "marketing",
    "sales",
    "customer service",
    "research",
    "design",
    "develop",
    "aws",
    "cloud",
    "data science",
    "machine learning",
    "software engineering",
    "problem-solving",
    "management",
  ];

  @override
  void initState() {
    super.initState();
    _model = GenerativeModel(
      model: 'gemini-3.1-flash-lite-preview',
      apiKey: 'AIzaSyAbTZfkcfs0K8JIqUZ6jk_1mbRVO5X270s', // 🔴 replace
    );
  }

  // ✅ FIXED FILE PICKER
  Future<void> _pickFile() async {
    if (_isPickingFile) return;

    _isPickingFile = true;

    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (result != null && result.files.isNotEmpty) {
        setState(() {
          _selectedFile = File(result.files.single.path!);
          _output = '';
          _pieChartData.clear();
          _atsScore = 0;
        });
      }
    } catch (e) {
      print("File picker error: $e");
    } finally {
      _isPickingFile = false;
    }
  }

  Future<String> _extractTextFromPDF(File file) async {
    final bytes = await file.readAsBytes();
    final PdfDocument document = PdfDocument(inputBytes: bytes);
    String text = PdfTextExtractor(document).extractText();
    document.dispose();
    return text;
  }

  String cleanText(String input) {
    return input
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'[^\x20-\x7E]'), '')
        .trim();
  }

  // ✅ IMPROVED ATS LOGIC
  int calculateATSScore(String text) {
    if (text.isEmpty) return 0;

    int matched = 0;

    for (String keyword in _atsKeywords) {
      if (text.toLowerCase().contains(keyword.toLowerCase())) {
        matched++;
      }
    }

    return ((matched / _atsKeywords.length) * 100).toInt();
  }

  void _analyzeResponse(String text) {
    int atsScore = calculateATSScore(text);

    setState(() {
      _atsScore = atsScore;
      _pieChartData = [
        PieChartSectionData(
          value: atsScore.toDouble(),
          title: 'ATS: $atsScore%',
          color: Colors.green,
          radius: 50,
        ),
        PieChartSectionData(
          value: (100 - atsScore).toDouble(),
          title: 'Improve: ${100 - atsScore}%',
          color: Colors.red,
          radius: 50,
        ),
      ];
    });
  }

  Future<void> _getSuggestionsAndDebug() async {
    if (_selectedFile == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      String fileContent = await _extractTextFromPDF(_selectedFile!);
      String cleanedContent = cleanText(fileContent);

      // ✅ DEBUG PRINT (VERY IMPORTANT)
      print("========== PDF TEXT ==========");
      print(cleanedContent);
      print("========== END ==========");

      // ❗ HANDLE EMPTY TEXT
      if (cleanedContent.isEmpty) {
        setState(() {
          _output =
              "❌ Could not read PDF text.\n\n👉 Use a text-based resume (not scanned image).";
        });
        return;
      }

      final prompt = '''
Analyze this resume:

$cleanedContent

Give improvements and ATS suggestions.
''';

      final response = await _model.generateContent([
        Content.text(prompt)
      ]);

      setState(() {
        _output = response.text ?? "No suggestions";
      });

      // ✅ ATS from RESUME TEXT
      _analyzeResponse(cleanedContent);

    } catch (e) {
      setState(() {
        _output = "Error: $e";
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("AI Helper")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            ElevatedButton(
              onPressed: _isPickingFile ? null : _pickFile,
              child: Text("Upload PDF"),
            ),

            SizedBox(height: 10),

            if (_selectedFile != null)
              Text("File: ${_selectedFile!.path.split('/').last}"),

            SizedBox(height: 20),

            ElevatedButton(
              onPressed: _isLoading ? null : _getSuggestionsAndDebug,
              child: Text("Analyze"),
            ),

            SizedBox(height: 20),

            if (_isLoading) CircularProgressIndicator(),

            if (!_isLoading)
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      if (_pieChartData.isNotEmpty)
                        SizedBox(
                          height: 200,
                          child: PieChart(
                            PieChartData(sections: _pieChartData),
                          ),
                        ),

                      SizedBox(height: 20),

                      _output.isNotEmpty
                          ? MarkdownBody(data: _output)
                          : Text("Result will appear here"),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}