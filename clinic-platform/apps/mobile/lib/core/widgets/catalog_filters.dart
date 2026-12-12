import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../localization/app_localizations.dart';
import '../theme/app_theme.dart';

class CatalogFilters extends StatelessWidget {
  const CatalogFilters({
    super.key,
    required this.sort,
    required this.onSort,
    this.specialty,
    this.specialties = const {},
    this.onSpecialty,
    this.category,
    this.categories = const {},
    this.onCategory,
    this.doctors = false,
  });
  final String sort;
  final String? specialty, category;
  final Map<String, String> specialties, categories;
  final ValueChanged<String> onSort;
  final ValueChanged<String?>? onSpecialty, onCategory;
  final bool doctors;
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final sorts = {
      'featured': t.sortFeatured,
      'name': t.sortName,
      'price_asc': t.sortPriceAsc,
      'price_desc': t.sortPriceDesc,
      if (doctors) 'experience_desc': t.sortExperience,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (onSpecialty != null)
          _ChipRow(
            all: t.allSpecialties,
            options: specialties,
            selected: specialties.containsKey(specialty) ? specialty : null,
            onSelected: onSpecialty!,
          ),
        if (onCategory != null)
          _ChipRow(
            all: t.allCategories,
            options: categories,
            selected: categories.containsKey(category) ? category : null,
            onSelected: onCategory!,
          ),
        PopupMenuButton<String>(
          tooltip: t.sortLabel,
          initialValue: sort,
          onSelected: onSort,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          itemBuilder: (_) => [
            for (final e in sorts.entries)
              PopupMenuItem(
                value: e.key,
                child: Row(
                  children: [
                    Icon(
                      e.key == sort
                          ? PhosphorIconsFill.checkCircle
                          : PhosphorIconsRegular.circle,
                      size: 18,
                      color: e.key == sort
                          ? context.palette.primary
                          : context.palette.border,
                    ),
                    const SizedBox(width: 10),
                    Text(e.value),
                  ],
                ),
              ),
          ],
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  PhosphorIconsBold.sortAscending,
                  size: 16,
                  color: context.palette.secondary,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    '${t.sortLabel}: ${sorts[sort] ?? sorts.values.first}',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: context.palette.text,
                    ),
                  ),
                ),
                Icon(
                  PhosphorIconsBold.caretDown,
                  size: 14,
                  color: context.palette.secondary,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ChipRow extends StatelessWidget {
  const _ChipRow({
    required this.all,
    required this.options,
    required this.selected,
    required this.onSelected,
  });
  final String all;
  final Map<String, String> options;
  final String? selected;
  final ValueChanged<String?> onSelected;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        children: [
          for (final (id, label) in [
            (null, all),
            for (final e in options.entries) (e.key, e.value),
          ])
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                showCheckmark: false,
                label: Text(label),
                selected: selected == id,
                onSelected: (_) => onSelected(id),
              ),
            ),
        ],
      ),
    ),
  );
}
