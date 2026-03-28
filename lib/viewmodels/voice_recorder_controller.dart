import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_recognition_error.dart';

// ── Supported quick-switch languages ──────────────────────────
// These are shown as pill buttons. Others are still accessible
// via the full dropdown if the device has them installed.
const List<Map<String, String>> _preferredLocales = [
  {'id': 'en_US',  'label': 'English',   'flag': '🇺🇸'},
  {'id': 'en_IN',  'label': 'English IN', 'flag': '🇮🇳'},
  {'id': 'ml_IN',  'label': 'മലയാളം',    'flag': '🇮🇳'},
];

class VoiceRecorderController extends GetxController {
  final SpeechToText _speech = SpeechToText();

  // ── Public observables ────────────────────────────────────
  var isListening    = false.obs;
  var isInitializing = false.obs;
  var recognizedWords = ''.obs;
  var availableLocales = <LocaleName>[].obs;
  var selectedLocale   = 'en_IN'.obs;   // default: English India

  // ── Quick-access locales (filtered to only installed ones) ─
  var quickLocales = <Map<String, String>>[].obs;

  // ── Whether Malayalam is installed on this device ─────────
  var isMalayalamAvailable = false.obs;

  // ── Target text field to append recognised words into ─────
  TextEditingController? targetController;

  // ─────────────────────────────────────────────────────────
  @override
  void onInit() {
    super.onInit();
    _initSpeech();
  }

  // ─────────────────────────────────────────────────────────
  // INIT
  // ─────────────────────────────────────────────────────────
  Future<void> _initSpeech() async {
    isInitializing.value = true;
    try {
      final available = await _speech.initialize(
        onError:  _onError,
        onStatus: _onStatus,
      );

      if (!available) {
        isInitializing.value = false;
        return;
      }

      // Load device-installed locales
      final locales = await _speech.locales();
      availableLocales.value = locales;

      // ── Check which preferred locales are actually installed ──
      final installedIds = locales.map((l) => l.localeId).toSet();

      // Build quick-locale list (only installed ones)
      final filtered = <Map<String, String>>[];
      for (final pref in _preferredLocales) {
        // Match exactly OR by language prefix (e.g. 'ml' matches 'ml_IN')
        final isInstalled = installedIds.any((id) =>
            id == pref['id'] ||
            id.startsWith(pref['id']!.split('_').first));
        if (isInstalled) filtered.add(pref);
      }

      // Always ensure English is there as fallback
      if (filtered.isEmpty) {
        filtered.add(_preferredLocales.first);
      }
      quickLocales.value = filtered;

      // Check Malayalam availability specifically
      isMalayalamAvailable.value = installedIds.any(
          (id) => id.startsWith('ml'));

      // ── Pick best default locale ──────────────────────────
      // Prefer ml_IN if available, else en_IN, else en_US, else system
      if (isMalayalamAvailable.value) {
        final mlLocale = locales.firstWhereOrNull(
            (l) => l.localeId.startsWith('ml'));
        if (mlLocale != null) {
          // Don't auto-select Malayalam — keep English as default
          // but make it easy to switch
        }
      }

      // Set to en_IN if available, else first locale
      final systemLocale = await _speech.systemLocale();
      final enIn = locales.firstWhereOrNull(
          (l) => l.localeId == 'en_IN' || l.localeId == 'en-IN');
      if (enIn != null) {
        selectedLocale.value = enIn.localeId;
      } else if (systemLocale != null) {
        selectedLocale.value = systemLocale.localeId;
      } else if (locales.isNotEmpty) {
        selectedLocale.value = locales.first.localeId;
      }

      print('🎤 Speech initialized. Locales: ${locales.length}');
      print('🇮🇳 Malayalam available: ${isMalayalamAvailable.value}');
      print('✅ Selected locale: ${selectedLocale.value}');
    } catch (e) {
      print('❌ Speech init error: $e');
    } finally {
      isInitializing.value = false;
    }
  }

  // ─────────────────────────────────────────────────────────
  // TOGGLE LISTENING
  // ─────────────────────────────────────────────────────────
  Future<void> toggleListening() async {
    if (isListening.value) {
      await _speech.stop();
      isListening.value = false;
    } else {
      await startListening();
    }
  }

  Future<void> startListening() async {
    if (isInitializing.value) return;

    // Re-init if needed
    if (!_speech.isAvailable) {
      await _initSpeech();
      if (!_speech.isAvailable) {
        Get.snackbar(
          'Speech Unavailable',
          'Speech recognition is not available on this device.',
          snackPosition: SnackPosition.BOTTOM,
        );
        return;
      }
    }

    recognizedWords.value = '';
    isListening.value = true;

    await _speech.listen(
      onResult: _onResult,
      localeId: selectedLocale.value,
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 4),
      partialResults: true,
      cancelOnError: false,
      listenMode: ListenMode.confirmation,
    );
  }

  // ─────────────────────────────────────────────────────────
  // RESULT HANDLER
  // ─────────────────────────────────────────────────────────
  void _onResult(SpeechRecognitionResult result) {
    recognizedWords.value = result.recognizedWords;

    if (result.finalResult && result.recognizedWords.isNotEmpty) {
      _appendToTextField(result.recognizedWords);
      recognizedWords.value = '';
      isListening.value = false;
    }
  }

  void _appendToTextField(String words) {
    if (targetController == null) return;
    final current = targetController!.text;
    final separator = current.isNotEmpty &&
            !current.endsWith(' ') &&
            !current.endsWith('\n')
        ? ' '
        : '';
    targetController!.text = '$current$separator$words';
    // Move cursor to end
    targetController!.selection = TextSelection.fromPosition(
      TextPosition(offset: targetController!.text.length),
    );
  }

  // ─────────────────────────────────────────────────────────
  // STATUS / ERROR
  // ─────────────────────────────────────────────────────────
  void _onStatus(String status) {
    print('🎤 Speech status: $status');
    if (status == 'done' || status == 'notListening') {
      if (isListening.value) {
        // Append any partial words before marking as done
        if (recognizedWords.value.isNotEmpty) {
          _appendToTextField(recognizedWords.value);
          recognizedWords.value = '';
        }
        isListening.value = false;
      }
    }
  }

  void _onError(SpeechRecognitionError error) {
    print('❌ Speech error: ${error.errorMsg} | permanent: ${error.permanent}');
    isListening.value = false;
    if (error.permanent) {
      Get.snackbar(
        'Speech Error',
        'Could not recognize speech. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  // ─────────────────────────────────────────────────────────
  // LOCALE SWITCH
  // ─────────────────────────────────────────────────────────

  /// Switch to Malayalam (ml_IN). Shows a warning if not installed.
  void switchToMalayalam() {
    if (!isMalayalamAvailable.value) {
      Get.dialog(_buildMalayalamInstallDialog());
      return;
    }
    final mlLocale = availableLocales.firstWhereOrNull(
        (l) => l.localeId.startsWith('ml'));
    if (mlLocale != null) {
      changeLocale(mlLocale.localeId);
    }
  }

  /// Switch to English (en_IN preferred, else en_US).
  void switchToEnglish() {
    final enIn = availableLocales.firstWhereOrNull(
        (l) => l.localeId == 'en_IN' || l.localeId == 'en-IN');
    final enUs = availableLocales.firstWhereOrNull(
        (l) => l.localeId.startsWith('en'));
    final target = enIn ?? enUs;
    if (target != null) changeLocale(target.localeId);
  }

  void changeLocale(String localeId) {
    if (isListening.value) {
      _speech.stop();
      isListening.value = false;
    }
    selectedLocale.value = localeId;
    print('🌐 Locale changed to: $localeId');
  }

  // ─────────────────────────────────────────────────────────
  // CLEAR NOTES
  // ─────────────────────────────────────────────────────────
  void clearNotes() {
    targetController?.clear();
    recognizedWords.value = '';
  }

  // ─────────────────────────────────────────────────────────
  // HELPER: current language display name
  // ─────────────────────────────────────────────────────────
  String get currentLanguageLabel {
    final isMl = selectedLocale.value.startsWith('ml');
    if (isMl) return 'മലയാളം';
    final isEn = selectedLocale.value.startsWith('en');
    if (isEn) return 'English';
    return availableLocales
            .firstWhereOrNull((l) => l.localeId == selectedLocale.value)
            ?.name ??
        selectedLocale.value;
  }

  bool get isMalayalamSelected => selectedLocale.value.startsWith('ml');

  // ─────────────────────────────────────────────────────────
  // DIALOG: Malayalam not installed
  // ─────────────────────────────────────────────────────────
  Widget _buildMalayalamInstallDialog() {
    const Color _bg   = Color(0xFF0D1117);
    const Color _card = Color(0xFF161B22);
    const Color _teal = Color(0xFF0EA5A0);
    const Color _border = Color(0xFF21262D);
    const Color _textPrimary = Color(0xFFE6EDF3);
    const Color _textSec     = Color(0xFF7D8590);

    return Dialog(
      backgroundColor: _card,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: _teal.withOpacity(0.3))),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 60, height: 60,
            decoration: BoxDecoration(
              color: const Color(0xFFF59E0B).withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.language_rounded,
                color: Color(0xFFF59E0B), size: 32),
          ),
          const SizedBox(height: 16),
          const Text('Malayalam Not Installed',
              style: TextStyle(fontSize: 17,
                  fontWeight: FontWeight.w700, color: _textPrimary)),
          const SizedBox(height: 10),
          const Text(
            'Your device does not have Malayalam speech recognition installed.\n\n'
            'To enable it:\n'
            '1. Go to Settings → General Management → Language\n'
            '2. Add Malayalam (മലയാളം)\n'
            '3. Download the offline speech pack',
            style: TextStyle(fontSize: 13, color: _textSec, height: 1.6),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Get.back(),
              style: ElevatedButton.styleFrom(
                backgroundColor: _teal,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
              child: const Text('OK, Got It',
                  style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          ),
        ]),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────
  @override
  void onClose() {
    _speech.stop();
    super.onClose();
  }
}