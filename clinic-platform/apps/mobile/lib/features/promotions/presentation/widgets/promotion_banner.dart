import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/catalog_format.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/catalog_image.dart';
import '../../domain/entities/promotion.dart';
import '../../../../core/widgets/app_components.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

class PromotionBanner extends StatelessWidget {
  const PromotionBanner({super.key, required this.promotion});
  final Promotion promotion;
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!,
        locale = Localizations.localeOf(context).languageCode;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: context.palette.isDark
              ? const [Color(0xFF162A4D), Color(0xFF103A3B)]
              : const [Color(0xFFEAF1FE), Color(0xFFE3F6F3)],
        ),
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: context.palette.isDark ? context.palette.border : Colors.white,
        ),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppBadge(
                      label: '%',
                      tone: AppTone(Colors.white, context.palette.primary),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      localized(promotion.title, locale),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              CatalogImage(
                url: promotion.imageUrl,
                asset: 'assets/images/banner.svg',
                label: t.promotionalIllustration,
                height: 72,
                width: 72,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            localized(promotion.description, locale),
            style: TextStyle(color: context.palette.text, height: 1.45),
          ),
          if (promotion.action != null) ...[
            const SizedBox(height: 14),
            FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
              onPressed: () => promotion.action == 'doctors'
                  ? context.go('/doctors')
                  : context.push('/${promotion.action}'),
              icon: const Icon(PhosphorIconsBold.arrowRight, size: 16),
              label: Text(t.moreDetails),
            ),
          ],
        ],
      ),
    );
  }
}

class PromotionCarousel extends StatefulWidget {
  const PromotionCarousel({super.key, required this.promotions});
  final List<Promotion> promotions;
  @override
  State<PromotionCarousel> createState() => _PromotionCarouselState();
}

class _PromotionCarouselState extends State<PromotionCarousel> {
  int index = 0;
  final controller = PageController(viewportFraction: .96);
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.promotions.length == 1
      // A single programme needs no pager or dots.
      ? PromotionBanner(promotion: widget.promotions.first)
      : Column(
          children: [
            SizedBox(
              height: 280 * MediaQuery.textScalerOf(context).scale(1),
              child: PageView.builder(
                controller: controller,
                itemCount: widget.promotions.length,
                onPageChanged: (i) => setState(() => index = i),
                itemBuilder: (context, i) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: SingleChildScrollView(
                    child: PromotionBanner(promotion: widget.promotions[i]),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                widget.promotions.length,
                (i) => AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: index == i ? 22 : 6,
                  height: 6,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: index == i
                        ? context.palette.primary
                        : context.palette.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
          ],
        );
}
