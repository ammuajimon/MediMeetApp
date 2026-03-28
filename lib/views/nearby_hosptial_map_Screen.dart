import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:get/get.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:medimeet_app/services/hospital_data.dart';
import 'package:medimeet_app/services/hospital_selection_service.dart';

class NearbyHospitalMapScreen extends StatefulWidget {
  final bool isChanging;
  const NearbyHospitalMapScreen({Key? key, this.isChanging = false})
      : super(key: key);

  @override
  State<NearbyHospitalMapScreen> createState() =>
      _NearbyHospitalMapScreenState();
}

class _NearbyHospitalMapScreenState extends State<NearbyHospitalMapScreen> {
  static const Color _teal        = Color(0xFF0EA5A0);
  static const Color _textPrimary = Color(0xFF1A1F2E);
  static const Color _textSec     = Color(0xFF6E7781);
  static const Color _bg          = Color(0xFFF6F8FA);
  static const Color _border      = Color(0xFFD0D7DE);

  final MapController _mapController = MapController();

  Position?  _userPosition;
  bool       _locationLoading = true;
  bool       _confirming      = false;
  String     _locationError   = '';

  List<Map<String, dynamic>> _registeredHospitals = [];
  bool _hospitalsLoading = true;

  Map<String, dynamic>? _selectedHospital;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    await Future.wait([
      _getUserLocation(),
      _loadRegisteredHospitals(),
    ]);
    _autoSelectNearest();
  }

  // ── Get user GPS location ─────────────────────────────────
  Future<void> _getUserLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          _locationError   = 'Please enable location services.';
          _locationLoading = false;
        });
        return;
      }

      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.deniedForever) {
        setState(() {
          _locationError   = 'Location permission denied permanently.\nPlease enable it in app settings.';
          _locationLoading = false;
        });
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      setState(() {
        _userPosition    = pos;
        _locationLoading = false;
      });

      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) {
          try {
            _mapController.move(
              LatLng(pos.latitude, pos.longitude), 12);
          } catch (e) {
            debugPrint('Map not ready: $e');
          }
        }
      });
    } catch (e) {
      setState(() {
        _locationError   = 'Could not get location.\nPlease check location permissions.';
        _locationLoading = false;
      });
    }
  }

  // ── Load registered hospitals from Firestore ─────────────
  Future<void> _loadRegisteredHospitals() async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('hospital_admins')
          .where('isActive', isEqualTo: true)
          .get();

      // Build map of registered hospital names → hospitalId
      final Map<String, String> registeredNameToId = {};
      for (final doc in snap.docs) {
        final data = doc.data();
        final name = (data['hospitalName'] ?? '').toString().toLowerCase().trim();
        final id   = (data['hospitalId']   ?? '').toString();
        if (name.isNotEmpty && id.isNotEmpty) {
          registeredNameToId[name] = id;
        }
      }

      // Build full list from all 890 Kerala hospitals
      final list = <Map<String, dynamic>>[];
      for (final h in allKeralaHospitals) {
        final nameLower    = h.name.toLowerCase().trim();
        final registeredId = registeredNameToId[nameLower];
        final isRegistered = registeredId != null;

        list.add({
          'hospitalId':   registeredId ?? '',
          'hospitalName': h.name,
          'district':     h.district,
          'address':      h.address,
          'lat':          h.lat,
          'lng':          h.lng,
          'isRegistered': isRegistered,
        });
      }

      setState(() {
        _registeredHospitals = list;
        _hospitalsLoading    = false;
      });
    } catch (e) {
      debugPrint('❌ Error loading hospitals: $e');
      setState(() => _hospitalsLoading = false);
    }
  }

  // ── Auto select nearest hospital from ALL 890 ─────────────
  void _autoSelectNearest() {
    if (_userPosition == null || _registeredHospitals.isEmpty) return;

    Map<String, dynamic>? nearest;
    double minDist = double.infinity;

    for (final h in _registeredHospitals) {
      final dist = _distanceKm(
        _userPosition!.latitude,
        _userPosition!.longitude,
        h['lat'],
        h['lng'],
      );
      if (dist < minDist) {
        minDist = dist;
        nearest = h;
      }
    }

    if (nearest != null) {
      setState(() => _selectedHospital = nearest);
      Future.delayed(const Duration(milliseconds: 600), () {
        if (mounted) {
          try {
            _mapController.move(
              LatLng(nearest!['lat'], nearest['lng']), 14);
          } catch (e) {
            debugPrint('Map not ready: $e');
          }
        }
      });
    }
  }

  // ── Haversine distance ────────────────────────────────────
  double _distanceKm(double lat1, double lng1, double lat2, double lng2) {
    const r    = 6371.0;
    final dLat = _toRad(lat2 - lat1);
    final dLng = _toRad(lng2 - lng1);
    final a    = sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRad(lat1)) * cos(_toRad(lat2)) *
            sin(dLng / 2) * sin(dLng / 2);
    return r * 2 * atan2(sqrt(a), sqrt(1 - a));
  }

  double _toRad(double deg) => deg * pi / 180;

  // ── Select hospital ───────────────────────────────────────
  void _selectHospital(Map<String, dynamic> h) {
    setState(() => _selectedHospital = h);
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) {
        try {
          _mapController.move(LatLng(h['lat'], h['lng']), 15);
        } catch (e) {
          debugPrint('Map not ready: $e');
        }
      }
    });
  }

  // ── Confirm selection ─────────────────────────────────────
  Future<void> _confirmSelection() async {
    if (_selectedHospital == null) return;

    if (_selectedHospital!['isRegistered'] != true) {
      Get.snackbar(
        '🏥 Hospital Not Available',
        '${_selectedHospital!['hospitalName']} is not yet on MediMeet.\nPlease select an "Available" hospital.',
        snackPosition:   SnackPosition.BOTTOM,
        backgroundColor: Colors.orange.shade50,
        colorText:       Colors.orange.shade900,
        margin:          const EdgeInsets.all(16),
        borderRadius:    12,
        duration:        const Duration(seconds: 3),
      );
      return;
    }

    setState(() => _confirming = true);

    await HospitalSelectionService.instance.saveSelectedHospital(
      hospitalId:   _selectedHospital!['hospitalId'],
      hospitalName: _selectedHospital!['hospitalName'],
    );

    setState(() => _confirming = false);

    if (widget.isChanging) {
      Get.back(result: true);
    } else {
      Get.offAllNamed('/patient-dashboard');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(child: _buildContent()),
            _buildBottomPanel(),
          ],
        ),
      ),
    );
  }

  // ── Header ────────────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color:  Colors.white,
        border: Border(bottom: BorderSide(color: _border)),
      ),
      child: Row(
        children: [
          if (widget.isChanging) ...[
            GestureDetector(
              onTap: () => Get.back(),
              child: const Icon(Icons.arrow_back_rounded,
                  color: _textPrimary, size: 22),
            ),
            const SizedBox(width: 12),
          ],
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color:        _teal.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.local_hospital_rounded,
                color: _teal, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.isChanging ? 'Change Hospital' : 'Select Your Hospital',
                  style: const TextStyle(
                    fontSize:   16,
                    fontWeight: FontWeight.w700,
                    color:      _textPrimary,
                  ),
                ),
                Text(
                  widget.isChanging
                      ? 'Choose a different hospital'
                      : 'Showing nearest hospitals to your location',
                  style: const TextStyle(fontSize: 12, color: _textSec),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Main content ──────────────────────────────────────────
  Widget _buildContent() {
    if (_locationLoading || _hospitalsLoading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: _teal),
            SizedBox(height: 16),
            Text('Finding nearby hospitals...',
                style: TextStyle(color: _textSec, fontSize: 14)),
          ],
        ),
      );
    }

    if (_locationError.isNotEmpty) {
      return _buildErrorState();
    }

    if (_registeredHospitals.isEmpty) {
      return _buildNoHospitalsState();
    }

    return Stack(
      children: [
        // ── OpenStreetMap ───────────────────────────────────
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: _userPosition != null
                ? LatLng(_userPosition!.latitude, _userPosition!.longitude)
                : const LatLng(10.8505, 76.2711),
            initialZoom: 12,
          ),
          children: [
            TileLayer(
              urlTemplate:
                  'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.medimeet_app',
            ),
            MarkerLayer(
              markers: [
                // User location marker
                if (_userPosition != null)
                  Marker(
                    point: LatLng(
                        _userPosition!.latitude, _userPosition!.longitude),
                    width:  48,
                    height: 48,
                    child: Container(
                      decoration: BoxDecoration(
                        color:  Colors.blue.withOpacity(0.2),
                        shape:  BoxShape.circle,
                        border: Border.all(color: Colors.blue, width: 2.5),
                      ),
                      child: const Icon(Icons.my_location_rounded,
                          color: Colors.blue, size: 24),
                    ),
                  ),

                // All 890 hospital markers
                ..._registeredHospitals.map((h) {
                  final isSelected   =
                      _selectedHospital?['hospitalName'] == h['hospitalName'];
                  final isRegistered = h['isRegistered'] == true;

                  Color markerColor;
                  Color borderColor;
                  Color iconColor;

                  if (isSelected) {
                    markerColor = _teal;
                    borderColor = _teal;
                    iconColor   = Colors.white;
                  } else if (isRegistered) {
                    markerColor = Colors.white;
                    borderColor = _teal;
                    iconColor   = _teal;
                  } else {
                    markerColor = Colors.white;
                    borderColor = const Color(0xFFD0D7DE);
                    iconColor   = const Color(0xFFD0D7DE);
                  }

                  return Marker(
                    point:  LatLng(h['lat'], h['lng']),
                    width:  isSelected ? 52 : isRegistered ? 44 : 32,
                    height: isSelected ? 52 : isRegistered ? 44 : 32,
                    child: GestureDetector(
                      onTap: () {
                        if (isRegistered) {
                          _selectHospital(h);
                        } else {
                          Get.snackbar(
                            h['hospitalName'],
                            'Not yet registered on MediMeet',
                            snackPosition:   SnackPosition.BOTTOM,
                            backgroundColor: Colors.white,
                            colorText:       _textPrimary,
                            margin:          const EdgeInsets.all(16),
                            borderRadius:    12,
                            duration:        const Duration(seconds: 2),
                          );
                        }
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        decoration: BoxDecoration(
                          color:  markerColor,
                          shape:  BoxShape.circle,
                          border: Border.all(
                              color: borderColor,
                              width: isSelected ? 3 : 2),
                          boxShadow: isRegistered || isSelected
                              ? [
                                  BoxShadow(
                                    color: (isSelected
                                            ? _teal
                                            : Colors.black)
                                        .withOpacity(0.25),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ]
                              : [],
                        ),
                        child: Icon(
                          Icons.local_hospital_rounded,
                          color: iconColor,
                          size:  isSelected ? 28 : isRegistered ? 20 : 14,
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ],
        ),

        // ── Hospital list bottom sheet ──────────────────────
        DraggableScrollableSheet(
          initialChildSize: 0.32,
          minChildSize:     0.12,
          maxChildSize:     0.65,
          builder: (_, scrollCtrl) => Container(
            decoration: const BoxDecoration(
              color:        Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              boxShadow: [
                BoxShadow(
                    color:      Color(0x1A000000),
                    blurRadius: 20,
                    offset:     Offset(0, -4)),
              ],
            ),
            child: Column(
              children: [
                // Drag handle
                Container(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  width:  40,
                  height: 4,
                  decoration: BoxDecoration(
                    color:        _border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                // Header row
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 4),
                  child: Row(children: [
                    const Icon(Icons.local_hospital_rounded,
                        color: _teal, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      '${_registeredHospitals.length} Hospitals Near You',
                      style: const TextStyle(
                        fontSize:   14,
                        fontWeight: FontWeight.w700,
                        color:      _textPrimary,
                      ),
                    ),
                    const Spacer(),
                    // Legend
                    Row(children: [
                      Container(
                        width: 10, height: 10,
                        decoration: BoxDecoration(
                          color:  _teal,
                          shape:  BoxShape.circle,
                          border: Border.all(color: _teal),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Text('Available',
                          style: TextStyle(
                              fontSize: 10, color: _teal,
                              fontWeight: FontWeight.w600)),
                      const SizedBox(width: 10),
                      Container(
                        width: 10, height: 10,
                        decoration: BoxDecoration(
                          color:  Colors.white,
                          shape:  BoxShape.circle,
                          border: Border.all(
                              color: const Color(0xFFD0D7DE)),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Text('Not listed',
                          style: TextStyle(
                              fontSize: 10,
                              color:    Color(0xFFD0D7DE),
                              fontWeight: FontWeight.w600)),
                    ]),
                  ]),
                ),
                const Divider(height: 1, color: Color(0xFFE5E7EB)),
                Expanded(
                  child: Builder(builder: (_) {
                    // Sort by distance
                    final sorted = [..._registeredHospitals];
                    if (_userPosition != null) {
                      sorted.sort((a, b) {
                        final da = _distanceKm(
                            _userPosition!.latitude,
                            _userPosition!.longitude,
                            a['lat'], a['lng']);
                        final db = _distanceKm(
                            _userPosition!.latitude,
                            _userPosition!.longitude,
                            b['lat'], b['lng']);
                        return da.compareTo(db);
                      });
                    }
                    // Registered first, then unregistered
                    final regList   = sorted
                        .where((h) => h['isRegistered'] == true)
                        .toList();
                    final unregList = sorted
                        .where((h) => h['isRegistered'] != true)
                        .toList();
                    final allSorted = [...regList, ...unregList];

                    return ListView.separated(
                      controller:      scrollCtrl,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      itemCount:       allSorted.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: 6),
                      itemBuilder: (_, i) =>
                          _buildHospitalTile(allSorted[i]),
                    );
                  }),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── Hospital tile ─────────────────────────────────────────
  Widget _buildHospitalTile(Map<String, dynamic> h) {
    final isSelected   =
        _selectedHospital?['hospitalName'] == h['hospitalName'];
    final isRegistered = h['isRegistered'] == true;
    double? distKm;
    if (_userPosition != null) {
      distKm = _distanceKm(
        _userPosition!.latitude,
        _userPosition!.longitude,
        h['lat'],
        h['lng'],
      );
    }

    return GestureDetector(
      onTap: () {
        if (isRegistered) {
          _selectHospital(h);
        } else {
          Get.snackbar(
            h['hospitalName'],
            'This hospital is not yet registered on MediMeet.',
            snackPosition:   SnackPosition.BOTTOM,
            backgroundColor: Colors.white,
            colorText:       _textPrimary,
            margin:          const EdgeInsets.all(16),
            borderRadius:    12,
            duration:        const Duration(seconds: 2),
          );
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected
              ? _teal.withOpacity(0.08)
              : isRegistered
                  ? Colors.white
                  : const Color(0xFFFAFAFA),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? _teal
                : isRegistered
                    ? _border
                    : const Color(0xFFEEEEEE),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width:  42,
              height: 42,
              decoration: BoxDecoration(
                color: isSelected
                    ? _teal.withOpacity(0.15)
                    : isRegistered
                        ? _teal.withOpacity(0.08)
                        : const Color(0xFFF5F5F5),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.local_hospital_rounded,
                color: isSelected
                    ? _teal
                    : isRegistered
                        ? _teal
                        : const Color(0xFFDDDDDD),
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    h['hospitalName'],
                    style: TextStyle(
                      fontSize:   13,
                      fontWeight: FontWeight.w600,
                      color: isRegistered
                          ? (isSelected ? _teal : _textPrimary)
                          : const Color(0xFFBBBBBB),
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Row(children: [
                    Text(
                      h['district'],
                      style: TextStyle(
                          fontSize: 11,
                          color: isRegistered
                              ? _textSec
                              : const Color(0xFFCCCCCC)),
                    ),
                    if (isRegistered) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color:        _teal.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text('Available',
                            style: TextStyle(
                                fontSize:   9,
                                fontWeight: FontWeight.w700,
                                color:      _teal)),
                      ),
                    ],
                  ]),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (distKm != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? _teal.withOpacity(0.1)
                          : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      distKm < 1
                          ? '${(distKm * 1000).round()} m'
                          : '${distKm.toStringAsFixed(1)} km',
                      style: TextStyle(
                        fontSize:   11,
                        fontWeight: FontWeight.w600,
                        color: isSelected
                            ? _teal
                            : isRegistered
                                ? _textSec
                                : const Color(0xFFCCCCCC),
                      ),
                    ),
                  ),
                if (isSelected) ...[
                  const SizedBox(height: 4),
                  const Icon(Icons.check_circle_rounded,
                      color: _teal, size: 16),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ── Bottom confirm panel ──────────────────────────────────
  Widget _buildBottomPanel() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color:  Colors.white,
        border: Border(top: BorderSide(color: _border)),
        boxShadow: const [
          BoxShadow(
              color:      Color(0x0A000000),
              blurRadius: 8,
              offset:     Offset(0, -2)),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_selectedHospital != null) ...[
            Container(
              width:   double.infinity,
              padding: const EdgeInsets.all(12),
              margin:  const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: _selectedHospital!['isRegistered'] == true
                    ? _teal.withOpacity(0.06)
                    : Colors.orange.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: _selectedHospital!['isRegistered'] == true
                      ? _teal.withOpacity(0.2)
                      : Colors.orange.shade200,
                ),
              ),
              child: Row(children: [
                Icon(
                  _selectedHospital!['isRegistered'] == true
                      ? Icons.check_circle_rounded
                      : Icons.info_outline_rounded,
                  color: _selectedHospital!['isRegistered'] == true
                      ? _teal
                      : Colors.orange,
                  size: 18,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _selectedHospital!['hospitalName'],
                        style: TextStyle(
                          fontSize:   13,
                          fontWeight: FontWeight.w600,
                          color: _selectedHospital!['isRegistered'] == true
                              ? _teal
                              : Colors.orange.shade800,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (_selectedHospital!['isRegistered'] != true)
                        const Text(
                          'Not on MediMeet — please select an Available hospital',
                          style: TextStyle(
                              fontSize: 10, color: Colors.orange),
                        ),
                    ],
                  ),
                ),
              ]),
            ),
          ],
          SizedBox(
            width:  double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: _selectedHospital == null || _confirming
                  ? null
                  : _confirmSelection,
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    _selectedHospital?['isRegistered'] == true
                        ? _teal
                        : Colors.grey.shade400,
                foregroundColor:         Colors.white,
                disabledBackgroundColor: _teal.withOpacity(0.4),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
              child: _confirming
                  ? const SizedBox(
                      width:  22,
                      height: 22,
                      child:  CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : Text(
                      _selectedHospital?['isRegistered'] == true
                          ? (widget.isChanging
                              ? 'Confirm Hospital Change'
                              : 'Continue with This Hospital')
                          : 'Select an Available Hospital',
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w700),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Error state ───────────────────────────────────────────
  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.location_off_rounded,
                size: 56, color: Color(0xFFD0D7DE)),
            const SizedBox(height: 16),
            Text(_locationError,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 14, color: Color(0xFF6E7781))),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _locationLoading = true;
                  _locationError   = '';
                });
                _init();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _teal,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                elevation: 0,
              ),
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  // ── No hospitals state ────────────────────────────────────
  Widget _buildNoHospitalsState() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.local_hospital_outlined,
                size: 56, color: Color(0xFFD0D7DE)),
            SizedBox(height: 16),
            Text('No hospitals found.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 14, color: Color(0xFF6E7781))),
          ],
        ),
      ),
    );
  }
}