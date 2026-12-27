import 'package:flutter/services.dart' show FilteringTextInputFormatter;
import 'package:material_ui/material_ui.dart';
import 'package:pixez/i18n.dart';
import 'package:pixez/page/novel/search/novel_text_length_filter.dart';

class NovelTextLengthFilterChip extends StatelessWidget {
  final NovelTextLengthFilter filter;
  final VoidCallback onTap;
  final VoidCallback onClear;

  const NovelTextLengthFilterChip({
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
                '${I18n.of(context).text_length_chip}: ${filter.formatRange()}',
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

class NovelTextLengthFilterSection extends StatelessWidget {
  final NovelTextLengthFilter filter;
  final TextEditingController minController;
  final TextEditingController maxController;
  final ValueChanged<NovelTextLengthFilter> onChanged;

  const NovelTextLengthFilterSection({
    super.key,
    required this.filter,
    required this.minController,
    required this.maxController,
    required this.onChanged,
  });

  void _notifyFromInputs() {
    onChanged(
      NovelTextLengthFilter(
        min: NovelTextLengthFilter.parseInput(minController.text),
        max: NovelTextLengthFilter.parseInput(maxController.text),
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
                I18n.of(context).text_length_filter,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              if (hasInput)
                TextButton(
                  onPressed: () {
                    minController.clear();
                    maxController.clear();
                    onChanged(NovelTextLengthFilter.none);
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
                    onChanged(NovelTextLengthFilter.none);
                  },
                ),
                for (final preset in NovelTextLengthFilter.quickPresets)
                  _buildPresetChip(
                    context,
                    label: '$preset+',
                    selected: filter.min == preset && filter.max == null,
                    onTap: () {
                      minController.text = '$preset';
                      maxController.clear();
                      onChanged(NovelTextLengthFilter(min: preset));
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
                    labelText: I18n.of(context).text_length_min,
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
                    labelText: I18n.of(context).text_length_max,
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
