import 'package:material_ui/material_ui.dart';
import 'package:pixez/i18n.dart';
import 'package:pixez/page/search/tag_keyword_block_filter.dart';

class TagKeywordBlockFilterSection extends StatelessWidget {
  final TagKeywordBlockFilter filter;
  final TextEditingController controller;
  final ValueChanged<TagKeywordBlockFilter> onChanged;

  const TagKeywordBlockFilterSection({
    super.key,
    required this.filter,
    required this.controller,
    required this.onChanged,
  });

  void _addPendingKeywords() {
    final updated = filter.addFromInput(controller.text);
    controller.clear();
    onChanged(updated);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final hasAny = filter.isActive || controller.text.isNotEmpty;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                I18n.of(context).tag_keyword_block_filter,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              if (hasAny)
                TextButton(
                  onPressed: () {
                    controller.clear();
                    onChanged(TagKeywordBlockFilter.none);
                  },
                  child: Text(I18n.of(context).clear),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: I18n.of(context).tag_keyword_block_hint,
                    border: const OutlineInputBorder(),
                  ),
                  onSubmitted: (_) => _addPendingKeywords(),
                  onChanged: (_) => onChanged(filter),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.add_circle_outline),
                onPressed: _addPendingKeywords,
              ),
            ],
          ),
        ),
        if (filter.isActive)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final kw in filter.keywords)
                    Container(
                      decoration: BoxDecoration(
                        color: colorScheme.secondaryContainer,
                        borderRadius: BorderRadius.circular(16.0),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(
                              12.0,
                              5.0,
                              4.0,
                              5.0,
                            ),
                            child: Text(
                              kw,
                              style: TextStyle(
                                fontSize: 12,
                                color: colorScheme.onSecondaryContainer,
                              ),
                            ),
                          ),
                          InkWell(
                            borderRadius: const BorderRadius.horizontal(
                              right: Radius.circular(16.0),
                            ),
                            onTap: () => onChanged(filter.removeKeyword(kw)),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                4.0,
                                5.0,
                                8.0,
                                5.0,
                              ),
                              child: Icon(
                                Icons.close,
                                size: 16,
                                color: colorScheme.onSecondaryContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class TagKeywordBlockFilterChip extends StatelessWidget {
  final TagKeywordBlockFilter filter;
  final VoidCallback onTap;
  final VoidCallback onClear;

  const TagKeywordBlockFilterChip({
    super.key,
    required this.filter,
    required this.onTap,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(16.0),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            borderRadius: const BorderRadius.horizontal(
              left: Radius.circular(16.0),
            ),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12.0, 5.0, 4.0, 5.0),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 200),
                child: Text(
                  '${I18n.of(context).tag_keyword_block_chip}: ${filter.formatSummary()}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: colorScheme.onSecondaryContainer,
                  ),
                ),
              ),
            ),
          ),
          InkWell(
            borderRadius: const BorderRadius.horizontal(
              right: Radius.circular(16.0),
            ),
            onTap: onClear,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4.0, 5.0, 8.0, 5.0),
              child: Icon(
                Icons.close,
                size: 16,
                color: colorScheme.onSecondaryContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
