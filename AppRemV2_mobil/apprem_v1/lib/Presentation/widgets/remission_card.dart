import 'package:apprem_v1/Domain/entities/remission.dart';
import 'package:apprem_v1/Presentation/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// Tarjeta estándar de una nota de remisión para Home, Search e Historial
/// (Sección 2 y Sección 3 — UI_DESIGN_GUIDE.md).
class RemissionCard extends StatelessWidget {
  final Remission remission;
  final VoidCallback? onTap;

  const RemissionCard({
    super.key,
    required this.remission,
    this.onTap,
  });

  String _formatFolioBadge(String rawFolio) {
    final trimmed = rawFolio.trim();
    if (trimmed.isEmpty) return '#----';
    return trimmed.startsWith('#') ? trimmed : '#$trimmed';
  }

  /// Convierte siempre `creationDate.toLocal()` antes de mostrar en pantalla (Regla Sección 2).
  String _formatLocalDate(DateTime utcOrLocalDate) {
    final local = utcOrLocalDate.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final year = local.year.toString();
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month/$year · $hour:$minute';
  }

  String _formatItemsCount(int count) {
    return count == 1 ? '1 artículo' : '$count artículos';
  }

  String _formatCurrency(double amount) {
    final isNegative = amount < 0;
    final fixed = amount.abs().toStringAsFixed(2);
    final parts = fixed.split('.');
    final integerPart = parts[0].replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );
    final sign = isNegative ? '-' : '';
    return '$sign\$$integerPart.${parts[1]}';
  }

  @override
  Widget build(BuildContext context) {
    final folioText = _formatFolioBadge(remission.folio);
    final dateText = _formatLocalDate(remission.creationDate);
    final itemsText = _formatItemsCount(remission.details.length);
    final totalText = _formatCurrency(remission.totalAmount);

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: const BorderRadius.all(
          Radius.circular(AppSpacing.cardRadius),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Fila superior: Badge #FOLIO + indicador discreto local/nube + monto total
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: const BoxDecoration(
                      color: AppColors.navyPrimary,
                      borderRadius: BorderRadius.all(Radius.circular(8)),
                    ),
                    child: Text(
                      folioText,
                      style: const TextStyle(
                        color: AppColors.surfaceWhite,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        fontFeatures: AppTextStyles.tabularFigures,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _SyncStatusBadge(isSynced: remission.isSynced),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      totalText,
                      textAlign: TextAlign.right,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.amountMedium.copyWith(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Fila central: Nombre del cliente (clientNameSnapshot)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      remission.clientNameSnapshot,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  if (onTap != null) ...[
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: AppColors.textSecondary,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 6),

              // Fila inferior: Fecha local formateada + cantidad de productos
              Row(
                children: [
                  const Icon(
                    Icons.schedule_rounded,
                    size: 14,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      dateText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                        fontFeatures: AppTextStyles.tabularFigures,
                      ),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6),
                    child: Text(
                      '·',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.inventory_2_outlined,
                    size: 14,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    itemsText,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                      fontFeatures: AppTextStyles.tabularFigures,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SyncStatusBadge extends StatelessWidget {
  final bool isSynced;

  const _SyncStatusBadge({required this.isSynced});

  @override
  Widget build(BuildContext context) {
    final bgColor = isSynced ? AppColors.successBg : AppColors.scaffoldBg;
    final fgColor = isSynced ? AppColors.successGreen : AppColors.textSecondary;
    final borderColor =
        isSynced ? AppColors.successBg : AppColors.borderNeutral;
    final icon =
        isSynced ? Icons.cloud_done_outlined : Icons.smartphone_rounded;
    final label = isSynced ? 'Nube' : 'Local';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: const BorderRadius.all(Radius.circular(6)),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12.5, color: fgColor),
          const SizedBox(width: 3.5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: fgColor,
            ),
          ),
        ],
      ),
    );
  }
}
