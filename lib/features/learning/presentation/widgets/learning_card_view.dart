import 'dart:ui';

import 'package:akari/app/theme/app_colors.dart';
import 'package:akari/core/models/japanese_learning_item.dart';
import 'package:akari/features/learning/services/card_presentation_formatter.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class LearningCardView extends StatelessWidget {
  const LearningCardView({
    super.key,
    required this.item,
    this.compact = false,
    this.onTap,
    this.onSpeak,
    this.showSpeaker = false,
    this.speakerEnabled = true,
    this.showEyebrow = true,
    this.fixedSize = true,
  });

  final JapaneseLearningItem item;
  final bool compact;
  final VoidCallback? onTap;
  final VoidCallback? onSpeak;
  final bool showSpeaker;
  final bool speakerEnabled;
  final bool showEyebrow;
  final bool fixedSize;

  static const double cardWidth = 300;
  static const double cardHeight = 420;

  @override
  Widget build(BuildContext context) {
    final pad = compact ? 20.0 : 24.0;
    final presentation = const CardPresentationFormatter().format(item);

    final content = Padding(
      padding: EdgeInsets.all(pad),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (showEyebrow)
            Row(
              children: [
                Container(
                  width: 4,
                  height: 16,
                  decoration: BoxDecoration(
                    color: AppColors.jade,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '今日の日本語',
                    style: GoogleFonts.outfit(
                      color: AppColors.jade,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                      letterSpacing: 1.4,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.coral.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    presentation.metaLine,
                    style: GoogleFonts.outfit(
                      color: AppColors.coral,
                      fontWeight: FontWeight.w700,
                      fontSize: 10,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ],
            ),
          if (showEyebrow) SizedBox(height: compact ? 16 : 22),
          Text(
            presentation.primaryMeaning,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.outfit(
              fontSize: compact ? 20 : 24,
              fontWeight: FontWeight.w700,
              color: AppColors.mist,
              height: 1.2,
            ),
          ),
          if (presentation.secondaryMeaning != null) ...[
            const SizedBox(height: 4),
            Text(
              presentation.secondaryMeaning!,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.outfit(
                color: AppColors.mistSoft,
                fontSize: 14,
              ),
            ),
          ],
          Expanded(
            child: Center(
              child: Text(
                presentation.expression,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.outfit(
                  fontSize: compact ? 46 : 56,
                  fontWeight: FontWeight.w600,
                  color: AppColors.jade,
                  height: 1.05,
                  letterSpacing: 1,
                ),
              ),
            ),
          ),
          if (presentation.reading != null) ...[
            Text(
              presentation.reading!,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.outfit(
                color: AppColors.mistMuted,
                fontWeight: FontWeight.w500,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 4),
          ],
          if (presentation.romanization != null)
            Text(
              presentation.romanization!,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.outfit(
                color: AppColors.gold,
                fontStyle: FontStyle.italic,
                fontSize: 15,
              ),
            ),
          if (presentation.focusCharacter != null) ...[
            const SizedBox(height: 12),
            Text(
              'Focus · ${presentation.focusCharacter}'
              '${presentation.focusRomanization != null ? ' · ${presentation.focusRomanization}' : ''}',
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.outfit(
                color: AppColors.mistSoft,
                fontSize: 13,
              ),
            ),
          ],
          if (showSpeaker && onSpeak != null) ...[
            const SizedBox(height: 14),
            Material(
              color: speakerEnabled
                  ? AppColors.jade.withValues(alpha: 0.14)
                  : AppColors.nightCard,
              borderRadius: BorderRadius.circular(999),
              child: InkWell(
                onTap: speakerEnabled ? onSpeak : null,
                borderRadius: BorderRadius.circular(999),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  child: Icon(
                    Icons.volume_up_rounded,
                    size: 20,
                    color: speakerEnabled ? AppColors.jade : AppColors.mistSoft,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );

    final card = GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        width: fixedSize ? cardWidth : null,
        height: fixedSize ? cardHeight : null,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.nightMid,
              AppColors.nightCard,
              Color(0xFF0A2436),
            ],
          ),
          border: Border.all(color: AppColors.glassStroke),
          boxShadow: [
            BoxShadow(
              color: AppColors.jade.withValues(alpha: 0.18),
              blurRadius: 28,
              offset: const Offset(0, 14),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.35),
              blurRadius: 24,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned(
              top: -40,
              right: -30,
              child: Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.jade.withValues(alpha: 0.08),
                ),
              ),
            ),
            Positioned(
              bottom: -50,
              left: -20,
              child: Container(
                width: 160,
                height: 160,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.coral.withValues(alpha: 0.07),
                ),
              ),
            ),
            BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 0.5, sigmaY: 0.5),
              child: content,
            ),
          ],
        ),
      ),
    );

    if (!fixedSize) return card;
    return Center(child: card);
  }
}
