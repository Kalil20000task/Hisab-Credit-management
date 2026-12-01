// lib/widgets/common_widgets.dart
import 'package:flutter/material.dart';
import '../utils/app_state.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../utils/app_theme.dart';

class StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final Color? arrowColor;
  final VoidCallback? onTap;
  const StatCard({super.key, required this.title, required this.value, required this.icon, required this.color, this.arrowColor, this.onTap});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final effectiveArrow = arrowColor ?? color;
    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.4)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                      child: Icon(icon, color: color, size: 22),
                    ),
                    if (onTap != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                        decoration: BoxDecoration(
                          color: effectiveArrow.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: effectiveArrow.withValues(alpha: 0.4), width: 1),
                        ),
                        child: Icon(Icons.arrow_forward_rounded, size: 16, color: effectiveArrow),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: cs.onSurface)),
                const SizedBox(height: 4),
                Text(title, style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant), maxLines: 2),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class CustomerCard extends StatelessWidget {
  final String name;
  final String phone;
  final double totalCredit;
  final VoidCallback onTap;
  final String currency;
  const CustomerCard({super.key, required this.name, required this.phone, required this.totalCredit, required this.onTap, this.currency = 'UGX'});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isOwed = totalCredit > 0;
    final fmt = NumberFormat('#,##0', 'en_US');
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.4)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: CircleAvatar(
          backgroundColor: AppTheme.primary.withValues(alpha: 0.1),
          radius: 22,
          child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?',
              style: const TextStyle(color: AppTheme.primary, fontWeight: FontWeight.bold, fontSize: 16)),
        ),
        // One line each: long names / numbers end with … instead of wrapping
        title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(fontWeight: FontWeight.w600, color: cs.onSurface, fontSize: 15)),
        subtitle: Text(phone, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text('$currency ${fmt.format(totalCredit)}',
                style: TextStyle(color: isOwed ? AppTheme.danger : AppTheme.accent, fontWeight: FontWeight.bold, fontSize: 13)),
            const SizedBox(height: 2),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: (isOwed ? AppTheme.danger : AppTheme.accent).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(isOwed ? context.watch<LangProvider>().t('status_owes') : context.watch<LangProvider>().t('status_clear'),
                  style: TextStyle(color: isOwed ? AppTheme.danger : AppTheme.accent, fontSize: 10, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
  }
}

class TransactionTile extends StatelessWidget {
  final String type;
  final double amount;
  final String notes;
  final DateTime date;
  final String currency;
  /// WhatsApp receipt status: true = sent, false = not sent yet, null = not tracked
  final bool? receiptSent;
  final VoidCallback? onSendReceipt;
  final String sentLabel, unsentLabel;
  const TransactionTile({super.key, required this.type, required this.amount, required this.notes, required this.date, this.currency = 'UGX',
      this.receiptSent, this.onSendReceipt, this.sentLabel = 'Receipt sent', this.unsentLabel = 'Not sent · Send'});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isCredit = type == 'credit';
    final fmt = NumberFormat('#,##0', 'en_US');
    final dateFmt = DateFormat('dd MMM yyyy • HH:mm');
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: (isCredit ? AppTheme.danger : AppTheme.accent).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(isCredit ? Icons.arrow_upward : Icons.arrow_downward,
                color: isCredit ? AppTheme.danger : AppTheme.accent, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.watch<LangProvider>().t(isCredit ? 'credit_given' : 'payment_received'),
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: cs.onSurface)),
                if (notes.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(notes, style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
                ],
                const SizedBox(height: 2),
                Text(dateFmt.format(date), style: TextStyle(color: cs.onSurfaceVariant, fontSize: 11)),
                if (receiptSent == true) ...[
                  const SizedBox(height: 4),
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.done_all_rounded, size: 14, color: AppTheme.accent),
                    const SizedBox(width: 4),
                    Text(sentLabel, style: const TextStyle(fontSize: 11, color: AppTheme.accent)),
                  ]),
                ] else if (receiptSent == false) ...[
                  const SizedBox(height: 4),
                  InkWell(
                    onTap: onSendReceipt,
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppTheme.warning.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.schedule_send_rounded, size: 14, color: Color(0xFFB26A00)),
                        const SizedBox(width: 4),
                        Text(unsentLabel, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFFB26A00))),
                      ]),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Text('${isCredit ? '+' : '-'}$currency ${fmt.format(amount)}',
              style: TextStyle(color: isCredit ? AppTheme.danger : AppTheme.accent, fontWeight: FontWeight.bold, fontSize: 13)),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  const EmptyState({super.key, required this.icon, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 72, color: cs.onSurfaceVariant.withValues(alpha: 0.3)),
            const SizedBox(height: 16),
            Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: cs.onSurfaceVariant)),
            const SizedBox(height: 8),
            Text(subtitle, textAlign: TextAlign.center, style: TextStyle(color: cs.onSurfaceVariant, fontSize: 14)),
          ],
        ),
      ),
    );
  }
}

/// Keeps forms and text pages at a comfortable width on tablets (centred),
/// and changes nothing on phones.
class ReadableWidth extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  const ReadableWidth({super.key, required this.child, this.maxWidth = 600});

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(constraints: BoxConstraints(maxWidth: maxWidth), child: child),
      );
}
