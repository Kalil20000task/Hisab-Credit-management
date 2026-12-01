// lib/services/receipt_service.dart
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';
import '../models/models.dart';
import 'firebase_service.dart';

class ReceiptService {

  // ── WHATSAPP RECEIPT ──────────────────────────────────
  // One short format for every receipt: greeting, the items (each with the
  // date and time it was recorded — not when the message is sent), balance.
  //
  //   *Mukasa Store*
  //   +256771234567
  //
  //   Hello John, here is your receipt:
  //
  //   🔴 24 Oct 2026, 09:12
  //   2kg Sugar — UGX 5,000
  //
  //   Balance owed: *UGX 12,000*
  //   _Thank you — Hisab_
  static Future<bool> sendReceipt({
    required CustomerModel customer,
    required List<TransactionModel> transactions,
    required String shopName,
    required String shopPhone,
    required String currency,
    String lang = 'en',
    bool summary = false, // account summary (recent history) instead of a receipt
  }) {
    final message = buildReceiptMessage(
      customerName: customer.name, transactions: transactions,
      balance: customer.totalCredit, shopName: shopName, shopPhone: shopPhone,
      currency: currency, lang: lang, summary: summary,
    );
    return _openWhatsApp(customer.phone, message);
  }

  static String buildReceiptMessage({
    required String customerName,
    required List<TransactionModel> transactions,
    required double balance,
    required String shopName,
    required String shopPhone,
    required String currency,
    String lang = 'en',
    bool summary = false,
  }) {
    final fmt = NumberFormat('#,##0.##', 'en_US');
    final dateFmt = DateFormat('d MMM yyyy, HH:mm');
    final l = _labels(lang);

    // Oldest first, so the message reads in the order things happened
    final items = [...transactions]..sort((a, b) => a.date.compareTo(b.date));
    final lines = items.map((tx) {
      final isCredit = tx.type == 'credit';
      final label = tx.notes.isNotEmpty ? tx.notes : (isCredit ? l['credit']! : l['payment']!);
      return '${isCredit ? '🔴' : '🟢'} ${dateFmt.format(tx.date)}\n'
          '$label — ${isCredit ? '' : '-'}$currency ${fmt.format(tx.amount)}';
    }).join('\n\n');

    final balanceLine = balance > 0
        ? '${l['balance']}: *$currency ${fmt.format(balance)}*'
        : l['fully_paid']!;

    return '*$shopName*\n'
        '${shopPhone.isNotEmpty ? '$shopPhone\n' : ''}'
        '\n'
        '${l['hello']} $customerName, ${summary ? l['summary_intro'] : l['receipt_intro']}\n'
        '\n'
        '$lines\n'
        '\n'
        '$balanceLine\n'
        '_${l['thanks']}_';
  }

  // ── RECEIPT LABELS (language-aware) ──────────────────
  static Map<String, String> _labels(String lang) {
    if (lang == 'ti') return {
      'hello': 'ሰላም',
      'receipt_intro': 'ሪሲት ሕሳብካ እዚ እዩ፦',
      'summary_intro': 'ናይ ቀረባ እዋን ሕሳባትካ፦',
      'credit': 'ዕዳ',
      'payment': 'ክፍሊት',
      'balance': 'ዝተረፈ ዕዳ',
      'fully_paid': 'ዕዳ ተኸፊሉ ኣሎ ✅',
      'thanks': 'የቐንየልና — Hisab',
    };
    if (lang == 'am') return {
      'hello': 'ሰላም',
      'receipt_intro': 'የሂሳብዎ ደረሰኝ ይኸውና፦',
      'summary_intro': 'የቅርብ ጊዜ ግብይቶችዎ፦',
      'credit': 'ብድር',
      'payment': 'ክፍያ',
      'balance': 'ቀሪ ዕዳ',
      'fully_paid': 'ሂሳብዎ ሙሉ በሙሉ ተከፍሏል ✅',
      'thanks': 'እናመሰግናለን — Hisab',
    };
    if (lang == 'pt') return {
      'hello': 'Olá',
      'receipt_intro': 'aqui está o seu recibo:',
      'summary_intro': 'aqui está o resumo da sua conta:',
      'credit': 'Crédito',
      'payment': 'Pagamento',
      'balance': 'Saldo em dívida',
      'fully_paid': 'Conta totalmente paga ✅',
      'thanks': 'Obrigado — Hisab',
    };
    // English (default)
    return {
      'hello': 'Hello',
      'receipt_intro': 'here is your receipt:',
      'summary_intro': 'here is your account summary:',
      'credit': 'Credit',
      'payment': 'Payment',
      'balance': 'Balance owed',
      'fully_paid': 'Your account is fully paid ✅',
      'thanks': 'Thank you — Hisab',
    };
  }

  // ── CORE: OPEN WHATSAPP WITH MESSAGE ─────────────────
  // Callers check ConnectivityService.hasInternet() first; offline receipts
  // stay "unsent" on the customer page and can be sent later.
  // Never uses canLaunchUrl (unreliable offline).
  // Never awaits network calls before opening WhatsApp.
  static Future<bool> _openWhatsApp(String phone, String message) async {
    // Clean phone — digits only
    String cleaned = phone.replaceAll(RegExp(r'[^\d]'), '');
    if (cleaned.isEmpty) return false;
    if (cleaned.startsWith('00')) cleaned = cleaned.substring(2);

    final encoded = Uri.encodeComponent(message);

    // whatsapp:// scheme is the most reliable — opens WhatsApp directly
    // even when the device has no internet connection.
    // WhatsApp stores the message and sends it when connection is restored.
    final uris = [
      Uri.parse('whatsapp://send?phone=$cleaned&text=$encoded'),
      Uri.parse('https://wa.me/$cleaned?text=$encoded'),
    ];

    for (final uri in uris) {
      try {
        // Use platformDefault so Android uses the installed WhatsApp app
        final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
        if (ok) return true;
      } catch (_) {
        continue;
      }
    }
    return false;
  }

  // ── PDF RECEIPT ───────────────────────────────────────
  static Future<void> generateAndSharePDF({
    required CustomerModel customer,
    required List<TransactionModel> transactions,
    required String shopName,
    required String shopPhone,
    required String currency,
    required String ownerID,
    String lang = 'en',
  }) async {
    final fmt = NumberFormat('#,##0', 'en_US');
    final dateFmt = DateFormat('dd MMM yyyy');
    final timeFmt = DateFormat('dd MMM yyyy  HH:mm');

    final pdf = pw.Document();
    pdf.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(28),
      build: (ctx) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Container(
            padding: const pw.EdgeInsets.all(18),
            decoration: pw.BoxDecoration(color: PdfColor.fromHex('1A73E8'), borderRadius: pw.BorderRadius.circular(10)),
            child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
              pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                pw.Text('CREDIT RECEIPT', style: pw.TextStyle(color: PdfColors.white, fontSize: 20, fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 4),
                pw.Text(shopName, style: const pw.TextStyle(color: PdfColors.white, fontSize: 13)),
                if (shopPhone.isNotEmpty) pw.Text(shopPhone, style: const pw.TextStyle(color: PdfColors.white, fontSize: 11)),
              ]),
              pw.Text(dateFmt.format(DateTime.now()), style: pw.TextStyle(color: PdfColors.white, fontSize: 12, fontWeight: pw.FontWeight.bold)),
            ]),
          ),
          pw.SizedBox(height: 16),
          pw.Container(
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(color: PdfColor.fromHex('F4F6FA'), borderRadius: pw.BorderRadius.circular(8), border: pw.Border.all(color: PdfColor.fromHex('E0E0E0'))),
            child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
              pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                pw.Text('CUSTOMER', style: const pw.TextStyle(color: PdfColors.grey, fontSize: 10)),
                pw.SizedBox(height: 4),
                pw.Text(customer.name, style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
                pw.Text(customer.phone, style: const pw.TextStyle(color: PdfColors.grey, fontSize: 11)),
              ]),
              pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
                pw.Text('BALANCE', style: const pw.TextStyle(color: PdfColors.grey, fontSize: 10)),
                pw.SizedBox(height: 4),
                pw.Text('$currency ${fmt.format(customer.totalCredit)}',
                  style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold,
                    color: customer.totalCredit > 0 ? PdfColor.fromHex('EA4335') : PdfColor.fromHex('34A853'))),
              ]),
            ]),
          ),
          pw.SizedBox(height: 16),
          pw.Text('TRANSACTION HISTORY', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('757575'))),
          pw.SizedBox(height: 6),
          pw.Container(
            decoration: pw.BoxDecoration(borderRadius: pw.BorderRadius.circular(8), border: pw.Border.all(color: PdfColor.fromHex('E0E0E0'))),
            child: pw.Column(children: [
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: pw.BoxDecoration(color: PdfColor.fromHex('1A73E8'), borderRadius: const pw.BorderRadius.only(topLeft: pw.Radius.circular(8), topRight: pw.Radius.circular(8))),
                child: pw.Row(children: [
                  pw.Expanded(flex: 3, child: pw.Text('Date & Time', style: pw.TextStyle(color: PdfColors.white, fontWeight: pw.FontWeight.bold, fontSize: 10))),
                  pw.Expanded(flex: 2, child: pw.Text('Type', style: pw.TextStyle(color: PdfColors.white, fontWeight: pw.FontWeight.bold, fontSize: 10))),
                  pw.Expanded(flex: 2, child: pw.Text('Notes', style: pw.TextStyle(color: PdfColors.white, fontWeight: pw.FontWeight.bold, fontSize: 10))),
                  pw.Expanded(flex: 2, child: pw.Text('Amount', textAlign: pw.TextAlign.right, style: pw.TextStyle(color: PdfColors.white, fontWeight: pw.FontWeight.bold, fontSize: 10))),
                ]),
              ),
              ...transactions.take(20).map((tx) => pw.Container(
                padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: PdfColor.fromHex('EEEEEE'), width: 0.5))),
                child: pw.Row(children: [
                  pw.Expanded(flex: 3, child: pw.Text(timeFmt.format(tx.date), style: const pw.TextStyle(fontSize: 9))),
                  pw.Expanded(flex: 2, child: pw.Text(tx.type == 'credit' ? 'Credit' : 'Payment',
                    style: pw.TextStyle(fontSize: 9, color: tx.type == 'credit' ? PdfColor.fromHex('EA4335') : PdfColor.fromHex('34A853')))),
                  pw.Expanded(flex: 2, child: pw.Text(tx.notes.isEmpty ? '-' : tx.notes, style: const pw.TextStyle(fontSize: 9))),
                  pw.Expanded(flex: 2, child: pw.Text(
                    '${tx.type == 'credit' ? '+' : '-'}$currency ${fmt.format(tx.amount)}',
                    textAlign: pw.TextAlign.right,
                    style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold,
                      color: tx.type == 'credit' ? PdfColor.fromHex('EA4335') : PdfColor.fromHex('34A853')),
                  )),
                ]),
              )),
            ]),
          ),
          pw.SizedBox(height: 14),
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(color: PdfColor.fromHex('F4F6FA'), borderRadius: pw.BorderRadius.circular(8)),
            child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
              pw.Text('Generated by Hisab', style: const pw.TextStyle(color: PdfColors.grey, fontSize: 9)),
              pw.Text(dateFmt.format(DateTime.now()), style: const pw.TextStyle(color: PdfColors.grey, fontSize: 9)),
            ]),
          ),
        ],
      ),
    ));

    if (kIsWeb) {
      await sendReceipt(customer: customer, transactions: transactions.take(10).toList(), shopName: shopName, shopPhone: shopPhone, currency: currency, lang: lang, summary: true);
    } else {
      final output = await getTemporaryDirectory();
      final file = File('${output.path}/receipt_${customer.name.replaceAll(' ', '_')}.pdf');
      await file.writeAsBytes(await pdf.save());
      await Share.shareXFiles([XFile(file.path)],
        text: '📋 Receipt for ${customer.name}\nBalance: $currency ${NumberFormat('#,##0').format(customer.totalCredit)}\nFrom: $shopName');
      if (transactions.isNotEmpty) {
        await FirebaseService.markReceiptSent(transactions.first.id, ownerID);
      }
    }
  }
}
