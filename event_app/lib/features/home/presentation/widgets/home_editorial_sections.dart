import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../design_system/components/ui_components.dart';
import '../../../marketplace/marketplace.dart';
import '../../../marketplace/marketplace_ui.dart';

/// Copy and layout follow the named React home components, not new promotions.
class WebsiteSectionHeading extends StatelessWidget {
  const WebsiteSectionHeading({
    super.key,
    required this.eyebrow,
    required this.title,
    this.emphasis,
    this.description,
    this.centered = false,
  });
  final String eyebrow, title;
  final String? emphasis, description;
  final bool centered;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 28),
    child: Column(
      crossAxisAlignment: centered
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Text(
          eyebrow,
          textAlign: centered ? TextAlign.center : TextAlign.start,
          style: const TextStyle(
            fontSize: 9,
            letterSpacing: 2,
            fontWeight: FontWeight.w600,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 14),
        Text.rich(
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
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        if (description != null) ...[
          const SizedBox(height: 10.5),
          Text(
            description!,
            textAlign: centered ? TextAlign.center : TextAlign.start,
          ),
        ],
      ],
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
      'Discover your favourites',
      'Find venues and wedding professionals that feel right for your celebration.',
      AppIcons.search,
    ),
    (
      'Compare the details',
      'Explore services, starting prices, reviews and packages, all in one place.',
      AppIcons.layers,
    ),
    (
      'Make a plan together',
      'Discuss your dates and requirements with your vendor. Booking tools are coming soon.',
      AppIcons.calendar,
    ),
    (
      'Enjoy every moment',
      'Bring your people together and make memories that stay with you.',
      AppIcons.heart,
    ),
  ];
  @override
  Widget build(BuildContext context) => Container(
    color: AppColors.sectionTint,
    padding: AppSpace.home(MediaQuery.sizeOf(context).width),
    child: Column(
      children: [
        const WebsiteSectionHeading(
          eyebrow: 'LESS OVERWHELM. MORE BUTTERFLIES.',
          title: 'A beautiful day.\n',
          emphasis: 'A simpler way to get there.',
          centered: true,
          description: 'One thoughtful step at a time, from your first idea to the celebration you imagine.',
        ),
        for (var i = 0; i < steps.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(21),
              decoration: BoxDecoration(
                color: AppColors.warmSurface.withValues(alpha: .8),
                border: Border.all(color: Colors.white.withValues(alpha: .8)),
                borderRadius: AppRadius.photo,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      CircleAvatar(
                        radius: 21,
                        backgroundColor: AppColors.blush,
                        child: Icon(
                          steps[i].$3,
                          size: 21,
                          color: AppColors.primary,
                        ),
                      ),
                      Text(
                        '0${i + 1}',
                        style: AppTypography.display.copyWith(
                          fontSize: 26.25,
                          fontStyle: FontStyle.italic,
                          color: const Color(0xFFCFB6A5),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24.5),
                  Text(
                    steps[i].$1,
                    style: AppTypography.display.copyWith(fontSize: 20),
                  ),
                  const SizedBox(height: 10.5),
                  Text(steps[i].$2),
                ],
              ),
            ),
          ),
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
      'Explore approved professionals and the reviews on their listings.',
      AppIcons.shield,
    ),
    (
      'A clearer picture of the price',
      'Compare listed starting prices, then ask your vendor exactly what’s included.',
      AppIcons.money,
    ),
    (
      'Every detail, brought together',
      'From the venue to the finishing touches, discover your team in one marketplace.',
      AppIcons.flower,
    ),
    (
      'A little help along the way',
      'Have a question? Send our team an inquiry when you need a helping hand.',
      AppIcons.headset,
    ),
  ];
  @override
  Widget build(BuildContext context) => Padding(
    padding: AppSpace.home(MediaQuery.sizeOf(context).width),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: AppRadius.auth,
          child: AspectRatio(
            aspectRatio: 1.05,
            child: MarketplaceNetworkImage(
              url: image,
              cloudinaryOnly: true,
              label: 'Wedding decoration',
            ),
          ),
        ),
        const SizedBox(height: 35),
        const WebsiteSectionHeading(
          eyebrow: 'THE MARRYNEST DIFFERENCE',
          title: 'More joy in the journey.\n',
          emphasis: 'More you in every detail.',
          description: 'Because planning your wedding should feel as special as the day itself. Make considered choices, with a little more clarity and a little less stress.',
        ),
        for (final benefit in benefits)
          Padding(
            padding: const EdgeInsets.only(bottom: 17.5),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 35,
                  height: 35,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5EEE7),
                    border: Border.all(color: const Color(0xFFE5D8CF)),
                    borderRadius: AppRadius.card,
                  ),
                  child: Icon(
                    benefit.$3,
                    size: 20,
                    color: const Color(0xFF956555),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        benefit.$1,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.homeText,
                        ),
                      ),
                      const SizedBox(height: 3.5),
                      Text(benefit.$2),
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
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 17.5),
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 17.5, vertical: 24.5),
      decoration: BoxDecoration(
        color: AppColors.warmSurface,
        borderRadius: const BorderRadius.all(Radius.circular(24)),
        border: Border.all(color: Colors.white.withValues(alpha: .8)),
      ),
      child: Column(
        children: [
          Semantics(
            label: '${story.rating} out of 5 stars',
            excludeSemantics: true,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < 5; i++) ...[
                  if (i > 0) const SizedBox(width: 3.5),
                  Icon(
                    i < story.rating ? Icons.star : AppIcons.star,
                    size: 14,
                    color: const Color(0xFFB68A47),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 21),
          Text(
            '“${story.review}”',
            textAlign: TextAlign.center,
            style: AppTypography.display.copyWith(
              fontSize: 17.5,
              fontStyle: FontStyle.italic,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 21),
          Text(
            story.customerName,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
          ),
          Text(
            [
              if (story.location != null) 'Celebrated in ${story.location}',
              if (story.weddingDate.length >= 4)
                story.weddingDate.substring(0, 4),
            ].join(' · '),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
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
    this.image,
  });
  final VoidCallback onVendors, onVenue, onRegisterVendor;
  final String? image;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(24)),
        child: Column(
          children: [
            Container(
              color: AppColors.cta,
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: 24.5,
                vertical: 35,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'A BEAUTIFUL BEGINNING AWAITS',
                    style: TextStyle(
                      fontSize: 9,
                      letterSpacing: 2,
                      color: Color(0xFFE3BFAC),
                    ),
                  ),
                  const SizedBox(height: 17.5),
                  Text.rich(
                    TextSpan(
                      children: [
                        const TextSpan(text: 'Let’s make your\nforever '),
                        TextSpan(
                          text: 'begin beautifully.',
                          style: AppTypography.display.copyWith(
                            color: AppColors.ctaAccent,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ),
                    style: AppTypography.display.copyWith(
                      fontSize: 29,
                      color: AppColors.ctaText,
                    ),
                  ),
                  const SizedBox(height: 17.5),
                  const Text(
                    'Find the people, the place and the little details that make your celebration unmistakably yours.',
                    style: TextStyle(color: Color(0xFFECD7D5)),
                  ),
                  const SizedBox(height: 28),
                  FilledButton(
                    onPressed: onVendors,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.ctaText,
                      foregroundColor: AppColors.cta,
                      shape: const StadiumBorder(),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('Explore vendors'),
                        SizedBox(width: 17.5),
                        Icon(AppIcons.arrow, size: 16),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10.5),
                  OutlinedButton(
                    onPressed: onVenue,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.ctaText,
                      side: const BorderSide(color: Color(0xFFC99B9D)),
                      shape: const StadiumBorder(),
                    ),
                    child: const Text('Find a venue'),
                  ),
                ],
              ),
            ),
            Stack(
              alignment: Alignment.bottomLeft,
              children: [
                SizedBox(
                  height: 224,
                  width: double.infinity,
                  child: MarketplaceNetworkImage(
                    url: image,
                    cloudinaryOnly: true,
                    label: 'Wedding venue',
                  ),
                ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          AppColors.stoneInk.withValues(alpha: .6),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(24.5),
                  child: Text(
                    'For the moments\nyou’ll remember forever.',
                    style: AppTypography.display.copyWith(
                      color: Colors.white,
                      fontSize: 21,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 21),
      const Text(
        'Are you a wedding professional?',
        style: TextStyle(fontSize: 11),
      ),
      TextButton(
        onPressed: onRegisterVendor,
        child: const Text('Grow with MarryNest ↗'),
      ),
    ],
  );
}
