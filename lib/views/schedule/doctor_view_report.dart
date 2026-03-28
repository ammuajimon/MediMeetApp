import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

// ══════════════════════════════════════════════════════════════════════════════
// CONTROLLER
// ══════════════════════════════════════════════════════════════════════════════
class DoctorPatientReportsController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final String patientId;
  final String patientName;

  DoctorPatientReportsController({
    required this.patientId,
    required this.patientName,
  });

  var allReports      = <Map<String, dynamic>>[].obs;
  var filteredReports = <Map<String, dynamic>>[].obs;
  var isLoading       = true.obs;
  var selectedDate    = ''.obs;

  @override
  void onInit() {
    super.onInit();
    loadReports();
  }

  Future<void> loadReports() async {
    try {
      isLoading.value = true;
      if (patientId.isEmpty) return;

      final snap = await _firestore
          .collection('patients')
          .doc(patientId)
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
      print('❌ LOAD PATIENT REPORTS ERROR: $e');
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
          colorScheme: const ColorScheme.light(primary: Color(0xFF8B5CF6)),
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
// SCREEN
// ══════════════════════════════════════════════════════════════════════════════
class DoctorPatientReportsScreen extends StatelessWidget {
  final String patientId;
  final String patientName;

  DoctorPatientReportsScreen({
    Key? key,
    required this.patientId,
    required this.patientName,
  }) : super(key: key);

  late final DoctorPatientReportsController c = Get.put(
    DoctorPatientReportsController(
      patientId: patientId,
      patientName: patientName,
    ),
    tag: patientId,
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Color(0xFF8B5CF6)),
          onPressed: () => Get.back(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Patient Reports',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF8B5CF6)),
            ),
            Text(
              patientName,
              style: const TextStyle(
                  fontSize: 12, color: Color(0xFF6B7280)),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded,
                color: Color(0xFF8B5CF6)),
            onPressed: c.loadReports,
            tooltip: 'Refresh',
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

  // ── Date filter bar ───────────────────────────────────────
  Widget _buildDateFilterBar(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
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
                  color: hasFilter
                      ? const Color(0xFF8B5CF6)
                      : const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      hasFilter
                          ? Icons.close_rounded
                          : Icons.calendar_today_rounded,
                      size: 14,
                      color: hasFilter
                          ? Colors.white
                          : const Color(0xFF6B7280),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      displayDate,
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: hasFilter
                              ? Colors.white
                              : const Color(0xFF6B7280)),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Obx(() => Text(
                  '${c.filteredReports.length} report${c.filteredReports.length == 1 ? '' : 's'}',
                  style: const TextStyle(
                      fontSize: 13, color: Color(0xFF9CA3AF)),
                )),
          ],
        );
      }),
    );
  }

  // ── Report list ───────────────────────────────────────────
  Widget _buildReportList() {
    return Obx(() {
      if (c.isLoading.value) {
        return const Center(
            child:
                CircularProgressIndicator(color: Color(0xFF8B5CF6)));
      }

      if (c.filteredReports.isEmpty) {
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.folder_outlined,
                  size: 64, color: Colors.grey.shade300),
              const SizedBox(height: 12),
              Text(
                c.selectedDate.value.isNotEmpty
                    ? 'No reports on this date'
                    : 'No reports for this patient',
                style: const TextStyle(
                    fontSize: 15, color: Color(0xFF9CA3AF)),
              ),
              const SizedBox(height: 4),
              const Text(
                'Reports uploaded by the nurse will appear here',
                style:
                    TextStyle(fontSize: 12, color: Color(0xFFD1D5DB)),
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

  // ── Single report card ────────────────────────────────────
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
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 2))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Top row ─────────────────────────────────────────
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 24),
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
                          color: Color(0xFF1F2937)),
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (fileType.isNotEmpty)
                      Text(
                        fileType.toUpperCase(),
                        style: TextStyle(
                            fontSize: 11,
                            color: color,
                            fontWeight: FontWeight.w500),
                      ),
                  ],
                ),
              ),
              // Open button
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
                          title: const Text('Open Report'),
                          content: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Could not open browser automatically.\nCopy the link below:',
                                style: TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF6B7280)),
                              ),
                              const SizedBox(height: 12),
                              SelectableText(
                                fileUrl,
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF8B5CF6)),
                              ),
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
                      horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: const Color(0xFF8B5CF6).withOpacity(0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.open_in_new_rounded,
                          size: 14, color: Color(0xFF8B5CF6)),
                      SizedBox(width: 4),
                      Text('Open',
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF8B5CF6))),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),
          const Divider(height: 1, color: Color(0xFFF3F4F6)),
          const SizedBox(height: 10),

          // ── Chips ────────────────────────────────────────────
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (doctorName.isNotEmpty)
                _chip(Icons.person_outline_rounded,
                    'Dr. $doctorName', const Color(0xFF3B82F6)),
              if (specialization.isNotEmpty)
                _chip(Icons.medical_services_outlined,
                    specialization, const Color(0xFF8B5CF6)),
              if (apptDate.isNotEmpty)
                _chip(
                    Icons.calendar_today_rounded,
                    '$apptDate${timeSlot.isNotEmpty ? '  $timeSlot' : ''}',
                    const Color(0xFFF59E0B)),
            ],
          ),

          const SizedBox(height: 10),

          // ── Uploaded at ──────────────────────────────────────
          if (uploadedAt.isNotEmpty)
            Row(
              children: [
                const Icon(Icons.upload_rounded,
                    size: 13, color: Color(0xFF9CA3AF)),
                const SizedBox(width: 4),
                Text(
                  'Uploaded: $uploadedAt',
                  style: const TextStyle(
                      fontSize: 11, color: Color(0xFF9CA3AF)),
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