import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

// ══════════════════════════════════════════════════════════════════════════════
// CONTROLLER
// ══════════════════════════════════════════════════════════════════════════════
class DoctorReportsController extends GetxController {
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
          .collection('doctors')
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
          'patientName':    data['patientName']     ?? '',
          'patientEmail':   data['patientEmail']    ?? '',
          'doctorName':     data['doctorName']      ?? '',
          'specialization': data['specialization']  ?? '',
          'date':           data['date']            ?? '',
          'timeSlot':       data['timeSlot']        ?? '',
          'appointmentId':  data['appointmentId']   ?? '',
        });
      }
      allReports.value      = list;
      filteredReports.value = list;
    } catch (e) {
      print('❌ LOAD DOCTOR REPORTS ERROR: $e');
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
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: Color(0xFF8B5CF6),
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
      default:     return const Color(0xFF8B5CF6);
    }
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// SCREEN  —  WHITE / LIGHT THEME
// ══════════════════════════════════════════════════════════════════════════════
class DoctorReportsScreen extends StatelessWidget {
  DoctorReportsScreen({Key? key}) : super(key: key);

  final DoctorReportsController c = Get.put(DoctorReportsController());

  // ── Light-theme palette ───────────────────────────────────
  static const Color _bg          = Color(0xFFF8FAFC);
  static const Color _surface     = Color(0xFFFFFFFF);
  static const Color _border      = Color(0xFFE2E8F0);
  static const Color _purple      = Color(0xFF8B5CF6);
  static const Color _textPrimary = Color(0xFF1E293B);
  static const Color _textSec     = Color(0xFF64748B);
  static const Color _textMuted   = Color(0xFF94A3B8);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: _textPrimary),
          onPressed: () => Get.back(),
        ),
        title: const Text(
          'Patient Reports',
          style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: _textPrimary),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: _border),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: _purple),
            onPressed: c.loadReports,
          ),
        ],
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
      color: _surface,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      child: Column(
        children: [
          Obx(() {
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
                      color: hasFilter ? _purple : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: hasFilter ? _purple : _border),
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
                        Text(
                          displayDate,
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color:
                                  hasFilter ? Colors.white : _textSec),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Obx(() => Text(
                      '${c.filteredReports.length} report${c.filteredReports.length == 1 ? '' : 's'}',
                      style: const TextStyle(
                          fontSize: 13, color: _textMuted),
                    )),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _buildReportList() {
    return Obx(() {
      if (c.isLoading.value) {
        return const Center(
            child: CircularProgressIndicator(color: _purple));
      }

      if (c.filteredReports.isEmpty) {
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Icon(Icons.folder_outlined,
                    size: 40, color: _textMuted),
              ),
              const SizedBox(height: 16),
              Text(
                c.selectedDate.value.isNotEmpty
                    ? 'No reports on this date'
                    : 'No patient reports yet',
                style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: _textPrimary),
              ),
              const SizedBox(height: 6),
              const Text(
                'Reports uploaded by the nurse will appear here',
                style: TextStyle(fontSize: 13, color: _textSec),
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
    final fileType       = report['fileType']      as String? ?? '';
    final icon           = c.getIcon(fileType);
    final color          = c.getColor(fileType);
    final fileUrl        = report['fileUrl']        as String? ?? '';
    final patientName    = report['patientName']    as String? ?? '';
    final patientEmail   = report['patientEmail']   as String? ?? '';
    final specialization = report['specialization'] as String? ?? '';
    final apptDate       = report['date']           as String? ?? '';
    final timeSlot       = report['timeSlot']       as String? ?? '';
    final uploadedAt     = report['uploadedDate']   as String? ?? '';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: color.withOpacity(0.15)),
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
                      Get.dialog(
                        AlertDialog(
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                          title: const Text('Open Report'),
                          content: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Could not open browser automatically.\nCopy the link below:',
                                style: TextStyle(
                                    fontSize: 13, color: _textSec),
                              ),
                              const SizedBox(height: 12),
                              SelectableText(fileUrl,
                                  style: const TextStyle(
                                      fontSize: 12, color: _purple)),
                            ],
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Get.back(),
                              child: const Text('Close'),
                            ),
                          ],
                        ),
                      );
                    }
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: _purple.withOpacity(0.07),
                    borderRadius: BorderRadius.circular(10),
                    border:
                        Border.all(color: _purple.withOpacity(0.15)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.open_in_new_rounded,
                          size: 14, color: _purple),
                      SizedBox(width: 4),
                      Text('Open',
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _purple)),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),
          Divider(height: 1, color: _border),
          const SizedBox(height: 12),

          // Detail chips
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (patientName.isNotEmpty)
                _chip(Icons.person_outline_rounded,
                    patientName, const Color(0xFF10B981)),
              if (patientEmail.isNotEmpty)
                _chip(Icons.email_outlined,
                    patientEmail, const Color(0xFF64748B)),
              if (specialization.isNotEmpty)
                _chip(Icons.medical_services_outlined,
                    specialization, _purple),
              if (apptDate.isNotEmpty)
                _chip(
                    Icons.calendar_today_rounded,
                    '$apptDate${timeSlot.isNotEmpty ? '  $timeSlot' : ''}',
                    const Color(0xFFF59E0B)),
            ],
          ),

          if (uploadedAt.isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.upload_rounded,
                    size: 13, color: _textMuted),
                const SizedBox(width: 4),
                Text('Uploaded: $uploadedAt',
                    style: const TextStyle(
                        fontSize: 11, color: _textMuted)),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _chip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.07),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.15)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 4),
        Text(label,
            style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: color),
            overflow: TextOverflow.ellipsis),
      ]),
    );
  }
}