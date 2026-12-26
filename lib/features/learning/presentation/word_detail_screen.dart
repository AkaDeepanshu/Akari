import 'package:akari/app/app_controller.dart';
import 'package:akari/app/theme/app_colors.dart';
import 'package:akari/core/models/japanese_learning_item.dart';
import 'package:akari/core/models/unified_japanese_entry.dart';
import 'package:akari/features/learning/presentation/widgets/pronunciation_button.dart';
import 'package:akari/features/learning/services/card_presentation_formatter.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class WordDetailScreen extends StatefulWidget {
  const WordDetailScreen({
    super.key,
    required this.item,
    required this.controller,
  });

  final JapaneseLearningItem item;
  final AppController controller;

  @override
  State<WordDetailScreen> createState() => _WordDetailScreenState();
}

class _WordDetailScreenState extends State<WordDetailScreen> {
  late UnifiedJapaneseEntry _entry;
  bool _loadingEnrichment = false;

  @override
  void initState() {
    super.initState();
    _entry = widget.controller.dictionaryRepository.fromItem(widget.item);
    _loadEnrichment();
  }

  Future<void> _loadEnrichment() async {
    if (!widget.controller.preferences.onlineEnrichmentEnabled) return;
    setState(() => _loadingEnrichment = true);
    final updated = await widget.controller.dictionaryRepository.enrichItem(
      widget.item,
      enrichmentEnabled: true,
      onUpdated: (entry) {
        if (mounted) setState(() => _entry = entry);
      },
    );
    if (mounted) {
      setState(() {
        _entry = updated;
        _loadingEnrichment = false;
      });
    }
  }

  Future<void> _speak() async {
    await widget.controller.speakCurrentItem(widget.item);
  }

  @override
  Widget build(BuildContext context) {
    final presentation = const CardPresentationFormatter().format(widget.item);

    return Scaffold(
      appBar: AppBar(title: const Text('Details')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 40),
        children: [
          Text(
            _entry.primaryMeaning,
            style: GoogleFonts.outfit(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: AppColors.mist,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            _entry.expression,
            style: GoogleFonts.outfit(
              fontSize: 64,
              fontWeight: FontWeight.w600,
              color: AppColors.jade,
              height: 1.05,
            ),
          ),
          if (_entry.reading != null) ...[
            const SizedBox(height: 12),
            Text(
              _entry.reading!,
              style: GoogleFonts.outfit(
                fontSize: 24,
                color: AppColors.mistMuted,
              ),
            ),
          ],
          if (_entry.romanization != null) ...[
            const SizedBox(height: 8),
            Text(
              _entry.romanization!,
              style: GoogleFonts.outfit(
                fontSize: 18,
                color: AppColors.gold,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
          const SizedBox(height: 20),
          PronunciationButton(
            enabled: widget.controller.preferences.pronunciationEnabled,
            availability: widget.controller.ttsAvailability,
            onSpeak: _speak,
          ),
          if (_loadingEnrichment || _entry.enrichmentLoading) ...[
            const SizedBox(height: 20),
            Row(
              children: [
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.jade,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  'Loading examples…',
                  style: GoogleFonts.outfit(color: AppColors.mistMuted),
                ),
              ],
            ),
          ],
          if (_entry.meanings.length > 1) ...[
            const SizedBox(height: 28),
            _SectionTitle('Also means'),
            ..._entry.meanings.skip(1).map(
              (meaning) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  meaning,
                  style: GoogleFonts.outfit(
                    fontSize: 17,
                    color: AppColors.mist,
                  ),
                ),
              ),
            ),
          ],
          if (_entry.examples.isNotEmpty) ...[
            const SizedBox(height: 28),
            _SectionTitle('Examples'),
            ..._entry.examples.map(
              (ex) => Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.nightCard,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.glassStroke),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ex.japanese,
                      style: GoogleFonts.outfit(
                        fontSize: 17,
                        color: AppColors.jade,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (ex.english.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        ex.english,
                        style: GoogleFonts.outfit(
                          fontSize: 15,
                          color: AppColors.mist,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
          if (_entry.partsOfSpeech.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text(
              _entry.partsOfSpeech.join(' · '),
              style: GoogleFonts.outfit(
                color: AppColors.mistSoft,
                fontSize: 14,
              ),
            ),
          ],
          if (_entry.onyomi.isNotEmpty) ...[
            const SizedBox(height: 24),
            _SectionTitle("On'yomi"),
            Text(
              _entry.onyomi.join(' · '),
              style: GoogleFonts.outfit(fontSize: 20, color: AppColors.mist),
            ),
          ],
          if (_entry.kunyomi.isNotEmpty) ...[
            const SizedBox(height: 24),
            _SectionTitle("Kun'yomi"),
            Text(
              _entry.kunyomi.join(' · '),
              style: GoogleFonts.outfit(fontSize: 20, color: AppColors.mist),
            ),
          ],
          if (presentation.focusCharacter != null) ...[
            const SizedBox(height: 24),
            _SectionTitle('Focus character'),
            Text(
              '${presentation.focusCharacter}'
              '${presentation.focusRomanization != null ? ' · ${presentation.focusRomanization}' : ''}',
              style: GoogleFonts.outfit(color: AppColors.mistMuted),
            ),
          ],
          if (_entry.strokeCount != null || _entry.grade != null) ...[
            const SizedBox(height: 24),
            Text(
              [
                if (_entry.strokeCount != null) '${_entry.strokeCount} strokes',
                if (_entry.grade != null) 'Grade ${_entry.grade}',
              ].join(' · '),
              style: GoogleFonts.outfit(color: AppColors.mistSoft),
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: GoogleFonts.outfit(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: AppColors.mist,
        ),
      ),
    );
  }
}
