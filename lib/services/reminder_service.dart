// lib/services/reminder_service.dart
import 'package:intl/intl.dart';
import '../models/models.dart';

class ReminderService {
  static const int intervalDays = 30;

  static bool isCustomerDue(CustomerModel c) {
    if (c.totalCredit <= 0 || c.phone.isEmpty) return false;
    // First reminder: only once the customer has been on the books for the
    // full interval (otherwise every brand-new credit showed as "due").
    if (c.lastReminderSentAt == null) {
      return c.dateAdded.isBefore(DateTime.now().subtract(const Duration(days: intervalDays)));
    }
    return c.lastReminderSentAt!
        .isBefore(DateTime.now().subtract(const Duration(days: intervalDays)));
  }

  static List<CustomerModel> getDue(List<CustomerModel> all) =>
      all.where(isCustomerDue).toList()
        ..sort((a, b) {
          if (a.lastReminderSentAt == null && b.lastReminderSentAt != null) return -1;
          if (a.lastReminderSentAt != null && b.lastReminderSentAt == null) return 1;
          if (a.lastReminderSentAt == null) return 0;
          return a.lastReminderSentAt!.compareTo(b.lastReminderSentAt!);
        });

  static int daysSinceReminder(CustomerModel c) {
    if (c.lastReminderSentAt == null) return -1;
    return DateTime.now().difference(c.lastReminderSentAt!).inDays;
  }

  static String buildMessage({
    required String customerName,
    required String shopName,
    required String currency,
    required double balance,
    required String lang,
  }) {
    final fmt = NumberFormat('#,##0', 'en_US');
    final balStr = '$currency ${fmt.format(balance)}';
    if (lang == 'ti') {
      return 'ሰላም $customerName,\n\n'
          'ካብ $shopName ዝወሃበ ዕዳ ዘዝክር ኣዋጅ ኢዩ።\n'
          'ዝተረፈ ዕዳ: $balStr\n\n'
          'ብዝቐልጠፈ ክትከፍሎ ኣቕልቦኻ ሃበና። የቐንየልና!\n'
          '— ብሂሳብ ተሰዲዱ';
    }
    if (lang == 'am') {
      return 'ሰላም $customerName,\n\n'
          'ይህ ከ$shopName የሚተላለፍ ጨዋ ማሳሰቢያ ነው።\n'
          'ያልተከፈለ ቀሪ ዕዳ: $balStr\n\n'
          'እባክዎ ሂሳብዎን በተቻለ ፍጥነት ይክፈሉ። አሜሴግናለሁ!\n'
          '— በሂሳብ ተልኳል';
    }
    if (lang == 'pt') {
      return 'Olá $customerName,\n\n'
          'Este é um lembrete amigável de $shopName.\n'
          'Tem um saldo em aberto de $balStr.\n\n'
          'Por favor liquide a sua conta assim que possível. Obrigado!\n'
          '— Enviado via Hisab';
    }
    return 'Hello $customerName,\n\n'
        'This is a friendly reminder from $shopName.\n'
        'You have an outstanding balance of $balStr.\n\n'
        'Please settle your account at your earliest convenience. Thank you!\n'
        '— Sent via Hisab';
  }

  static String buildWhatsAppUrl(String phone, String message) {
    final clean = phone.replaceAll(RegExp(r'[\s\-()]'), '');
    return 'https://wa.me/$clean?text=${Uri.encodeComponent(message)}';
  }
}
