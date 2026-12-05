import 'package:flutter/material.dart';
import '../../models/models.dart';
import '../../services/api_client.dart';
import '../../services/app_state.dart';
import '../../theme/date2_theme.dart';
import '../../widgets/date2_components.dart';
import '../../widgets/date2_photo_grid.dart';
import '../discovery/profile_detail_screen.dart';

class EditProfileScreen extends StatefulWidget {
  final AppState appState;

  const EditProfileScreen({super.key, required this.appState});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _cityCtrl;
  late final TextEditingController _bioCtrl;
  late final TextEditingController _promptCtrl;
  late List<String> _photos;
  late Set<String> _interests;
  bool _saving = false;
  String? _error;

  static const _allInterests = [
    'Film photos',
    'Good coffee',
    'Live music',
    'Museums',
    'Books',
    'Indie films',
    'Cooking',
    'Food markets',
    'Long walks',
    'Hiking',
    'Weekend trips',
  ];

  @override
  void initState() {
    super.initState();
    final u = widget.appState.currentUser!;
    _nameCtrl = TextEditingController(text: u.firstName);
    _cityCtrl = TextEditingController(text: u.city);
    _bioCtrl = TextEditingController(text: u.bio);
    _promptCtrl = TextEditingController(text: u.promptAnswer);
    _photos = List<String>.from(u.photos);
    _interests = Set<String>.from(u.interests);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _cityCtrl.dispose();
    _bioCtrl.dispose();
    _promptCtrl.dispose();
    super.dispose();
  }

  Date2User _buildUpdatedLocalUser() {
    final u = widget.appState.currentUser!;
    return Date2User(
      id: u.id,
      username: u.username,
      firstName: _nameCtrl.text.trim(),
      age: u.age,
      city: _cityCtrl.text.trim(),
      pronouns: u.pronouns,
      bio: _bioCtrl.text.trim(),
      genderIdentity: u.genderIdentity,
      sex: u.sex,
      discoveryPreferences: u.discoveryPreferences,
      orientation: u.orientation,
      showOrientation: u.showOrientation,
      lookingFor: u.lookingFor,
      promptQuestion: u.promptQuestion,
      promptAnswer: _promptCtrl.text.trim(),
      interests: _interests.toList(),
      photos: _photos,
      kycStatus: u.kycStatus,
      distanceMiles: u.distanceMiles,
      email: u.email,
      dateOfBirth: u.dateOfBirth,
      onboardingStep: u.onboardingStep,
      onboardingComplete: u.onboardingComplete,
      emailVerified: u.emailVerified,
      profileVisible: u.profileVisible,
      notifyMatches: u.notifyMatches,
      notifyMessages: u.notifyMessages,
      filterMinAge: u.filterMinAge,
      filterMaxAge: u.filterMaxAge,
      filterMaxDistance: u.filterMaxDistance,
      filterInterests: u.filterInterests,
      subscriptionStatus: u.subscriptionStatus,
      subscriptionPlan: u.subscriptionPlan,
      subscriptionExpiresAt: u.subscriptionExpiresAt,
      hasActiveSubscription: u.hasActiveSubscription,
    );
  }

  Future<void> _save() async {
    if (_photos.isEmpty) {
      setState(() => _error = 'Please keep at least 1 photo on your profile.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });

    if (widget.appState.currentUser?.id == 'preview-user' || widget.appState.api.token == null) {
      widget.appState.updateUser(_buildUpdatedLocalUser());
      if (mounted) {
        setState(() => _saving = false);
        Navigator.pop(context);
      }
      return;
    }

    try {
      final res = await widget.appState.api.put('/api/profile', {
        'firstName': _nameCtrl.text.trim(),
        'city': _cityCtrl.text.trim(),
        'photos': _photos,
        'interests': _interests.toList(),
        'promptAnswer': _promptCtrl.text.trim(),
      });
      final user = Date2User.fromJson(res['user'] as Map<String, dynamic>);
      widget.appState.updateUser(user);
      if (mounted) Navigator.pop(context);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Date2TopBar(
              leading: Date2IconButton(
                icon: Icons.arrow_back_rounded,
                onTap: () => Navigator.pop(context),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: Date2Spacing.s24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('YOUR SPACE', style: Date2Type.eyebrow()),
                    const SizedBox(height: Date2Spacing.s4),
                    Text('Edit profile', style: Date2Type.title()),
                    const SizedBox(height: Date2Spacing.s4),
                    Text(
                      'Give people a better sense of who you are.',
                      style: Date2Type.body(Date2Colors.muted),
                    ),
                    const SizedBox(height: Date2Spacing.s16),
                    if (_error != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(Date2Spacing.s12),
                        decoration: BoxDecoration(
                          color: Date2Colors.dangerSoft,
                          borderRadius: BorderRadius.circular(Date2Radius.r12),
                        ),
                        child: Text(_error!, style: Date2Type.small(Date2Colors.danger)),
                      ),
                      const SizedBox(height: Date2Spacing.s12),
                    ],
                    Date2PhotoGrid(
                      appState: widget.appState,
                      photos: _photos,
                      onChanged: (next) => setState(() => _photos = next),
                    ),
                    const SizedBox(height: Date2Spacing.s16),
                    Date2TextField(label: 'First name', hint: 'Alex', controller: _nameCtrl),
                    const SizedBox(height: Date2Spacing.s16),
                    Date2TextField(label: 'Location', hint: 'Brooklyn, NY', controller: _cityCtrl),
                    const SizedBox(height: Date2Spacing.s16),
                    Date2TextField(
                      label: 'About Me',
                      hint: 'A short bio in your own voice…',
                      controller: _bioCtrl,
                      maxLines: 3,
                      maxLength: 280,
                    ),
                    const SizedBox(height: Date2Spacing.s16),
                    Text('Interests', style: Date2Type.label()),
                    const SizedBox(height: Date2Spacing.s8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _allInterests.map((tag) {
                        final selected = _interests.contains(tag);
                        return Date2Chip(
                          label: tag,
                          selected: selected,
                          onTap: () {
                            setState(() {
                              if (selected) {
                                _interests.remove(tag);
                              } else if (_interests.length < 5) {
                                _interests.add(tag);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: Date2Spacing.s16),
                    Date2TextField(
                      label: widget.appState.currentUser?.promptQuestion ?? 'A perfect Sunday',
                      hint: 'Coffee, a long walk, and nowhere to be.',
                      controller: _promptCtrl,
                      maxLines: 3,
                      maxLength: 150,
                    ),
                    const SizedBox(height: Date2Spacing.s24),
                    Date2Button(
                      label: 'Preview My Profile',
                      variant: Date2ButtonVariant.secondary,
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ProfileDetailScreen(
                              appState: widget.appState,
                              profile: _buildUpdatedLocalUser(),
                              isPreview: true,
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: Date2Spacing.s12),
                    Date2Button(
                      label: 'Save changes',
                      loading: _saving,
                      onPressed: _save,
                    ),
                    const SizedBox(height: Date2Spacing.s24),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
