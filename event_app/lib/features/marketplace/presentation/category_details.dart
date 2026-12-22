import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Display metadata from frontend/src/components/layout/services.js.
/// Category records and identifiers still come from the marketplace API.
typedef CategoryDetails = ({String group, String subtitle, IconData icon});

const categoryGroups = [
  'Venue & Event',
  'Food & Entertainment',
  'Wedding Essentials',
  'Additional Services',
];

CategoryDetails categoryDetails(String name, String? description) {
  final (group, subtitle, icon) = switch (name) {
    'Venue & Location' => (
      0,
      'Beautiful settings for your story',
      LucideIcons.mapPin,
    ),
    'Tent & Infrastructure' => (
      0,
      'Space for every celebration',
      LucideIcons.tent,
    ),
    'Decoration' => (0, 'Details that make it yours', LucideIcons.flower2),
    'Lighting' => (0, 'Set the mood, beautifully', LucideIcons.lamp),
    'Catering & Food' => (
      1,
      'Menus made for memorable moments',
      LucideIcons.utensils,
    ),
    'DJ & Entertainment' => (
      1,
      'Keep the celebration alive',
      LucideIcons.music2,
    ),
    'Traditional Wedding Services' => (
      1,
      'Celebrate your traditions',
      LucideIcons.sparkles,
    ),
    'Photography & Videography' => (
      2,
      'Your forever, frame by frame',
      LucideIcons.camera,
    ),
    'Makeup & Beauty' => (
      2,
      'Feel like your most beautiful self',
      LucideIcons.brush,
    ),
    'Mehndi' => (2, 'A little colour, a lot of meaning', LucideIcons.hand),
    'Wedding Clothing' => (2, 'Find your celebration style', LucideIcons.shirt),
    'Jewellery & Accessories' => (
      2,
      'The perfect finishing touches',
      LucideIcons.gem,
    ),
    'Transportation' => (3, 'Arrive in celebration', LucideIcons.car),
    'Religious & Ceremony Services' => (
      3,
      'Meaning in every ritual',
      LucideIcons.flame,
    ),
    'Flowers & Florist' => (
      3,
      'Fresh blooms, lasting impressions',
      LucideIcons.flower,
    ),
    'Event Support' => (
      3,
      'Helping everything come together',
      LucideIcons.users,
    ),
    'Technology' => (
      3,
      'Thoughtfully connected celebrations',
      LucideIcons.monitor,
    ),
    _ => (
      3,
      description?.trim().isNotEmpty == true
          ? description!
          : 'Discover the details that make your day yours',
      LucideIcons.sparkles,
    ),
  };
  return (group: categoryGroups[group], subtitle: subtitle, icon: icon);
}
