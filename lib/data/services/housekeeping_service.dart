import 'package:cloud_firestore/cloud_firestore.dart';

// ─────────────────────────────────────────
//  Save to: lib/services/cleanup_service.dart
//
//  Client-side fallback cleanup for old appointments.
//
//  This is a SAFETY NET, not the primary mechanism — the
//  This runs only when an admin opens the app. Scheduled Cloud Functions
//  require the Blaze plan, so this Spark-compatible cleanup is intentional.
//  It is safe to run repeatedly because each appointment is deleted once.
//
//  Rule: delete any appointment where:
//    - status is 'completed' or 'cancelled'
//    - dateTimestamp is more than 7 days in the past
//  Also deletes the matching 'appointment_slots' doc and any matching
//  'notifications' docs.
// ─────────────────────────────────────────

class HousekeepingService {
  static const _deletableStatuses = ['completed', 'cancelled'];

  /// Deletes old completed/cancelled appointments (7+ days past
  /// their session date) and any matching notification docs.
  /// Safe to call repeatedly — silently does nothing if there's
  /// nothing to clean up. Call this from initState() of the
  /// admin dashboard or admin appointments screen.
  static Future<int> runCleanup() async {
    final db = FirebaseFirestore.instance;
    final cutoff = DateTime.now().subtract(const Duration(days: 7));

    int deletedCount = 0;

    try {
      for (final status in _deletableStatuses) {
        final snapshot = await db
            .collection('appointments')
            .where('status', isEqualTo: status)
            .get();

        for (final doc in snapshot.docs) {
          final data = doc.data();
          final ts = data['dateTimestamp'];

          DateTime? apptDate;
          if (ts is Timestamp) {
            apptDate = ts.toDate();
          } else if (ts is DateTime) {
            apptDate = ts;
          }

          if (apptDate == null) continue;
          if (!apptDate.isBefore(cutoff)) continue;

          final batch = db.batch();

          // New notifications use the appointment ID as their doc ID.
          batch.delete(db.collection('notifications').doc(doc.id));

          // Legacy notifications had random IDs; match them by fields.
          final studentName = data['studentName'];
          final dateStr = data['date'];
          final time = data['time'];

          if (studentName != null && dateStr != null && time != null) {
            final notifSnap = await db
                .collection('notifications')
                .where('studentName', isEqualTo: studentName)
                .where('date', isEqualTo: dateStr)
                .where('time', isEqualTo: time)
                .get();

            for (final notifDoc in notifSnap.docs) {
              if (notifDoc.id != doc.id) {
                batch.delete(notifDoc.reference);
              }
            }
          }

          // The availability projection uses the appointment ID as its doc ID.
          batch.delete(
              db.collection('appointment_slots').doc(doc.id));
          batch.delete(doc.reference);
          await batch.commit();
          deletedCount++;
        }
      }
    } catch (e) {
      // Cleanup failures should never crash the app or block
      // the screen that triggered it — just skip silently.
    }

    return deletedCount;
  }
}