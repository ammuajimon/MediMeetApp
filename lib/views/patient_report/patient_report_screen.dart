import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

// ── Brand colors (Light Theme) ────────────────────────────────
const Color _bg          = Color(0xFFFFFFFF);
const Color _card        = Color(0xFFF6F8FA);
const Color _teal        = Color(0xFF0EA5A0);
const Color _border      = Color(0xFFD0D7DE);
const Color _textPrimary = Color(0xFF1A1F2E);
const Color _textSec     = Color(0xFF6E7781);

// ══════════════════════════════════════════════════════════════
// CONTROLLER  (unchanged logic)
// ══════════════════════════════════════════════════════════════
class PatientReportsController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth      _auth      = FirebaseAuth.instance;

  var allReports      = <Map<String, dynamic>>[].obs;
  var filteredReports = <Map<String, dynamic>>[].obs;
  var isLoading       = true.obs;
  var selectedDate    = ''.obs;

  String get _uid => _auth.currentUser?.uid ?? '';

  @override
  void onInit() {
    super.onInit();
    loadReports();
  }

  Future<void> loadReports() async {
    try {
      isLoading.value = true;
      if (_uid.isEmpty) return;

      final snap = await _firestore
          .collection('patients')
          .doc(_uid)
          .collection('reports')
          .orderBy('uploadedAt', descending: true)
          .get();

      final List<Map<String, dynamic>> list = [];
      for (final doc in snap.docs) {
        final data = doc.data();
        String uploadedDate = '';
        String uploadedRaw  = '';
        final ts = data['uploadedAt'];
        if (ts is Timestamp) {
          final dt     = ts.toDate();
          uploadedDate = DateFormat('MMM d, yyyy  hh:mm a').format(dt);
          uploadedRaw  = DateFormat('yyyy-MM-dd').format(dt);
        }
        list.add({
          'id':             doc.id,
          'fileName':       data['fileName']       ?? 'Report',
          'fileUrl':        data['fileUrl']         ?? '',
          'fileType':       data['fileType']        ?? '',
          'uploadedDate':   uploadedDate,
          'uploadedRaw':    uploadedRaw,
          'doctorName':     data['doctorName']      ?? '',
          'specialization': data['specialization']  ?? '',
          'date':           data['date']            ?? '',
          'timeSlot':       data['timeSlot']        ?? '',
        });
      }
      allReports.value      = list;
      filteredReports.value = list;
    } catch (e) {
      print('❌ LOAD REPORTS ERROR: $e');
    } finally {
      isLoading.value = false;
    }
  }

  void applyDateFilter(String dateStr) {
    selectedDate.value = dateStr;
    if (dateStr.isEmpty) {
      filteredReports.value = allReports;
    } else {
      filteredReports.value = allReports
          .where((r) => r['uploadedRaw'] == dateStr)
          .toList();
    }
  }

  void clearFilter() => applyDateFilter('');

  Future<void> pickDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2024),
      lastDate: DateTime(2027),
      builder: (context, child) => Theme(
        data: ThemeData.light().copyWith(
          colorScheme: const ColorScheme.light(
            primary: _teal,
            surface: Color(0xFFF6F8FA),
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      applyDateFilter(DateFormat('yyyy-MM-dd').format(picked));
    }
  }

  IconData getIcon(String fileType) {
    switch (fileType.toLowerCase()) {
      case 'pdf':  return Icons.picture_as_pdf_rounded;
      case 'jpg':
      case 'jpeg':
      case 'png':  return Icons.image_rounded;
      default:     return Icons.insert_drive_file_rounded;
    }
  }

  Color getColor(String fileType) {
    switch (fileType.toLowerCase()) {
      case 'pdf':  return const Color(0xFFEF4444);
      case 'jpg':
      case 'jpeg':
      case 'png':  return const Color(0xFF3B82F6);
      default:     return _teal;
    }
  }
}

// ══════════════════════════════════════════════════════════════
// SCREEN
// ══════════════════════════════════════════════════════════════
class PatientReportsScreen extends StatelessWidget {
  PatientReportsScreen({Key? key}) : super(key: key);

  final PatientReportsController c = Get.put(PatientReportsController());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _card,
        elevation: 0,
        surfaceTintColor: _card,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: _textPrimary),
          onPressed: () => Get.back(),
        ),
        title: Row(
          children: [
            Container(
                width: 4, height: 18,
                decoration: BoxDecoration(
                    color: _teal,
                    borderRadius: BorderRadius.circular(2))),
            const SizedBox(width: 8),
            const Text('My Reports',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: _textPrimary)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: _teal),
            onPressed: c.loadReports,
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: _border),
        ),
      ),
      body: Column(
        children: [
          _buildDateFilterBar(context),
          Expanded(child: _buildReportList()),
        ],
      ),
    );
  }

  Widget _buildDateFilterBar(BuildContext context) {
    return Container(
      color: _card,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: Obx(() {
        final hasFilter = c.selectedDate.value.isNotEmpty;
        String displayDate = 'Filter by date';
        if (hasFilter) {
          try {
            final dt = DateTime.parse(c.selectedDate.value);
            displayDate = DateFormat('MMM d, yyyy').format(dt);
          } catch (_) {
            displayDate = c.selectedDate.value;
          }
        }

        return Row(
          children: [
            GestureDetector(
              onTap: () =>
                  hasFilter ? c.clearFilter() : c.pickDate(context),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: hasFilter ? _teal : _bg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: hasFilter ? _teal : _border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      hasFilter
                          ? Icons.close_rounded
                          : Icons.calendar_today_rounded,
                      size: 14,
                      color: hasFilter ? Colors.white : _textSec,
                    ),
                    const SizedBox(width: 6),
                    Text(displayDate,
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: hasFilter ? Colors.white : _textSec)),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Obx(() => Text(
                  '${c.filteredReports.length} report${c.filteredReports.length == 1 ? '' : 's'}',
                  style: const TextStyle(fontSize: 13, color: _textSec),
                )),
          ],
        );
      }),
    );
  }

  Widget _buildReportList() {
    return Obx(() {
      if (c.isLoading.value) {
        return const Center(
            child: CircularProgressIndicator(color: _teal));
      }

      if (c.filteredReports.isEmpty) {
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.folder_outlined,
                  size: 64, color: _border),
              const SizedBox(height: 12),
              Text(
                c.selectedDate.value.isNotEmpty
                    ? 'No reports on this date'
                    : 'No reports yet',
                style: const TextStyle(fontSize: 15, color: _textSec),
              ),
              const SizedBox(height: 4),
              const Text(
                'Reports sent by your nurse will appear here',
                style: TextStyle(fontSize: 12, color: Color(0xFF8B949E)),
              ),
            ],
          ),
        );
      }

      return ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: c.filteredReports.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) =>
            _buildReportCard(c.filteredReports[index]),
      );
    });
  }

  Widget _buildReportCard(Map<String, dynamic> report) {
    final fileType       = report['fileType'] as String? ?? '';
    final icon           = c.getIcon(fileType);
    final color          = c.getColor(fileType);
    final fileUrl        = report['fileUrl'] as String? ?? '';
    final doctorName     = report['doctorName'] as String? ?? '';
    final specialization = report['specialization'] as String? ?? '';
    final apptDate       = report['date'] as String? ?? '';
    final timeSlot       = report['timeSlot'] as String? ?? '';
    final uploadedAt     = report['uploadedDate'] as String? ?? '';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 2))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: color.withOpacity(0.2)),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      report['fileName'] ?? 'Report',
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: _textPrimary),
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (fileType.isNotEmpty)
                      Text(
                        fileType.toUpperCase(),
                        style: TextStyle(
                            fontSize: 11,
                            color: color,
                            fontWeight: FontWeight.w600),
                      ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () async {
                  if (fileUrl.isNotEmpty) {
                    try {
                      final uri = Uri.parse(fileUrl);
                      await launchUrl(uri,
                          mode: LaunchMode.externalApplication);
                    } catch (_) {
                      Get.dialog(AlertDialog(
                        backgroundColor: Colors.white,
                        title: const Text('Open Report',
                            style: TextStyle(color: _textPrimary)),
                        content: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Could not open browser automatically.\nCopy the link below:',
                              style:
                                  TextStyle(fontSize: 13, color: _textSec),
                            ),
                            const SizedBox(height: 12),
                            SelectableText(fileUrl,
                                style: const TextStyle(
                                    fontSize: 12, color: _teal)),
                          ],
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Get.back(),
                            child: const Text('Close',
                                style: TextStyle(color: _teal)),
                          ),
                        ],
                      ));
                    }
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: _teal.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: _teal.withOpacity(0.2)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.open_in_new_rounded, size: 14, color: _teal),
                      SizedBox(width: 4),
                      Text('Open',
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _teal)),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),
          Divider(height: 1, color: _border),
          const SizedBox(height: 10),

          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (doctorName.isNotEmpty)
                _chip(Icons.person_outline_rounded,
                    'Dr. $doctorName', const Color(0xFF3B82F6)),
              if (specialization.isNotEmpty)
                _chip(Icons.medical_services_outlined,
                    specialization, _teal),
              if (apptDate.isNotEmpty)
                _chip(
                    Icons.calendar_today_rounded,
                    '$apptDate${timeSlot.isNotEmpty ? '  $timeSlot' : ''}',
                    const Color(0xFFF59E0B)),
            ],
          ),

          const SizedBox(height: 10),

          if (uploadedAt.isNotEmpty)
            Row(
              children: [
                const Icon(Icons.upload_rounded, size: 13, color: _textSec),
                const SizedBox(width: 4),
                Text(
                  'Uploaded: $uploadedAt',
                  style: const TextStyle(fontSize: 11, color: _textSec),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _chip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 4),
        Text(label,
            style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: color)),
      ]),
    );
  }
}