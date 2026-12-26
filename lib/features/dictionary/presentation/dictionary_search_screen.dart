import 'package:akari/app/app_controller.dart';
import 'package:akari/app/theme/app_colors.dart';
import 'package:akari/core/models/japanese_dictionary_entry.dart';
import 'package:akari/core/models/japanese_learning_item.dart';
import 'package:akari/features/learning/presentation/word_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class DictionarySearchScreen extends StatefulWidget {
  const DictionarySearchScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<DictionarySearchScreen> createState() => _DictionarySearchScreenState();
}

class _DictionarySearchScreenState extends State<DictionarySearchScreen> {
  final _queryController = TextEditingController();
  List<JapaneseDictionaryEntry> _results = const [];
  bool _searching = false;
  String? _error;

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  Future<void> _search([String? query]) async {
    final q = (query ?? _queryController.text).trim();
    if (q.isEmpty) {
      setState(() {
        _results = const [];
        _error = null;
      });
      return;
    }

    setState(() {
      _searching = true;
      _error = null;
    });

    try {
      if (!widget.controller.dictionary.isReady) {
        setState(() {
          _error = 'Dictionary is still loading. Try again in a moment.';
          _results = const [];
        });
        return;
      }
      final hits = await widget.controller.dictionary.search(q);
      setState(() => _results = hits.take(40).toList());
    } catch (e) {
      setState(() {
        _error = e.toString();
        _results = const [];
      });
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  JapaneseLearningItem _itemFromEntry(JapaneseDictionaryEntry entry) {
    return JapaneseLearningItem(
      id: 'dict_${entry.id}',
      expression: entry.expression,
      reading: entry.primaryReading,
      meanings: entry.meanings.isNotEmpty ? entry.meanings : ['—'],
      type: LearningItemType.vocabulary,
      jlptLevel: widget.controller.preferences.jlptLevel,
      enrichedFromDictionary: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.nightDeep,
      appBar: AppBar(
        title: const Text('Dictionary'),
        backgroundColor: AppColors.nightDeep,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _queryController,
              style: GoogleFonts.outfit(color: AppColors.mist),
              decoration: InputDecoration(
                hintText: 'Search Japanese or English…',
                hintStyle: GoogleFonts.outfit(color: AppColors.mistSoft),
                prefixIcon: const Icon(Icons.search, color: AppColors.jade),
                suffixIcon: _searching
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.jade,
                          ),
                        ),
                      )
                    : IconButton(
                        icon: const Icon(Icons.clear, color: AppColors.mistSoft),
                        onPressed: () {
                          _queryController.clear();
                          _search('');
                        },
                      ),
                filled: true,
                fillColor: AppColors.nightCard,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
              onSubmitted: _search,
              onChanged: (v) {
                if (v.trim().length >= 2) _search(v);
              },
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(_error!, style: const TextStyle(color: AppColors.coral)),
            ),
          Expanded(
            child: _results.isEmpty
                ? Center(
                    child: Text(
                      _queryController.text.isEmpty
                          ? 'Search by Japanese or English'
                          : 'No matches found',
                      style: GoogleFonts.outfit(color: AppColors.mistSoft),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _results.length,
                    separatorBuilder: (_, index) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final entry = _results[index];
                      final reading = entry.primaryReading;
                      return Material(
                        color: AppColors.nightCard,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => WordDetailScreen(
                                  item: _itemFromEntry(entry),
                                  controller: widget.controller,
                                ),
                              ),
                            );
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  entry.expression,
                                  style: GoogleFonts.outfit(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.jade,
                                  ),
                                ),
                                if (reading != null) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    reading,
                                    style: GoogleFonts.outfit(
                                      color: AppColors.mistMuted,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 6),
                                Text(
                                  entry.meanings.take(3).join('; '),
                                  style: GoogleFonts.outfit(
                                    color: AppColors.mist,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
