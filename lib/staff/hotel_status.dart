import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';

class HotelStatus extends StatefulWidget {
  const HotelStatus({super.key});

  @override
  State<HotelStatus> createState() => _HotelStatusState();
}

class _HotelStatusState extends State<HotelStatus> {
  final _docRef = FirebaseFirestore.instance.collection('settings').doc('hotel_status');

  bool isOpen = true;
  String openTime = "09:00";
  String closeTime = "22:00";
  List<String> daysOpen = [];

  bool isLoading = true;

  final List<String> allDays = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];

  final Color backgroundColor = const Color(0xFFFFF8E7);
  final Color caramel = const Color(0xFFD8B384);
  final Color textColor = const Color(0xFF5C4033);

  @override
  void initState() {
    super.initState();
    loadHotelStatus();
  }

  Future<void> loadHotelStatus() async {
    try {
      final doc = await _docRef.get();
      if (doc.exists) {
        final data = doc.data()!;
        setState(() {
          isOpen = data['isOpen'] ?? true;
          openTime = data['openTime'] ?? "09:00";
          closeTime = data['closeTime'] ?? "22:00";
          daysOpen = List<String>.from(data['daysOpen'] ?? []);
        });
      }
    } catch (e) {
      debugPrint("Error loading hotel status: $e");
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> updateHotelStatus() async {
    await _docRef.set({
      'isOpen': isOpen,
      'openTime': openTime,
      'closeTime': closeTime,
      'daysOpen': daysOpen,
    });
  }

  Future<void> pickTime(BuildContext context, bool isOpening) async {
    final initial = isOpening
        ? TimeOfDay(hour: int.parse(openTime.split(":")[0]), minute: int.parse(openTime.split(":")[1]))
        : TimeOfDay(hour: int.parse(closeTime.split(":")[0]), minute: int.parse(closeTime.split(":")[1]));

    TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: initial,
    );

    if (picked != null) {
      final formatted = "${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}";
      setState(() {
        if (isOpening) {
          openTime = formatted;
        } else {
          closeTime = formatted;
        }
      });
      updateHotelStatus();
    }
  }

  Widget buildDayCheckbox(String day) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0),
      child: CheckboxListTile(
        activeColor: caramel,
        checkboxShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        title: Text(
          day.toUpperCase(),
          style: GoogleFonts.poppins(fontWeight: FontWeight.w500, color: textColor),
        ),
        value: daysOpen.contains(day),
        onChanged: (val) {
          setState(() {
            val == true ? daysOpen.add(day) : daysOpen.remove(day);
          });
          updateHotelStatus();
        },
      ),
    );
  }

  Widget sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(
        title,
        style: GoogleFonts.poppins(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: caramel,
        foregroundColor: Colors.white,
        elevation: 2,
        title: Text(
          "Hotel Status",
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, size: 28),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFD8B384)))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Status Switch (Inverted)
                  Card(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 4,
                    child: SwitchListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      title: Text(
                        isOpen ? "Hotel is Open" : "Hotel is Closed",
                        style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w500, color: textColor),
                      ),
                      value: !isOpen, // Inverted logic
                      activeColor: Colors.red,
                      inactiveThumbColor: Colors.green,
                      inactiveTrackColor: Colors.green[200],
                      onChanged: (val) {
                        setState(() => isOpen = !val); // Reverse the state
                        updateHotelStatus();
                      },
                    ),
                  ),

                  // Operating Hours
                  sectionTitle("Operating Hours"),
                  Card(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 4,
                    child: Column(
                      children: [
                        ListTile(
                          title: Text("Open Time: $openTime",
                              style: GoogleFonts.poppins(fontWeight: FontWeight.w500, color: textColor)),
                          trailing: const Icon(Icons.access_time, color: Color(0xFF5C4033)),
                          onTap: () => pickTime(context, true),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          title: Text("Close Time: $closeTime",
                              style: GoogleFonts.poppins(fontWeight: FontWeight.w500, color: textColor)),
                          trailing: const Icon(Icons.access_time, color: Color(0xFF5C4033)),
                          onTap: () => pickTime(context, false),
                        ),
                      ],
                    ),
                  ),

                  // Days Open
                  sectionTitle("Days Open"),
                  Card(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 3,
                    child: Column(
                      children: allDays.map(buildDayCheckbox).toList(),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
