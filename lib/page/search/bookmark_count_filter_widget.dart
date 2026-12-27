import 'package:flutter/services.dart' show FilteringTextInputFormatter;
import 'package:material_ui/material_ui.dart';
import 'package:pixez/i18n.dart';
import 'package:pixez/page/search/bookmark_count_filter.dart';
import 'package:pixez/page/search/tag_keyword_block_filter.dart';
import 'package:pixez/page/search/tag_keyword_block_filter_widget.dart';

class BookmarkCountFilterChip extends StatelessWidget {
  final BookmarkCountFilter filter;
  final VoidCallback onTap;
  final VoidCallback onClear;

  const BookmarkCountFilterChip({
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
              child: Text(
                '${I18n.of(context).bookmark}: ${filter.formatRange()}',
                style: TextStyle(
                  fontSize: 12,
                  color: colorScheme.onSecondaryContainer,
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

class ActiveClientFilterBar extends StatelessWidget {
  final BookmarkCountFilter bookmarkFilter;
  final TagKeywordBlockFilter tagBlockFilter;
  final List<Widget> extraChips;
  final VoidCallback onTap;
  final VoidCallback onClearBookmark;
  final VoidCallback onClearTagBlock;
  final EdgeInsetsGeometry padding;

  const ActiveClientFilterBar({
    super.key,
    required this.bookmarkFilter,
    required this.tagBlockFilter,
    this.extraChips = const [],
    required this.onTap,
    required this.onClearBookmark,
    required this.onClearTagBlock,
    this.padding = const EdgeInsets.fromLTRB(16.0, 0.0, 16.0, 6.0),
  });

  @override
  Widget build(BuildContext context) {
    if (!bookmarkFilter.isActive &&
        !tagBlockFilter.isActive &&
        extraChips.isEmpty) {
      return const SizedBox.shrink();
    }
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: padding,
        child: Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            if (bookmarkFilter.isActive)
              BookmarkCountFilterChip(
                filter: bookmarkFilter,
                onTap: onTap,
                onClear: onClearBookmark,
              ),
            ...extraChips,
            if (tagBlockFilter.isActive)
              TagKeywordBlockFilterChip(
                filter: tagBlockFilter,
                onTap: onTap,
                onClear: onClearTagBlock,
              ),
          ],
        ),
      ),
    );
  }
}

class BookmarkCountFilterSection extends StatelessWidget {
  final BookmarkCountFilter filter;
  final TextEditingController minController;
  final TextEditingController maxController;
  final ValueChanged<BookmarkCountFilter> onChanged;

  const BookmarkCountFilterSection({
    super.key,
    required this.filter,
    required this.minController,
    required this.maxController,
    required this.onChanged,
  });

  void _notifyFromInputs() {
    onChanged(
      BookmarkCountFilter(
        min: BookmarkCountFilter.parseInput(minController.text),
        max: BookmarkCountFilter.parseInput(maxController.text),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasInput =
        minController.text.isNotEmpty || maxController.text.isNotEmpty;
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
                I18n.of(context).bookmark_count_filter,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              if (hasInput)
                TextButton(
                  onPressed: () {
                    minController.clear();
                    maxController.clear();
                    onChanged(BookmarkCountFilter.none);
                  },
                  child: Text(I18n.of(context).clear),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildPresetChip(
                  context,
                  label: I18n.of(context).date_preset_none,
                  selected:
                      filter.min == null &&
                      filter.max == null &&
                      minController.text.trim().isEmpty &&
                      maxController.text.trim().isEmpty,
                  onTap: () {
                    minController.clear();
                    maxController.clear();
                    onChanged(BookmarkCountFilter.none);
                  },
                ),
                for (final preset in BookmarkCountFilter.quickPresets)
                  _buildPresetChip(
                    context,
                    label: '$preset+',
                    selected: filter.min == preset && filter.max == null,
                    onTap: () {
                      minController.text = '$preset';
                      maxController.clear();
                      onChanged(BookmarkCountFilter(min: preset));
                    },
                  ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: minController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    isDense: true,
                    labelText: I18n.of(context).bookmark_min,
                    border: const OutlineInputBorder(),
                  ),
                  onChanged: (_) => _notifyFromInputs(),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8.0),
                child: Text('~'),
              ),
              Expanded(
                child: TextField(
                  controller: maxController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    isDense: true,
                    labelText: I18n.of(context).bookmark_max,
                    border: const OutlineInputBorder(),
                  ),
                  onChanged: (_) => _notifyFromInputs(),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPresetChip(
    BuildContext context, {
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
        decoration: BoxDecoration(
          color: selected ? colorScheme.secondaryContainer : null,
          borderRadius: BorderRadius.circular(8.0),
          border: Border.all(
            color: selected
                ? colorScheme.secondaryContainer
                : colorScheme.outlineVariant,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: selected
                ? colorScheme.onSecondaryContainer
                : colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}

class ClientFilterSheet extends StatefulWidget {
  final BookmarkCountFilter initialBookmarkFilter;
  final TagKeywordBlockFilter initialTagBlockFilter;
  final void Function(
    BookmarkCountFilter bookmarkFilter,
    TagKeywordBlockFilter tagBlockFilter,
  )
  onApply;

  const ClientFilterSheet({
    super.key,
    required this.initialBookmarkFilter,
    required this.initialTagBlockFilter,
    required this.onApply,
  });

  @override
  State<ClientFilterSheet> createState() => _ClientFilterSheetState();
}

class _ClientFilterSheetState extends State<ClientFilterSheet> {
  late BookmarkCountFilter _bookmarkFilter = widget.initialBookmarkFilter;
  late TagKeywordBlockFilter _tagBlockFilter = widget.initialTagBlockFilter;
  late final TextEditingController _minController;
  late final TextEditingController _maxController;
  late final TextEditingController _tagKeywordController;

  @override
  void initState() {
    super.initState();
    _minController = TextEditingController(
      text: widget.initialBookmarkFilter.min?.toString() ?? '',
    );
    _maxController = TextEditingController(
      text: widget.initialBookmarkFilter.max?.toString() ?? '',
    );
    _tagKeywordController = TextEditingController();
  }

  @override
  void dispose() {
    _minController.dispose();
    _maxController.dispose();
    _tagKeywordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: mediaQuery.viewInsets.bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: mediaQuery.size.height * 0.85),
          child: SizedBox(
            width: mediaQuery.size.width,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton(
                        onPressed: () {},
                        child: Text(
                          I18n.of(context).filter,
                          style: TextStyle(color: colorScheme.secondary),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          final normalizedBookmark =
                              BookmarkCountFilter.normalized(
                                min: BookmarkCountFilter.parseInput(
                                  _minController.text,
                                ),
                                max: BookmarkCountFilter.parseInput(
                                  _maxController.text,
                                ),
                              );
                          final mergedTagBlock = _tagBlockFilter.addFromInput(
                            _tagKeywordController.text,
                          );
                          widget.onApply(normalizedBookmark, mergedTagBlock);
                          Navigator.of(context).pop();
                        },
                        child: Text(
                          I18n.of(context).apply,
                          style: TextStyle(color: colorScheme.secondary),
                        ),
                      ),
                    ],
                  ),
                  BookmarkCountFilterSection(
                    filter: _bookmarkFilter,
                    minController: _minController,
                    maxController: _maxController,
                    onChanged: (value) {
                      setState(() {
                        _bookmarkFilter = value;
                      });
                    },
                  ),
                  TagKeywordBlockFilterSection(
                    filter: _tagBlockFilter,
                    controller: _tagKeywordController,
                    onChanged: (value) {
                      setState(() {
                        _tagBlockFilter = value;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
