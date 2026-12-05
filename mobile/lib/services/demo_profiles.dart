import '../models/models.dart';

class DemoProfiles {
  static const Set<String> existingMatchIds = {
    'user-maya',
    'user-jordan',
    'user-samira',
    'user-nico',
  };

  static const Set<String> mutualLikeBackIds = {
    'user-elena',
    'user-marcus',
  };

  static const List<Date2User> exploreProfiles = [
    Date2User(
      id: 'user-maya',
      username: 'maya_film',
      firstName: 'Maya',
      age: 27,
      city: 'Brooklyn, NY',
      pronouns: 'She/Her',
      bio: '35mm film shooter, neighborhood espresso regular, and always down for an indie matinee on Sunday afternoon.',
      lookingFor: ['Dating', 'Long-term relationship'],
      promptQuestion: 'A perfect Sunday',
      promptAnswer: 'A long walk with my film camera, then a matinee at the little cinema.',
      interests: ['Film photos', 'Good coffee', 'Indie films', 'Museums'],
      photos: [
        'https://images.unsplash.com/photo-1524504388940-b1c1722653e1?auto=format&fit=crop&w=800&q=80',
        'https://images.unsplash.com/photo-1517841905240-472988babdf9?auto=format&fit=crop&w=800&q=80',
        'https://images.unsplash.com/photo-1529626455594-4ff0802cfb7e?auto=format&fit=crop&w=800&q=80',
      ],
      kycStatus: 'verified',
      distanceMiles: 2,
    ),
    Date2User(
      id: 'user-jordan',
      username: 'jordan_vinyl',
      firstName: 'Jordan',
      age: 28,
      city: 'Brooklyn, NY',
      pronouns: 'He/Him',
      bio: 'Sound designer by day, crate digger by night. Ask me about the best late-night ramen spot in Williamsburg.',
      lookingFor: ['Dating', 'Casual dating'],
      promptQuestion: 'Something I could talk about for hours',
      promptAnswer: '70s soul pressings, analog synths, and why small-room live shows beat arenas every time.',
      interests: ['Live music', 'Good coffee', 'Cooking', 'Vinyl records'],
      photos: [
        'https://images.unsplash.com/photo-1506794778202-cad84cf45f1d?auto=format&fit=crop&w=800&q=80',
        'https://images.unsplash.com/photo-1519085360753-af0119f7cbe7?auto=format&fit=crop&w=800&q=80',
      ],
      kycStatus: 'verified',
      distanceMiles: 4,
    ),
    Date2User(
      id: 'user-samira',
      username: 'samira_sketches',
      firstName: 'Samira',
      age: 26,
      city: 'Manhattan, NY',
      pronouns: 'She/Her',
      bio: 'Architect who spends weekends hunting for sourdough pastries, street markets, and quiet park benches.',
      lookingFor: ['Long-term relationship'],
      promptQuestion: 'A perfect Sunday',
      promptAnswer: 'Smorgasburg market tasting, iced matcha, and sketching in the park.',
      interests: ['Food markets', 'Good coffee', 'Museums', 'Sketching'],
      photos: [
        'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=800&q=80',
        'https://images.unsplash.com/photo-1517365830460-955ce3ccd263?auto=format&fit=crop&w=800&q=80',
      ],
      kycStatus: 'verified',
      distanceMiles: 5,
    ),
    Date2User(
      id: 'user-nico',
      username: 'nico_trails',
      firstName: 'Nico',
      age: 29,
      city: 'Queens, NY',
      pronouns: 'He/They',
      bio: 'Early-morning trail runner and weekend road-tripper. Always planning the next mountain escape.',
      lookingFor: ['Dating', 'Platonic friendship'],
      promptQuestion: 'Where you’ll find me on weekends',
      promptAnswer: 'Upstate trail hikes at 7am followed by a giant sourdough bagel.',
      interests: ['Hiking', 'Long walks', 'Weekend trips', 'Running'],
      photos: [
        'https://images.unsplash.com/photo-1539571696357-5a69c17a67c6?auto=format&fit=crop&w=800&q=80',
        'https://images.unsplash.com/photo-1488161628813-04466f872be2?auto=format&fit=crop&w=800&q=80',
      ],
      kycStatus: 'verified',
      distanceMiles: 8,
    ),
    Date2User(
      id: 'user-elena',
      username: 'elena_clay',
      firstName: 'Elena',
      age: 26,
      city: 'Brooklyn, NY',
      pronouns: 'She/Her',
      bio: 'Ceramicist in Greenpoint. Making lopsided mugs and looking for someone to share golden hour on the pier.',
      lookingFor: ['Dating', 'Long-term relationship'],
      promptQuestion: 'A perfect Sunday',
      promptAnswer: 'Pottery studio in Greenpoint, then golden hour on the pier.',
      interests: ['Museums', 'Books', 'Indie films', 'Pottery'],
      photos: [
        'https://images.unsplash.com/photo-1494790108377-be9c29b29330?auto=format&fit=crop&w=800&q=80',
        'https://images.unsplash.com/photo-1524504388940-b1c1722653e1?auto=format&fit=crop&w=800&q=80',
      ],
      kycStatus: 'verified',
      distanceMiles: 3,
    ),
    Date2User(
      id: 'user-marcus',
      username: 'marcus_pasta',
      firstName: 'Marcus',
      age: 30,
      city: 'Brooklyn, NY',
      pronouns: 'He/Him',
      bio: 'Home chef obsessed with handmade pasta and neighborhood jazz bars.',
      lookingFor: ['Dating'],
      promptQuestion: 'Something I could talk about for hours',
      promptAnswer: 'Making fresh pasta from scratch without a recipe and pairing it with natural wine.',
      interests: ['Cooking', 'Live music', 'Food markets'],
      photos: [
        'https://images.unsplash.com/photo-1504257432389-52343af06ae3?auto=format&fit=crop&w=800&q=80',
        'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=800&q=80',
      ],
      kycStatus: 'verified',
      distanceMiles: 6,
    ),
  ];

  static Map<String, String> extraPromptsFor(String userId) {
    switch (userId) {
      case 'user-maya':
        return {
          'Something I could talk about for hours': 'Kodak Portra 400 vs Cinestill 800T and the best midnight diners.',
          'Green flag I look for': 'Someone who actually puts their phone away at dinner.',
        };
      case 'user-elena':
        return {
          'Something I could talk about for hours': 'Glaze chemistry, brutalist architecture, and cozy rainy-day films.',
          'Green flag I look for': 'Kindness to baristas and curiosity about what people make.',
        };
      default:
        return {
          'Something I could talk about for hours': 'Hidden neighborhood cafes, good playlists, and spontaneous weekend trips.',
          'Green flag I look for': 'Warm humor and making plans that actually happen.',
        };
    }
  }
}
