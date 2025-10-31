import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';

class HotelStatusScreen extends StatelessWidget {
  HotelStatusScreen({super.key});

  final Color backgroundColor = const Color(0xFFFFF8E7);
  final Color caramel = const Color(0xFFD8B384);
  final Color textColor = const Color(0xFF3E2723);

  DateTime? parseTime(String timeStr) {
    try {
      final parts = timeStr.split(':');
      final hour = int.parse(parts[0]);
      final minute = int.parse(parts[1]);
      final now = DateTime.now();
      return DateTime(now.year, now.month, now.day, hour, minute);
    } catch (e) {
      return null;
    }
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
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('settings')
            .doc('hotel_status')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return _statusUnavailableCard();
          }

          final data = snapshot.data!.data() as Map<String, dynamic>;

          final bool manualIsOpen = data['isOpen'] ?? false;
          final openTimeStr = data['openTime'] ?? '--';
          final closeTimeStr = data['closeTime'] ?? '--';
          final List<dynamic> daysOpenRaw = data['daysOpen'] ?? [];
          final List<String> daysOpen =
              daysOpenRaw.map((e) => e.toString().toLowerCase()).toList();

          final allDays = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
          final displayNames = {
            'mon': 'Monday',
            'tue': 'Tuesday',
            'wed': 'Wednesday',
            'thu': 'Thursday',
            'fri': 'Friday',
            'sat': 'Saturday',
            'sun': 'Sunday',
          };

          final now = DateTime.now();
          final currentDayKey = allDays[now.weekday - 1];
          final openTime = parseTime(openTimeStr);
          final closeTime = parseTime(closeTimeStr);
          final isTodayOpen = daysOpen.contains(currentDayKey);

          bool isCurrentlyOpen = false;
          if (manualIsOpen &&
              openTime != null &&
              closeTime != null &&
              isTodayOpen) {
            final nowTime =
                DateTime(now.year, now.month, now.day, now.hour, now.minute);
            isCurrentlyOpen =
                nowTime.isAfter(openTime) && nowTime.isBefore(closeTime);
          }

          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                // Status Card
                AnimatedContainer(
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeInOut,
                  padding: const EdgeInsets.all(24),
                  margin: const EdgeInsets.only(bottom: 24),
                  decoration: BoxDecoration(
                    color: caramel,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 10,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Icon(
                        isCurrentlyOpen
                            ? Icons.check_circle_outline
                            : Icons.cancel_outlined,
                        size: 80,
                        color: isCurrentlyOpen
                            ? Colors.green.shade700
                            : Colors.red.shade700,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        isCurrentlyOpen
                            ? "We are OPEN"
                            : "We are CLOSED",
                        style: GoogleFonts.poppins(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        "Hours: $openTimeStr - $closeTimeStr",
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),

                // Title
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Center(
                    child: Text(
                      "Weekly Opening Schedule",
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: textColor,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),

                // List of days
                Expanded(
                  child: ListView.separated(
                    itemCount: allDays.length,
                    separatorBuilder: (_, __) => const Divider(
                      color: Colors.brown,
                      height: 1,
                      thickness: 0.6,
                    ),
                    itemBuilder: (context, index) {
                      final dayKey = allDays[index];
                      final day = displayNames[dayKey]!;
                      final isOpenDay = daysOpen.contains(dayKey);

                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        leading: Icon(
                          isOpenDay ? Icons.check_circle : Icons.cancel,
                          color: isOpenDay ? Colors.green : Colors.red,
                        ),
                        title: Text(
                          day,
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            color: textColor,
                          ),
                        ),
                        trailing: Text(
                          isOpenDay ? "Open" : "Closed",
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: isOpenDay
                                ? Colors.green.shade700
                                : Colors.red.shade700,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _statusUnavailableCard() {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(24),
        margin: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: caramel,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
              color: Colors.black26,
              blurRadius: 8,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Text(
          "Hotel status not available at the moment.",
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w500,
            color: Colors.white,
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
