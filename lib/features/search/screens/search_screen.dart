import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/route_names.dart';
import '../../../core/utils/category_localizer.dart';
import '../../../core/utils/extensions.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/tag_chip.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../categories/providers/categories_providers.dart';
import '../../questions/providers/questions_providers.dart';
import '../../questions/screens/widgets/question_card.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();
  String _query = '';
  String? _categorySlug;
  String? _language;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final categoriesAsync = ref.watch(categoriesProvider);

    final hasFilters =
        _query.trim().isNotEmpty || _categorySlug != null || _language != null;

    final params = QuestionFeedParams(
      categorySlug: _categorySlug,
      searchQuery: _query.trim().isEmpty ? null : _query.trim(),
      language: _language,
    );

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _controller,
          autofocus: true,
          decoration: InputDecoration(
            hintText: l10n.searchHint,
            border: InputBorder.none,
          ),
          onSubmitted: (v) => setState(() => _query = v),
          onChanged: (v) => setState(() => _query = v),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.searchFilters, style: context.textStyles.titleMedium),
                const SizedBox(height: 8),
                categoriesAsync.when(
                  loading: () => const SizedBox.shrink(),
                  error: (e, _) => const SizedBox.shrink(),
                  data: (categories) => Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: categories
                        .map(
                          (c) => TagChip(
                            label: localizedCategoryName(l10n, c.slug),
                            selected: _categorySlug == c.slug,
                            onTap: () => setState(() {
                              _categorySlug = _categorySlug == c.slug ? null : c.slug;
                            }),
                          ),
                        )
                        .toList(),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: ['de', 'en', 'ar']
                      .map(
                        (lang) => TagChip(
                          label: lang.toUpperCase(),
                          selected: _language == lang,
                          onTap: () => setState(() {
                            _language = _language == lang ? null : lang;
                          }),
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: !hasFilters
                ? EmptyState(message: l10n.searchHint, icon: Icons.search_rounded)
                : Consumer(
                    builder: (context, ref, _) {
                      final resultsAsync = ref.watch(questionFeedProvider(params));
                      return resultsAsync.when(
                        loading: () => const LoadingIndicator(),
                        error: (e, _) => ErrorView(message: l10n.errorLoadFailed),
                        data: (questions) {
                          if (questions.isEmpty) {
                            return EmptyState(
                              message: l10n.searchNoResults,
                              icon: Icons.search_off_rounded,
                            );
                          }
                          return ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: questions.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 10),
                            itemBuilder: (context, index) => QuestionCard(
                              question: questions[index],
                              onTap: () => context.push(
                                Routes.questionDetail(questions[index].id),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
