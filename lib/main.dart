import 'dart:typed_data'; // For Uint8List
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:flutter/material.dart';
import 'pdf_text_autofix.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:file_picker/file_picker.dart';
import 'music.dart';
import 'settings.dart';
import 'package:firebase_core/firebase_core.dart';
import 'audio_service.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  static _MyAppState of(BuildContext context) =>
      context.findAncestorStateOfType<_MyAppState>()!;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  bool isDarkMode = false;
  double fontScale = 1.0;

  void toggleDarkMode(bool value) {
    setState(() {
      isDarkMode = value;
    });
  }

  void setFontScale(double value) {
    setState(() {
      fontScale = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = isDarkMode ? Colors.black : Colors.white;
    final headerColor = isDarkMode ? Colors.grey.shade900 : Colors.lightBlue;
    final textColor = isDarkMode ? Colors.white : Colors.black;

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      builder: (context, child) {
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: child,
          ),
        );
      },
      home: HomeScreen(
        isDarkMode: isDarkMode,
        fontScale: fontScale,
        bgColor: bgColor,
        headerColor: headerColor,
        textColor: textColor,
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  final bool isDarkMode;
  final double fontScale;
  final Color bgColor;
  final Color headerColor;
  final Color textColor;

  const HomeScreen({
    super.key,
    required this.isDarkMode,
    required this.fontScale,
    required this.bgColor,
    required this.headerColor,
    required this.textColor,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  late PageController _pageController;

  bool _showPlayerOverlay = false;
  Uint8List? _openedPdfBytes;
  String _openedPdfTitle = '';

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _togglePlayerOverlay() {
    setState(() {
      _showPlayerOverlay = !_showPlayerOverlay;
    });
  }

  void _openPdf(Uint8List bytes, String title) {
    setState(() {
      _openedPdfBytes = bytes;
      _openedPdfTitle = title;
      _currentIndex = 0;
    });
    _pageController.jumpToPage(0);
  }

  void _closePdf() {
    setState(() {
      _openedPdfBytes = null;
      _openedPdfTitle = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final audio = AudioService.instance;
    final textColor = widget.textColor;
    final isPdfOpen = _currentIndex == 0 && _openedPdfBytes != null;
    final pages = [
      HomePage(
        isDarkMode: widget.isDarkMode,
        textColor: widget.textColor,
        fontScale: widget.fontScale,
        openedPdfBytes: _openedPdfBytes,
        openedPdfTitle: _openedPdfTitle,
        onOpenPdf: _openPdf,
      ),
      MusicPage(isDarkMode: widget.isDarkMode, textColor: widget.textColor),
      const SettingsPage(),
    ];

    final persistentPlayerBar = (audio.currentIndex != null)
        ? GestureDetector(
            onTap: _togglePlayerOverlay,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: widget.isDarkMode
                    ? Colors.grey.shade900
                    : Colors.blue.shade50,
                border: Border(
                  top: BorderSide(
                    color: widget.isDarkMode
                        ? Colors.white24
                        : Colors.grey.shade300,
                  ),
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.music_note, color: textColor),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      "Now Playing",
                      style: TextStyle(color: textColor),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    onPressed: () async {
                      if (audio.isPlaying) {
                        await audio.pause();
                      } else {
                        await audio.resume();
                      }
                      setState(() {});
                    },
                    icon: Icon(
                      audio.isPlaying ? Icons.pause : Icons.play_arrow,
                      color: textColor,
                    ),
                  ),
                ],
              ),
            ),
          )
        : const SizedBox.shrink();

    final playerOverlay = _showPlayerOverlay && audio.currentIndex != null
        ? Positioned.fill(
            child: GestureDetector(
              onTap: _togglePlayerOverlay,
              child: Container(
                color: Colors.black.withOpacity(0.7),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    margin: const EdgeInsets.symmetric(horizontal: 24),
                    decoration: BoxDecoration(
                      color: widget.isDarkMode
                          ? Colors.grey[900]
                          : Colors.white,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.music_note, size: 64, color: textColor),
                        const SizedBox(height: 16),
                        Text(
                          "Song Title",
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: textColor,
                          ),
                        ),
                        const SizedBox(height: 24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.skip_previous),
                              onPressed: () {},
                              color: textColor,
                            ),
                            IconButton(
                              icon: Icon(
                                audio.isPlaying
                                    ? Icons.pause
                                    : Icons.play_arrow,
                              ),
                              onPressed: () async {
                                if (audio.isPlaying) {
                                  await audio.pause();
                                } else {
                                  await audio.resume();
                                }
                                setState(() {});
                              },
                              color: textColor,
                              iconSize: 36,
                            ),
                            IconButton(
                              icon: const Icon(Icons.skip_next),
                              onPressed: () {},
                              color: textColor,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          )
        : const SizedBox.shrink();

    return Stack(
      children: [
        Scaffold(
          backgroundColor: widget.bgColor,
          appBar: AppBar(
            backgroundColor: widget.headerColor,
            automaticallyImplyLeading: false,
            leading: isPdfOpen
                ? IconButton(
                    icon: Icon(Icons.arrow_back, color: widget.textColor),
                    onPressed: _closePdf,
                  )
                : null,
            title: Text(
              isPdfOpen
                  ? (_openedPdfTitle.isEmpty ? "Document" : _openedPdfTitle)
                  : "StoryBeats",
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 20,
                color: widget.textColor,
              ),
            ),
            centerTitle: true,
          ),
          body: PageView(
            controller: _pageController,
            physics: const NeverScrollableScrollPhysics(),
            children: pages,
          ),
          bottomNavigationBar: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              persistentPlayerBar,
              BottomNavigationBar(
                currentIndex: _currentIndex,
                onTap: (index) {
                  _pageController.animateToPage(
                    index,
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                  );
                  setState(() => _currentIndex = index);
                },
                type: BottomNavigationBarType.fixed,
                backgroundColor: widget.headerColor,
                selectedItemColor: Colors.white,
                unselectedItemColor: Colors.white70,
                items: const [
                  BottomNavigationBarItem(
                    icon: Icon(Icons.home),
                    label: "Home",
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.music_note),
                    label: "Music",
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.settings),
                    label: "Settings",
                  ),
                ],
              ),
            ],
          ),
        ),
        playerOverlay,
      ],
    );
  }
}

class HomePage extends StatefulWidget {
  final bool isDarkMode;
  final Color textColor;
  final double fontScale;
  final Uint8List? openedPdfBytes;
  final String openedPdfTitle;
  final void Function(Uint8List bytes, String title) onOpenPdf;

  const HomePage({
    super.key,
    required this.isDarkMode,
    required this.textColor,
    required this.fontScale,
    required this.openedPdfBytes,
    required this.openedPdfTitle,
    required this.onOpenPdf,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Map<String, dynamic>> files = [];
  String _openedPdfText = '';
  bool _isExtractingText = false;
  String? _pdfTextError;

  @override
  void initState() {
    super.initState();
    _maybeExtractOpenedPdfText(widget.openedPdfBytes);
  }

  @override
  void didUpdateWidget(covariant HomePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.openedPdfBytes, widget.openedPdfBytes)) {
      _maybeExtractOpenedPdfText(widget.openedPdfBytes);
    }
  }

  Future<void> _maybeExtractOpenedPdfText(Uint8List? bytes) async {
    if (bytes == null) {
      if (!mounted) return;
      setState(() {
        _openedPdfText = '';
        _isExtractingText = false;
        _pdfTextError = null;
      });
      return;
    }

    setState(() {
      _isExtractingText = true;
      _pdfTextError = null;
      _openedPdfText = '';
    });

    try {
      final document = PdfDocument(inputBytes: bytes);
      final extracted = PdfTextExtractor(document).extractText();
      document.dispose();

      if (!mounted) return;
      final fixed = autoFixExtractedPdfText(extracted.trim());
      setState(() {
        _openedPdfText = fixed;
        _isExtractingText = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isExtractingText = false;
        _pdfTextError = 'Could not read PDF text.';
      });
    }
  }

  Future<void> pickFile() async {
    if (!mounted) return;

    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        withData: true,
      );

      if (!mounted || result == null) return;

      final file = result.files.first;
      final bytes = file.bytes;

      if (bytes == null) return;

      setState(() {
        files.add({"title": file.name, "type": "PDF", "bytes": bytes});
      });
    } catch (e) {
      debugPrint("FilePicker error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = widget.isDarkMode;
    final textColor = widget.textColor;
    final fontScale = widget.fontScale;
    final openedPdfBytes = widget.openedPdfBytes;

    return Container(
      color: isDarkMode ? Colors.black : Colors.white,
      padding: const EdgeInsets.all(16),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        switchInCurve: Curves.easeOut,
        switchOutCurve: Curves.easeIn,
        transitionBuilder: (child, animation) {
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(1, 0),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          );
        },
        child: openedPdfBytes != null
            ? Container(
                key: const ValueKey('pdf-viewer'),
                color: isDarkMode ? Colors.black : Colors.white,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Paragraph breaks from the PDF are kept; only obvious wrapped lines are joined.',
                      style: TextStyle(
                        color: isDarkMode ? Colors.white70 : Colors.black54,
                        fontSize: 12 * fontScale,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: _isExtractingText
                          ? const Center(child: CircularProgressIndicator())
                          : _pdfTextError != null
                          ? Center(
                              child: Text(
                                _pdfTextError!,
                                textAlign: TextAlign.center,
                                style: TextStyle(color: textColor),
                              ),
                            )
                          : _openedPdfText.isEmpty
                          ? Center(
                              child: Text(
                                'No extractable text in this PDF (try a text-based PDF, not a scan).',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: textColor),
                              ),
                            )
                          : SingleChildScrollView(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: SelectableText(
                                _openedPdfText,
                                style: TextStyle(
                                  color: textColor,
                                  fontSize: 15 * fontScale,
                                  height: 1.45,
                                ),
                              ),
                            ),
                    ),
                  ],
                ),
              )
            : Column(
                key: const ValueKey('library-view'),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Library",
                    style: TextStyle(
                      fontSize: 22 * fontScale,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 16),
                  GestureDetector(
                    onTap: pickFile,
                    child: DottedBorder(
                      borderType: BorderType.RRect,
                      radius: const Radius.circular(12),
                      dashPattern: const [6, 4],
                      color: Colors.grey,
                      child: Container(
                        height: 140,
                        width: double.infinity,
                        alignment: Alignment.center,
                        child: Text(
                          "Upload File Here",
                          style: TextStyle(
                            fontSize: 16 * fontScale,
                            fontWeight: FontWeight.bold,
                            color: textColor,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Expanded(
                    child: GridView.builder(
                      itemCount: files.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                          ),
                      itemBuilder: (context, index) {
                        final file = files[index];
                        return GestureDetector(
                          onTap: () {
                            if (file["type"] == "PDF" &&
                                file["bytes"] != null) {
                              widget.onOpenPdf(
                                file["bytes"] as Uint8List,
                                (file["title"] ?? "PDF").toString(),
                              );
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isDarkMode
                                  ? Colors.grey.shade900
                                  : Colors.blue.shade50,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(Icons.insert_drive_file, color: textColor),
                                const SizedBox(height: 10),
                                Text(
                                  (file["title"] ?? "").toString(),
                                  style: TextStyle(
                                    fontSize: 14 * fontScale,
                                    color: textColor,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const Spacer(),
                                Text(
                                  (file["type"] ?? "").toString(),
                                  style: TextStyle(
                                    fontSize: 12 * fontScale,
                                    color: isDarkMode
                                        ? Colors.white60
                                        : Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
