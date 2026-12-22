import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../design_system/components/ui_components.dart';
import '../../../marketplace/marketplace.dart';
import '../../../marketplace/marketplace_ui.dart';

class HomeTrustStrip extends StatelessWidget {
  const HomeTrustStrip({super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
    child: Wrap(
      alignment: WrapAlignment.center,
      spacing: 20,
      runSpacing: 10,
      children: [
        for (final item in [
          (AppIcons.shield, 'Approved vendors'),
          (AppIcons.flower, 'Made for your moments'),
        ])
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(item.$1, size: 13, color: AppColors.primary),
              const SizedBox(width: 6),
              Text(
                item.$2,
                style: const TextStyle(
                  fontSize: 10.5,
                  color: AppColors.muted,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
      ],
    ),
  );
}

class WebsiteSectionHeading extends StatelessWidget {
  const WebsiteSectionHeading({
    super.key,
    required this.eyebrow,
    required this.title,
    this.emphasis,
    this.description,
    this.centered = false,
    this.actionLabel,
    this.onAction,
  });
  final String eyebrow, title;
  final String? emphasis, description, actionLabel;
  final bool centered;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: LayoutBuilder(
      builder: (context, bounds) {
        final stacked =
            bounds.maxWidth < 300 ||
            MediaQuery.textScalerOf(context).scale(12) > 18;
        final heading = Text.rich(
          TextSpan(
            children: [
              TextSpan(text: title),
              if (emphasis != null)
                TextSpan(
                  text: emphasis,
                  style: const TextStyle(
                    fontStyle: FontStyle.italic,
                    color: AppColors.primary,
                  ),
                ),
            ],
          ),
          textAlign: centered ? TextAlign.center : TextAlign.start,
          style: AppTypography.display.copyWith(
            fontSize: 26,
            height: 1.2,
            letterSpacing: -.6,
          ),
        );
        final action = onAction == null
            ? null
            : Semantics(
                label: actionLabel,
                child: TextButton(
                  onPressed: onAction,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 10,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          actionLabel == 'All categories'
                              ? 'All categories'
                              : 'View all',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 5),
                      const Icon(AppIcons.arrow, size: 14),
                    ],
                  ),
                ),
              );
        return Column(
          crossAxisAlignment: centered
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.start,
          children: [
            Text(
              eyebrow,
              textAlign: centered ? TextAlign.center : TextAlign.start,
              style: const TextStyle(
                fontSize: 8.5,
                height: 1.5,
                letterSpacing: 1.55,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 9),
            if (action != null && !stacked)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: heading),
                  const SizedBox(width: 12),
                  action,
                ],
              )
            else
              heading,
            if (description != null) ...[
              const SizedBox(height: 9),
              Text(
                description!,
                textAlign: centered ? TextAlign.center : TextAlign.start,
                style: const TextStyle(
                  fontSize: 12.5,
                  height: 1.6,
                  color: AppColors.muted,
                ),
              ),
            ],
            if (action != null && stacked) ...[
              const SizedBox(height: 4),
              action,
            ],
          ],
        );
      },
    ),
  );
}

class WebsiteSectionLink extends StatelessWidget {
  const WebsiteSectionLink({
    super.key,
    required this.label,
    required this.onPressed,
  });
  final String label;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(shape: const StadiumBorder()),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: Text(label)),
        const SizedBox(width: 14),
        const Icon(AppIcons.arrow, size: 16),
      ],
    ),
  );
}

class HomeHowItWorks extends StatelessWidget {
  const HomeHowItWorks({super.key, required this.onExplore});
  final VoidCallback onExplore;
  static const steps = [
    (
      'Find your favourites',
      'Explore places and professionals you love.',
      AppIcons.search,
    ),
    (
      'Compare the details',
      'Review services, prices and customer feedback.',
      AppIcons.heart,
    ),
    (
      'Make it yours',
      'Connect with your team and plan the details.',
      AppIcons.chat,
    ),
    (
      'Enjoy your moment',
      'Bring your celebration beautifully to life.',
      AppIcons.flower,
    ),
  ];

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: AppColors.sectionTint,
      borderRadius: BorderRadius.circular(24),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const WebsiteSectionHeading(
          eyebrow: 'A LITTLE LESS OVERWHELM',
          title: 'From inspiration to celebration.',
          description: 'One thoughtful step at a time.',
        ),
        LayoutBuilder(
          builder: (context, bounds) {
            final stacked = MediaQuery.textScalerOf(context).scale(12) > 18;
            Widget step(int index) => Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.warmSurface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(steps[index].$3, size: 22, color: AppColors.primary),
                      const Spacer(),
                      Text(
                        '0${index + 1}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.eyebrow,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    steps[index].$1,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      fontWeight: FontWeight.w700,
                      color: AppColors.heading,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    steps[index].$2,
                    style: const TextStyle(
                      fontSize: 11.5,
                      height: 1.6,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            );
            return Column(
              children: [
                if (stacked)
                  for (var i = 0; i < steps.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: step(i),
                    )
                else
                  for (var i = 0; i < steps.length; i += 2)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: step(i)),
                            const SizedBox(width: 12),
                            Expanded(child: step(i + 1)),
                          ],
                        ),
                      ),
                    ),
              ],
            );
          },
        ),
        const SizedBox(height: 8),
        WebsiteSectionLink(
          label: 'Find your first favourite',
          onPressed: onExplore,
        ),
      ],
    ),
  );
}

class HomeWhyChooseUs extends StatelessWidget {
  const HomeWhyChooseUs({super.key, this.image});
  final String? image;
  static const benefits = [
    (
      'People you can feel good about',
      'Browse approved professionals and their customer reviews.',
      AppIcons.shield,
    ),
    (
      'A clearer picture of the price',
      'Compare starting prices and discuss what is included.',
      AppIcons.money,
    ),
    (
      'Every detail, brought together',
      'Find your venue, your team and your finishing touches.',
      AppIcons.flower,
    ),
    (
      'A little help along the way',
      'Reach our team whenever you need a helping hand.',
      AppIcons.headset,
    ),
  ];

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 28, 16, 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.warmSurface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.homeBorder),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'THE MARRYNEST DIFFERENCE',
                      style: TextStyle(
                        fontSize: 8.5,
                        letterSpacing: 1.2,
                        height: 1.6,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'More joy in the journey.',
                      style: AppTypography.display.copyWith(
                        fontSize: 26,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 9),
                    const Text(
                      'A little more clarity. A little less stress.',
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.6,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              if (MediaQuery.textScalerOf(context).scale(12) <= 18) ...[
                const SizedBox(width: 16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: SizedBox(
                    width: 98,
                    height: 144,
                    child: image == null
                        ? Image.asset(
                            AppAssets.weddingGarden,
                            fit: BoxFit.cover,
                            excludeFromSemantics: true,
                          )
                        : MarketplaceNetworkImage(
                            url: image,
                            cloudinaryOnly: true,
                            iconOnlyFallback: true,
                            label: 'Wedding decoration',
                          ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 22),
        for (final benefit in benefits)
          Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.blush,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(benefit.$3, size: 17, color: AppColors.primary),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        benefit.$1,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.4,
                          fontWeight: FontWeight.w600,
                          color: AppColors.heading,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        benefit.$2,
                        style: const TextStyle(
                          fontSize: 12,
                          height: 1.6,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}

class HomeStories extends StatefulWidget {
  const HomeStories({super.key, required this.stories});
  final List<CustomerStory> stories;

  @override
  State<HomeStories> createState() => _HomeStoriesState();
}

class _HomeStoriesState extends State<HomeStories> {
  static const _pageSize = 2;
  static const _maxStories = 10;
  int _page = 0;

  @override
  void didUpdateWidget(covariant HomeStories oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.stories != widget.stories) _page = 0;
  }

  @override
  Widget build(BuildContext context) {
    final stories = widget.stories.take(_maxStories).toList();
    final pageCount = (stories.length / _pageSize).ceil();
    return Column(
      children: [
        for (final story in stories.skip(_page * _pageSize).take(_pageSize))
          HomeStoryCard(key: ValueKey(story.id), story: story),
        if (pageCount > 1)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                tooltip: 'Previous reviews',
                onPressed: _page > 0 ? () => setState(() => _page--) : null,
                icon: const Icon(AppIcons.back, size: 18),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Text('Page ${_page + 1} of $pageCount'),
              ),
              IconButton(
                tooltip: 'Next reviews',
                onPressed: _page + 1 < pageCount
                    ? () => setState(() => _page++)
                    : null,
                icon: const Icon(AppIcons.forward, size: 18),
              ),
            ],
          ),
      ],
    );
  }
}

class HomeStoryCard extends StatelessWidget {
  const HomeStoryCard({super.key, required this.story});
  final CustomerStory story;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 14),
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: AppColors.warmSurface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.homeBorder),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                label: '${story.rating} out of 5 stars',
                excludeSemantics: true,
                child: Wrap(
                  spacing: 3,
                  children: [
                    for (var i = 0; i < 5; i++)
                      Icon(
                        i < story.rating ? Icons.star : AppIcons.star,
                        size: 14,
                        color: AppColors.rating,
                      ),
                  ],
                ),
              ),
            ),
            const Icon(
              Icons.format_quote_rounded,
              size: 26,
              color: AppColors.primary,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          '“${story.review}”',
          style: AppTypography.display.copyWith(fontSize: 17, height: 1.6),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.blush,
              child: Text(
                story.customerName.trim().isEmpty
                    ? 'M'
                    : story.customerName.trim().characters.first.toUpperCase(),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    story.customerName,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.heading,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    [
                      if (story.location != null) story.location!,
                      if (story.weddingDate.length >= 4)
                        story.weddingDate.substring(0, 4),
                    ].join(' · '),
                    style: const TextStyle(
                      fontSize: 11,
                      height: 1.5,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class HomeOfferCard extends StatelessWidget {
  const HomeOfferCard({super.key, required this.offer});
  final PublicOffer offer;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 17.5),
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24.5),
      decoration: BoxDecoration(
        color: const Color(0xFFF3E9DE),
        border: Border.all(color: const Color(0xFFE0CFC0)),
        borderRadius: AppRadius.photo,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StatusBadge(
            label: offer.discountType == 'Percentage'
                ? '${offer.discountValue}% OFF'
                : 'SPECIAL OFFER',
          ),
          const SizedBox(height: 14),
          Text(offer.name, style: AppTypography.display.copyWith(fontSize: 24)),
          if (offer.description != null) Text(offer.description!),
          const SizedBox(height: 14),
          Text(
            'Offer ends ${offer.endDate}',
            style: const TextStyle(fontSize: 10, color: Color(0xFF887164)),
          ),
        ],
      ),
    ),
  );
}

class HomeCallToAction extends StatelessWidget {
  const HomeCallToAction({
    super.key,
    required this.onVendors,
    required this.onVenue,
    required this.onRegisterVendor,
  });
  final VoidCallback onVendors, onVenue, onRegisterVendor;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.primary, AppColors.cta],
          ),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(AppIcons.flower, size: 27, color: AppColors.ctaAccent),
            const SizedBox(height: 18),
            const Text(
              'A BEAUTIFUL BEGINNING AWAITS',
              style: TextStyle(
                fontSize: 8.5,
                height: 1.5,
                letterSpacing: 1.4,
                fontWeight: FontWeight.w600,
                color: AppColors.ctaAccent,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Your next chapter\nstarts here.',
              style: AppTypography.display.copyWith(
                fontSize: 30,
                height: 1.2,
                color: AppColors.ctaText,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Find the people and places that make your celebration unmistakably yours.',
              style: TextStyle(
                fontSize: 13,
                height: 1.7,
                color: AppColors.ctaText,
              ),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: onVendors,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.ctaText,
                  foregroundColor: AppColors.cta,
                  minimumSize: const Size(44, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 10,
                  children: [
                    Text(
                      'Explore vendors',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Icon(AppIcons.arrow, size: 16),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: onVenue,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.ctaText,
                  side: const BorderSide(color: AppColors.ctaAccent),
                  minimumSize: const Size(44, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text('Find a venue'),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 18),
      const Text(
        'Are you a wedding professional?',
        style: TextStyle(fontSize: 12, color: AppColors.muted),
      ),
      TextButton(
        onPressed: onRegisterVendor,
        child: const Text(
          'Grow with MarryNest ↗',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
    ],
  );
}
