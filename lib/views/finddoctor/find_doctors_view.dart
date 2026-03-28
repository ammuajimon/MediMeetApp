import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:medimeet_app/viewmodels/find_doctor_controller.dart';

// ── Brand colors (Light Theme) ────────────────────────────────
const Color _fdBg          = Color(0xFFFFFFFF);
const Color _fdCard        = Color(0xFFF6F8FA);
const Color _fdTeal        = Color(0xFF0EA5A0);
const Color _fdBorder      = Color(0xFFD0D7DE);
const Color _fdTextPrimary = Color(0xFF1A1F2E);
const Color _fdTextSec     = Color(0xFF6E7781);

class FindDoctorScreen extends StatelessWidget {
  FindDoctorScreen({Key? key}) : super(key: key);

  final FindDoctorController controller = Get.put(FindDoctorController());

  @override
  Widget build(BuildContext context) {
    final size     = MediaQuery.of(context).size;
    final isTablet = size.width > 600;

    return Scaffold(
      backgroundColor: _fdBg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            _buildSearchBar(),
            _buildSpecialtyFilter(),
            Expanded(child: _buildDoctorList(isTablet)),
          ],
        ),
      ),
    );
  }

  // ── HEADER ───────────────────────────────────────────────────
 Widget _buildHeader() {
  return Container(
    color: _fdCard,
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
    child: Row(
      children: [
        IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: _fdTextPrimary),
          onPressed: () => Get.back(),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Container(
                  width: 4,
                  height: 18,
                  decoration: BoxDecoration(
                      color: _fdTeal,
                      borderRadius: BorderRadius.circular(2)),
                ),
                const SizedBox(width: 8),
                const Text('Find a Doctor',
                    style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: _fdTextPrimary)),
              ]),
              const SizedBox(height: 2),
              // ── Show selected hospital name ──────────
              Obx(() => Text(
                    controller.selectedHospitalName.value.isNotEmpty
                        ? controller.selectedHospitalName.value
                        : 'Approved & available doctors',
                    style: const TextStyle(
                        fontSize: 12, color: _fdTextSec),
                    overflow: TextOverflow.ellipsis,
                  )),
            ],
          ),
        ),
        GestureDetector(
          onTap: controller.loadApprovedDoctors,
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color:        _fdTeal.withOpacity(0.08),
              borderRadius: BorderRadius.circular(10),
              border:       Border.all(color: _fdTeal.withOpacity(0.25)),
            ),
            child: const Icon(Icons.refresh_rounded,
                color: _fdTeal, size: 19),
          ),
        ),
        const SizedBox(width: 8),
      ],
    ),
  );
}

  // ── SEARCH BAR ───────────────────────────────────────────────
  Widget _buildSearchBar() {
    return Container(
      color: _fdCard,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: Container(
        decoration: BoxDecoration(
          color: _fdBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _fdBorder),
        ),
        child: TextField(
          controller: controller.searchController,
          onChanged: controller.onSearch,
          style: const TextStyle(color: _fdTextPrimary, fontSize: 14),
          decoration: const InputDecoration(
            hintText: 'Search by name, specialty or hospital...',
            hintStyle: TextStyle(color: _fdTextSec, fontSize: 14),
            prefixIcon:
                Icon(Icons.search_rounded, color: _fdTextSec, size: 20),
            border: InputBorder.none,
            contentPadding:
                EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          ),
        ),
      ),
    );
  }

  // ── SPECIALTY FILTER ─────────────────────────────────────────
  Widget _buildSpecialtyFilter() {
    return Container(
      color: _fdCard,
      padding: const EdgeInsets.only(bottom: 14),
      child: Obx(() => SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: controller.specialties.map((spec) {
                final isSelected =
                    controller.selectedSpecialty.value == spec;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => controller.onSpecialtySelected(spec),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: isSelected ? _fdTeal : _fdBg,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isSelected ? _fdTeal : _fdBorder,
                        ),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                    color: _fdTeal.withOpacity(0.20),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2))
                              ]
                            : [],
                      ),
                      child: Text(
                        spec,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color:
                              isSelected ? Colors.white : _fdTextSec,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          )),
    );
  }

 Widget _buildDoctorList(bool isTablet) {
  return Obx(() {
    if (controller.isLoading.value) {
      return const Center(
          child: CircularProgressIndicator(color: _fdTeal));
    }

    if (controller.allDoctors.isEmpty) {
      return _buildEmptyState(
        icon: Icons.medical_services_outlined,
        message: 'No doctors available',
        sub: controller.selectedHospitalName.value.isNotEmpty
            ? 'No doctors registered at\n${controller.selectedHospitalName.value} yet'
            : 'Check back later',
      );
    }

    if (controller.filteredDoctors.isEmpty) {
      return _buildEmptyState(
        icon: Icons.search_off_rounded,
        message: 'No doctors found',
        sub: 'Try a different search or specialty',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Hospital banner ──────────────────────────
        Obx(() {
          final name = controller.selectedHospitalName.value;
          if (name.isEmpty) return const SizedBox.shrink();
          return Container(
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            padding: const EdgeInsets.symmetric(
                horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color:        _fdTeal.withOpacity(0.06),
              borderRadius: BorderRadius.circular(10),
              border:       Border.all(
                  color: _fdTeal.withOpacity(0.2)),
            ),
            child: Row(children: [
              const Icon(Icons.local_hospital_rounded,
                  color: _fdTeal, size: 14),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  name,
                  style: const TextStyle(
                    fontSize:   12,
                    fontWeight: FontWeight.w600,
                    color:      _fdTeal,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ]),
          );
        }),
        Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: 16, vertical: 12),
          child: Obx(() => Text(
                '${controller.filteredDoctors.length} '
                'doctor${controller.filteredDoctors.length == 1 ? '' : 's'} found',
                style: const TextStyle(
                    fontSize:   13,
                    color:      _fdTextSec,
                    fontWeight: FontWeight.w500),
              )),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: controller.loadApprovedDoctors,
            color:           _fdTeal,
            backgroundColor: _fdCard,
            child: isTablet ? _buildGridView() : _buildListView(),
          ),
        ),
      ],
    );
  });
}
  Widget _buildListView() {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      itemCount: controller.filteredDoctors.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) =>
          _buildDoctorCard(controller.filteredDoctors[index]),
    );
  }

  Widget _buildGridView() {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 0.85,
      ),
      itemCount: controller.filteredDoctors.length,
      itemBuilder: (context, index) =>
          _buildDoctorCard(controller.filteredDoctors[index]),
    );
  }

  // ── DOCTOR CARD ──────────────────────────────────────────────
  Widget _buildDoctorCard(Map<String, dynamic> doctor) {
    final String name           = doctor['fullName']         ?? 'Doctor';
    final String specialization = doctor['specialization']   ?? '';
    final String hospital       = doctor['hospitalName']     ?? '';
    final String profileImg     = doctor['profileImageUrl']  ?? '';
    final List   workingDays    = doctor['workingDays']      ?? [];
    final String from           = doctor['workingHoursFrom'] ?? '';
    final String to             = doctor['workingHoursTo']   ?? '';
    final int    slot           = doctor['slotDuration']     ?? 30;
    final num    fee            = doctor['consultationFee']  ?? 0;

    return Container(
      decoration: BoxDecoration(
        color: _fdCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _fdBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Avatar + name + specialty ───────────────
            Row(
              children: [
                // ── Profile image or initials ───────────
                _buildDoctorAvatar(name, profileImg),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Dr. $name',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: _fdTextPrimary,
                        ),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                      const SizedBox(height: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: _fdTeal.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                              color: _fdTeal.withOpacity(0.2)),
                        ),
                        child: Text(
                          specialization,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: _fdTeal,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),
            Divider(height: 1, color: _fdBorder),
            const SizedBox(height: 12),

            // ── Info rows ───────────────────────────────
            if (hospital.isNotEmpty)
              _buildInfoRow(Icons.local_hospital_outlined, hospital),

            if (workingDays.isNotEmpty) ...[
              const SizedBox(height: 6),
              _buildInfoRow(
                Icons.calendar_month_outlined,
                controller.formatWorkingDays(workingDays),
              ),
            ],

            if (from.isNotEmpty || to.isNotEmpty) ...[
              const SizedBox(height: 6),
              _buildInfoRow(
                Icons.access_time_outlined,
                controller.formatWorkingHours(from, to),
              ),
            ],

            const SizedBox(height: 6),
            _buildInfoRow(
                Icons.timer_outlined, '$slot min per appointment'),

            // ── Consultation fee ────────────────────────
            const SizedBox(height: 6),
            _buildInfoRow(
              Icons.currency_rupee_rounded,
              fee == 0
                  ? 'Free Consultation'
                  : '₹${fee.toStringAsFixed(0)} (50% advance)',
            ),

            const SizedBox(height: 16),

            // ── Book button ─────────────────────────────
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => controller.bookAppointment(doctor),
                icon: const Icon(Icons.calendar_today_rounded, size: 16),
                label: const Text('Book Appointment'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _fdTeal,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  elevation: 0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── PROFILE AVATAR ───────────────────────────────────────────
  Widget _buildDoctorAvatar(String name, String imageUrl) {
    final String initial = name.isNotEmpty ? name[0].toUpperCase() : 'D';

    // Initials fallback (used in two places)
    Widget initialsWidget = Center(
      child: Text(
        initial,
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: _fdTeal,
        ),
      ),
    );

    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: _fdTeal.withOpacity(0.10),
        border: Border.all(
          color: imageUrl.isNotEmpty
              ? _fdTeal.withOpacity(0.55)
              : _fdTeal.withOpacity(0.25),
          width: 2,
        ),
      ),
      child: ClipOval(
        child: imageUrl.isNotEmpty
            ? Image.network(
                imageUrl,
                width: 56,
                height: 56,
                fit: BoxFit.cover,
                // ── Spinner while loading ────────────────
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return Center(
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: _fdTeal,
                        value: progress.expectedTotalBytes != null
                            ? progress.cumulativeBytesLoaded /
                                progress.expectedTotalBytes!
                            : null,
                      ),
                    ),
                  );
                },
                // ── Fall back to initials if URL is broken
                errorBuilder: (_, __, ___) => initialsWidget,
              )
            : initialsWidget,
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 14, color: _fdTextSec),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 12, color: _fdTextSec),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String message,
    required String sub,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: _fdCard,
                shape: BoxShape.circle,
                border: Border.all(color: _fdBorder),
              ),
              child: Icon(icon, size: 44, color: _fdTextSec),
            ),
            const SizedBox(height: 20),
            Text(message,
                style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: _fdTextSec),
                textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(sub,
                style: const TextStyle(
                    fontSize: 13, color: Color(0xFF8B949E)),
                textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}