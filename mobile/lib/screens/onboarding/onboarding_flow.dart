import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/models.dart';
import '../../services/api_client.dart';
import '../../services/app_state.dart';
import '../../theme/date2_theme.dart';
import '../../widgets/date2_components.dart';
import '../../widgets/date2_photo_grid.dart';

class OnboardingFlow extends StatefulWidget {
  final AppState appState;
  final VoidCallback? onSkip;

  const OnboardingFlow({super.key, required this.appState, this.onSkip});

  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends State<OnboardingFlow> {
  int _step = 0; // 0..5 -> Step 1..6 of 6
  bool _returnToReview = false;
  bool _showWelcomeSuccess = false;
  bool _saving = false;
  bool _uploadingPhoto = false;
  String? _error;

  late final TextEditingController _nameCtrl;
  late final TextEditingController _bioCtrl;
  late final TextEditingController _customPronounCtrl;

  DateTime _dob = DateTime(1998, 11, 14);
  String _city = 'Brooklyn, NY';
  List<String> _photos = [];

  String _genderIdentity = '';
  String _sex = '';
  Set<String> _discoveryPrefs = {};
  bool _profileVisible = true;

  String _pronounChoice = '';
  String _orientation = '';
  bool _showOrientation = true;

  Set<String> _lookingFor = {};
  Set<String> _selectedInterests = {};

  final _picker = ImagePicker();

  static const _avatarOptions = [
    'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=600&q=80',
    'https://images.unsplash.com/photo-1524504388940-b1c1722653e1?auto=format&fit=crop&w=600&q=80',
    'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=600&q=80',
    'https://images.unsplash.com/photo-1506794778202-cad84cf45f1d?auto=format&fit=crop&w=600&q=80',
  ];

  static const _genderOptions = ['Woman', 'Man', 'Non-binary', 'Transgender', 'Genderfluid'];
  static const _sexOptions = ['Male', 'Female', 'Trans', 'Others'];
  static const _discoveryOptions = ['Male', 'Female', 'Trans', 'Others'];
  static const _pronounOptions = ['She/Her', 'He/Him', 'They/Them', 'Custom pronouns'];
  static const _orientationOptions = ['Straight', 'Gay', 'Lesbian', 'Bisexual', 'Pansexual'];

  static const _lookingForOptions = [
    (Icons.favorite_outline_rounded, 'Dating', 'Meet new people and see where it clicks'),
    (Icons.handshake_outlined, 'Long-term relationship', 'Something steady and intentional'),
    (Icons.bolt_rounded, 'Casual dating', 'Keep things light, fun, and spontaneous'),
    (Icons.people_outline_rounded, 'Platonic friendship', 'Find real friends and shared hobbies'),
  ];

  static const _interestCategories = {
    'Food & Cafes': ['Good coffee', 'Food markets', 'Cooking', 'Brunch spots'],
    'Music': ['Live music', 'Vinyl records', 'Indie rock', 'Concerts'],
    'Movies': ['Indie films', 'Sci-fi', 'Cinema matinees', 'Documentaries'],
    'Gaming': ['Co-op games', 'Board games', 'Retro gaming', 'RPGs'],
    'Travel': ['Weekend trips', 'Road trips', 'City hopping', 'Solo travel'],
    'Outdoors': ['Long walks', 'Hiking', 'Parks', 'Cycling'],
    'Sports': ['Running', 'Tennis', 'Climbing', 'Yoga'],
    'Art': ['Museums', 'Film photos', 'Sketching', 'Pottery'],
  };

  @override
  void initState() {
    super.initState();
    final u = widget.appState.currentUser;
    _nameCtrl = TextEditingController(text: u?.firstName ?? '');
    _bioCtrl = TextEditingController(text: u?.bio ?? '');
    _city = (u?.city.isNotEmpty ?? false) ? u!.city : 'Brooklyn, NY';
    _photos = List<String>.from(u?.photos ?? const []);
    _genderIdentity = u?.genderIdentity ?? '';
    _sex = u?.sex ?? '';
    _discoveryPrefs = Set<String>.from(u?.discoveryPreferences ?? const []);
    _profileVisible = u?.profileVisible ?? true;

    final savedPronoun = u?.pronouns ?? '';
    if (savedPronoun.isEmpty) {
      _pronounChoice = '';
      _customPronounCtrl = TextEditingController();
    } else if (_pronounOptions.contains(savedPronoun)) {
      _pronounChoice = savedPronoun;
      _customPronounCtrl = TextEditingController();
    } else {
      _pronounChoice = 'Custom pronouns';
      _customPronounCtrl = TextEditingController(text: savedPronoun);
    }

    _orientation = u?.orientation ?? '';
    _showOrientation = u?.showOrientation ?? true;
    _lookingFor = Set<String>.from(u?.lookingFor ?? const []);
    _selectedInterests = Set<String>.from(u?.interests ?? const []);

    if (u?.dateOfBirth != null && u!.dateOfBirth!.isNotEmpty) {
      final parsed = DateTime.tryParse(u.dateOfBirth!);
      if (parsed != null) _dob = parsed;
    }

    _step = ((u?.onboardingStep ?? 1) - 1).clamp(0, 5);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _bioCtrl.dispose();
    _customPronounCtrl.dispose();
    super.dispose();
  }

  int get _calculatedAge {
    final now = DateTime.now();
    int age = now.year - _dob.year;
    if (now.month < _dob.month || (now.month == _dob.month && now.day < _dob.day)) {
      age--;
    }
    return age;
  }

  String get _effectivePronouns {
    if (_pronounChoice == 'Custom pronouns') {
      return _customPronounCtrl.text.trim();
    }
    return _pronounChoice;
  }

  double get _completionFraction {
    int done = 0;
    if (_nameCtrl.text.trim().isNotEmpty && _photos.isNotEmpty && _calculatedAge >= 18) done++;
    if (_genderIdentity.isNotEmpty) done++;
    if (_effectivePronouns.isNotEmpty) done++;
    if (_orientation.isNotEmpty) done++;
    if (_lookingFor.isNotEmpty && _selectedInterests.length >= 3) done++;
    return (done / 5).clamp(0.0, 1.0);
  }

  Future<void> _pickImage(ImageSource source) async {
    Navigator.pop(context);
    final file = await _picker.pickImage(source: source, imageQuality: 85);
    if (file == null) return;
    setState(() {
      _uploadingPhoto = true;
      _error = null;
    });
    try {
      final url = await widget.appState.api.uploadPhoto(file);
      setState(() {
        if (_photos.isEmpty) {
          _photos = [url];
        } else {
          _photos[0] = url;
        }
      });
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  void _openPhotoSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Date2Colors.canvas,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Date2Radius.r24)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(Date2Spacing.s24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Profile photo', style: Date2Type.heading()),
              const SizedBox(height: Date2Spacing.s12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.photo_library_outlined),
                title: Text('Choose from Gallery', style: Date2Type.label()),
                onTap: () => _pickImage(ImageSource.gallery),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.camera_alt_outlined),
                title: Text('Take a Photo', style: Date2Type.label()),
                onTap: () => _pickImage(ImageSource.camera),
              ),
              const SizedBox(height: Date2Spacing.s12),
              Text('Or pick an avatar', style: Date2Type.small()),
              const SizedBox(height: Date2Spacing.s8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: _avatarOptions.map((url) {
                  final selected = _photos.isNotEmpty && _photos.first == url;
                  return GestureDetector(
                    onTap: () {
                      setState(() => _photos = [url]);
                      Navigator.pop(context);
                    },
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: selected ? Date2Colors.ink : Date2Colors.border,
                          width: selected ? 3 : 1,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Date2NetworkImage(url: url, baseUrl: widget.appState.api.baseUrl),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _saveDraft(int nextStep) async {
    try {
      final res = await widget.appState.api.put('/api/profile/onboarding-draft', {
        'onboardingStep': nextStep + 1,
        'firstName': _nameCtrl.text.trim(),
        'dateOfBirth': _dob.toIso8601String().split('T').first,
        'city': _city,
        'bio': _bioCtrl.text.trim(),
        'photos': _photos,
        'genderIdentity': _genderIdentity,
        'sex': _sex,
        'discoveryPreferences': _discoveryPrefs.toList(),
        'profileVisible': _profileVisible,
        'pronouns': _effectivePronouns,
        'orientation': _orientation,
        'showOrientation': _showOrientation,
        'lookingFor': _lookingFor.toList(),
        'interests': _selectedInterests.toList(),
      });
      widget.appState.updateUser(Date2User.fromJson(res['user'] as Map<String, dynamic>));
    } catch (_) {}
  }

  bool _validateStep(int s) {
    setState(() => _error = null);
    if (s == 0) {
      if (_nameCtrl.text.trim().isEmpty) {
        setState(() => _error = 'Please enter your first name.');
        return false;
      }
      if (_calculatedAge < 18) {
        setState(() => _error = 'You must be at least 18 years old.');
        return false;
      }
      if (_photos.isEmpty) {
        setState(() => _error = 'Add a profile photo or pick an avatar.');
        return false;
      }
    } else if (s == 1) {
      if (_genderIdentity.isEmpty) {
        setState(() => _error = 'Select how you identify.');
        return false;
      }
    } else if (s == 2) {
      if (_effectivePronouns.isEmpty) {
        setState(() => _error = 'Select or enter your pronouns.');
        return false;
      }
    } else if (s == 3) {
      if (_orientation.isEmpty) {
        setState(() => _error = 'Select your orientation.');
        return false;
      }
    } else if (s == 4) {
      if (_lookingFor.isEmpty) {
        setState(() => _error = 'Select at least one intention.');
        return false;
      }
      if (_selectedInterests.length < 3) {
        setState(() => _error = 'Select at least 3 interests.');
        return false;
      }
    }
    return true;
  }

  Future<void> _continue() async {
    if (!_validateStep(_step)) return;
    final next = _returnToReview ? 5 : (_step + 1).clamp(0, 5);
    _returnToReview = false;
    setState(() => _step = next);
    await _saveDraft(next);
  }

  Future<void> _completeProfile() async {
    if (_saving) return;
    for (int i = 0; i < 5; i++) {
      if (!_validateStep(i)) {
        setState(() => _step = i);
        return;
      }
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final res = await widget.appState.api.put('/api/profile/onboarding', {
        'firstName': _nameCtrl.text.trim(),
        'dateOfBirth': _dob.toIso8601String().split('T').first,
        'city': _city,
        'bio': _bioCtrl.text.trim(),
        'photos': _photos,
        'genderIdentity': _genderIdentity,
        'sex': _sex,
        'discoveryPreferences': _discoveryPrefs.toList(),
        'profileVisible': _profileVisible,
        'pronouns': _effectivePronouns,
        'orientation': _orientation,
        'showOrientation': _showOrientation,
        'lookingFor': _lookingFor.toList(),
        'interests': _selectedInterests.toList(),
        'promptQuestion': 'A perfect Sunday',
        'promptAnswer': _bioCtrl.text.trim().isNotEmpty
            ? _bioCtrl.text.trim()
            : 'Coffee, a long walk, and nowhere to be.',
      });
      final updated = Date2User.fromJson(res['user'] as Map<String, dynamic>);
      if (mounted) {
        setState(() {
          _showWelcomeSuccess = true;
        });
      }
      // Delay committing onboardingComplete to AppState until user taps "Begin Discovering Connections"
      _pendingCompletedUser = updated;
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'Could not save profile. Your answers are preserved — tap to retry.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Date2User? _pendingCompletedUser;

  Future<void> _resetOnboarding() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Reset Onboarding?'),
        content: const Text('This will clear your saved profile setup answers and start from Step 1.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reset', style: TextStyle(color: Date2Colors.danger)),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      final res = await widget.appState.api.post('/api/profile/onboarding-reset');
      widget.appState.updateUser(Date2User.fromJson(res['user'] as Map<String, dynamic>));
      if (mounted) {
        setState(() {
          _showWelcomeSuccess = false;
          _step = 0;
          _genderIdentity = '';
          _sex = '';
          _discoveryPrefs.clear();
          _pronounChoice = '';
          _customPronounCtrl.clear();
          _orientation = '';
          _lookingFor.clear();
          _selectedInterests.clear();
          _photos.clear();
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    if (_showWelcomeSuccess) {
      return _buildSuccessWelcome();
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Date2TopBar(
              leading: _step > 0
                  ? Date2IconButton(
                      icon: Icons.arrow_back_rounded,
                      onTap: () => setState(() => _step = _returnToReview ? 5 : _step - 1),
                    )
                  : null,
              trailing: widget.onSkip != null
                  ? TextButton(
                      onPressed: widget.onSkip,
                      child: Text(
                        'Skip',
                        style: Date2Type.small(Date2Colors.link).copyWith(fontWeight: FontWeight.w600),
                      ),
                    )
                  : null,
            ),
            // 6-segment progress bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Date2Spacing.s24),
              child: Row(
                children: List.generate(6, (i) {
                  final active = i <= _step;
                  return Expanded(
                    child: Container(
                      height: 4,
                      margin: EdgeInsets.only(right: i < 5 ? 5 : 0),
                      decoration: BoxDecoration(
                        color: active ? Date2Colors.link : Date2Colors.border,
                        borderRadius: BorderRadius.circular(Date2Radius.pill),
                      ),
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: Date2Spacing.s12),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: Date2Spacing.s24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('PROFILE SETUP', style: Date2Type.eyebrow()),
                        Text('Step ${_step + 1} of 6', style: Date2Type.eyebrow(Date2Colors.link)),
                      ],
                    ),
                    const SizedBox(height: Date2Spacing.s8),
                    if (_error != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(Date2Spacing.s12),
                        margin: const EdgeInsets.only(bottom: Date2Spacing.s12),
                        decoration: BoxDecoration(
                          color: Date2Colors.dangerSoft,
                          borderRadius: BorderRadius.circular(Date2Radius.r12),
                        ),
                        child: Text(_error!, style: Date2Type.small(Date2Colors.danger)),
                      ),
                    ],
                    if (_step == 0) _buildStep1(),
                    if (_step == 1) _buildStep2(),
                    if (_step == 2) _buildStep3(),
                    if (_step == 3) _buildStep4(),
                    if (_step == 4) _buildStep5(),
                    if (_step == 5) _buildStep6(),
                    const SizedBox(height: Date2Spacing.s24),
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(24, 10, 24, 16),
              decoration: const BoxDecoration(
                color: Date2Colors.canvas,
                border: Border(top: BorderSide(color: Date2Colors.border)),
              ),
              child: _step == 5
                  ? Date2Button(
                      label: 'Complete Profile',
                      loading: _saving,
                      onPressed: _completeProfile,
                    )
                  : Date2Button(
                      label: _step == 4 ? 'Review Profile' : 'Continue',
                      trailingIcon: Icons.arrow_forward_rounded,
                      onPressed: _continue,
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep1() {
    final age = _calculatedAge;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('The Essentials', style: Date2Type.title()),
        const SizedBox(height: 4),
        Text('Add your photos, name, and birthday.', style: Date2Type.body(Date2Colors.muted)),
        const SizedBox(height: Date2Spacing.s16),
        Date2PhotoGrid(
          appState: widget.appState,
          photos: _photos,
          onChanged: (next) => setState(() => _photos = next),
        ),
        const SizedBox(height: Date2Spacing.s16),
        Date2TextField(label: 'First name', hint: 'Alex', controller: _nameCtrl),
        const SizedBox(height: Date2Spacing.s16),
        Text('Date of birth', style: Date2Type.label()),
        const SizedBox(height: Date2Spacing.s8),
        GestureDetector(
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: _dob,
              firstDate: DateTime(1945),
              lastDate: DateTime.now(),
            );
            if (picked != null) setState(() => _dob = picked);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(Date2Radius.r12),
              border: Border.all(color: age < 18 ? Date2Colors.danger : Date2Colors.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('${_dob.day}/${_dob.month}/${_dob.year}', style: Date2Type.body()),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: age >= 18 ? Date2Colors.limeSoft : Date2Colors.dangerSoft,
                    borderRadius: BorderRadius.circular(Date2Radius.pill),
                  ),
                  child: Text(
                    '🎂 $age yrs',
                    style: Date2Type.small(age >= 18 ? Date2Colors.ink : Date2Colors.danger)
                        .copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: Date2Spacing.s16),
        Date2TextField(
          label: 'About You (Optional)',
          hint: 'A little about what makes you tick…',
          controller: _bioCtrl,
          maxLines: 3,
          maxLength: 280,
          onChanged: (_) => setState(() {}),
        ),
      ],
    );
  }

  Widget _buildStep2() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('How do you identify?', style: Date2Type.title()),
        const SizedBox(height: Date2Spacing.s16),
        for (final g in _genderOptions)
          _SelectRow(
            label: g,
            selected: _genderIdentity == g,
            onTap: () => setState(() => _genderIdentity = g),
          ),
        const SizedBox(height: Date2Spacing.s16),
        Text('Sex (kept separate from gender identity)', style: Date2Type.label()),
        const SizedBox(height: Date2Spacing.s8),
        Wrap(
          spacing: 8,
          children: _sexOptions
              .map((s) => Date2Chip(
                    label: s,
                    selected: _sex == s,
                    onTap: () => setState(() => _sex = s),
                  ))
              .toList(),
        ),
        const SizedBox(height: Date2Spacing.s16),
        Text('Who would you like to discover?', style: Date2Type.label()),
        const SizedBox(height: Date2Spacing.s8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _discoveryOptions
              .map((d) => Date2Chip(
                    label: d,
                    selected: _discoveryPrefs.contains(d),
                    onTap: () {
                      setState(() {
                        if (_discoveryPrefs.contains(d)) {
                          _discoveryPrefs.remove(d);
                        } else {
                          _discoveryPrefs.add(d);
                        }
                      });
                    },
                  ))
              .toList(),
        ),
        const SizedBox(height: Date2Spacing.s12),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _profileVisible,
          activeThumbColor: Date2Colors.ink,
          activeTrackColor: Date2Colors.action,
          title: Text('Show my profile in Discovery', style: Date2Type.label()),
          onChanged: (v) => setState(() => _profileVisible = v),
        ),
      ],
    );
  }

  Widget _buildStep3() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('What are your pronouns?', style: Date2Type.title()),
        const SizedBox(height: Date2Spacing.s16),
        for (final p in _pronounOptions)
          _SelectRow(
            label: p,
            selected: _pronounChoice == p,
            onTap: () => setState(() => _pronounChoice = p),
          ),
        if (_pronounChoice == 'Custom pronouns') ...[
          const SizedBox(height: Date2Spacing.s12),
          Date2TextField(
            label: 'Enter custom pronouns',
            hint: 'e.g. Ze/Zir',
            controller: _customPronounCtrl,
          ),
        ],
      ],
    );
  }

  Widget _buildStep4() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('What is your orientation?', style: Date2Type.title()),
        const SizedBox(height: Date2Spacing.s16),
        for (final o in _orientationOptions)
          _SelectRow(
            label: o,
            selected: _orientation == o,
            onTap: () => setState(() => _orientation = o),
          ),
        const SizedBox(height: Date2Spacing.s12),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _showOrientation,
          activeThumbColor: Date2Colors.ink,
          activeTrackColor: Date2Colors.action,
          title: Text('Show orientation on my profile', style: Date2Type.label()),
          onChanged: (v) => setState(() => _showOrientation = v),
        ),
      ],
    );
  }

  Widget _buildStep5() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('What are you looking for?', style: Date2Type.title()),
        const SizedBox(height: 4),
        Text('Select one or more intentions.', style: Date2Type.body(Date2Colors.muted)),
        const SizedBox(height: Date2Spacing.s12),
        for (final item in _lookingForOptions)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: _lookingFor.contains(item.$2) ? Date2Colors.limeSoft : Date2Colors.surface,
              borderRadius: BorderRadius.circular(Date2Radius.r16),
              child: InkWell(
                borderRadius: BorderRadius.circular(Date2Radius.r16),
                onTap: () {
                  setState(() {
                    if (_lookingFor.contains(item.$2)) {
                      _lookingFor.remove(item.$2);
                    } else {
                      _lookingFor.add(item.$2);
                    }
                  });
                },
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(Date2Radius.r16),
                    border: Border.all(
                      color: _lookingFor.contains(item.$2) ? Date2Colors.ink : Date2Colors.border,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(item.$1, color: Date2Colors.ink),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.$2, style: Date2Type.label()),
                            Text(item.$3, style: Date2Type.small()),
                          ],
                        ),
                      ),
                      if (_lookingFor.contains(item.$2))
                        const Icon(Icons.check_circle_rounded, color: Date2Colors.ink),
                    ],
                  ),
                ),
              ),
            ),
          ),
        const SizedBox(height: Date2Spacing.s16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Your interests (min 3)', style: Date2Type.label()),
            Text('${_selectedInterests.length} selected', style: Date2Type.small(Date2Colors.link)),
          ],
        ),
        const SizedBox(height: Date2Spacing.s12),
        for (final cat in _interestCategories.entries) ...[
          Text(cat.key, style: Date2Type.small(Date2Colors.ink).copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: cat.value.map((tag) {
              final selected = _selectedInterests.contains(tag);
              return Date2Chip(
                label: selected ? '✓ $tag' : tag,
                selected: selected,
                onTap: () {
                  setState(() {
                    if (selected) {
                      _selectedInterests.remove(tag);
                    } else if (_selectedInterests.length < 8) {
                      _selectedInterests.add(tag);
                    }
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _buildStep6() {
    final pct = (_completionFraction * 100).round();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Ready to step in?', style: Date2Type.title()),
        const SizedBox(height: 4),
        Text('Review your answers before going live.', style: Date2Type.body(Date2Colors.muted)),
        const SizedBox(height: Date2Spacing.s16),
        Container(
          padding: const EdgeInsets.all(Date2Spacing.s16),
          decoration: BoxDecoration(
            color: Date2Colors.limeSoft,
            borderRadius: BorderRadius.circular(Date2Radius.r16),
            border: Border.all(color: Date2Colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Profile completion', style: Date2Type.label()),
                  Text('$pct%', style: Date2Type.label()),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(Date2Radius.pill),
                child: LinearProgressIndicator(
                  value: _completionFraction,
                  minHeight: 8,
                  backgroundColor: Date2Colors.canvas,
                  valueColor: const AlwaysStoppedAnimation(Date2Colors.ink),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Date2Spacing.s16),
        Container(
          padding: const EdgeInsets.all(Date2Spacing.s12),
          decoration: BoxDecoration(
            color: Date2Colors.surface,
            borderRadius: BorderRadius.circular(Date2Radius.r16),
            border: Border.all(color: Date2Colors.border),
          ),
          child: Row(
            children: [
              if (_photos.isNotEmpty)
                ClipRRect(
                  borderRadius: BorderRadius.circular(Date2Radius.r12),
                  child: SizedBox(
                    width: 52,
                    height: 52,
                    child: Date2NetworkImage(
                      url: _photos.first,
                      baseUrl: widget.appState.api.baseUrl,
                    ),
                  ),
                ),
              const SizedBox(width: Date2Spacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Your Photos', style: Date2Type.eyebrow()),
                    Text('${_photos.length} of 6 added · Cover set', style: Date2Type.label()),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => setState(() {
                  _returnToReview = true;
                  _step = 0;
                }),
                child: Text('Edit', style: Date2Type.small(Date2Colors.link).copyWith(fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ),
        const SizedBox(height: Date2Spacing.s12),
        _ReviewCard(
          title: 'The Essentials',
          value: '${_nameCtrl.text.trim()}, $_calculatedAge${_bioCtrl.text.trim().isNotEmpty ? '\n${_bioCtrl.text.trim()}' : ''}',
          onEdit: () => setState(() {
            _returnToReview = true;
            _step = 0;
          }),
        ),
        _ReviewCard(
          title: 'Identity & Discovery',
          value: '$_genderIdentity${_sex.isNotEmpty ? ' · Sex: $_sex' : ''}',
          onEdit: () => setState(() {
            _returnToReview = true;
            _step = 1;
          }),
        ),
        _ReviewCard(
          title: 'Pronouns',
          value: _effectivePronouns,
          onEdit: () => setState(() {
            _returnToReview = true;
            _step = 2;
          }),
        ),
        _ReviewCard(
          title: 'Orientation',
          value: '$_orientation (${_showOrientation ? 'Visible' : 'Hidden'})',
          onEdit: () => setState(() {
            _returnToReview = true;
            _step = 3;
          }),
        ),
        _ReviewCard(
          title: 'Looking for & Interests',
          value: '${_lookingFor.join(', ')}\n${_selectedInterests.join(' · ')}',
          onEdit: () => setState(() {
            _returnToReview = true;
            _step = 4;
          }),
        ),
      ],
    );
  }

  Widget _buildSuccessWelcome() {
    final user = _pendingCompletedUser ?? widget.appState.currentUser!;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(Date2Spacing.s24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Date2TopBar(),
              const SizedBox(height: Date2Spacing.s16),
              Container(
                width: 60,
                height: 60,
                decoration: const BoxDecoration(color: Date2Colors.action, shape: BoxShape.circle),
                child: const Icon(Icons.check_rounded, size: 32, color: Date2Colors.ink),
              ),
              const SizedBox(height: Date2Spacing.s16),
              Row(
                children: [
                  Expanded(
                    child: Text('Welcome, ${user.firstName}!', style: Date2Type.title()),
                  ),
                  if (user.kycStatus == 'verified')
                    const Icon(Icons.verified_rounded, color: Date2Colors.ink, size: 26),
                ],
              ),
              const SizedBox(height: Date2Spacing.s8),
              Text('Your Date² profile is ready.', style: Date2Type.body(Date2Colors.muted)),
              const SizedBox(height: Date2Spacing.s24),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(Date2Spacing.s16),
                decoration: BoxDecoration(
                  color: Date2Colors.surface,
                  borderRadius: BorderRadius.circular(Date2Radius.r20),
                  border: Border.all(color: Date2Colors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Identity: $_genderIdentity', style: Date2Type.label()),
                    const SizedBox(height: 6),
                    Text('Pronouns: $_effectivePronouns', style: Date2Type.body()),
                    const SizedBox(height: 6),
                    Text('Orientation: $_orientation', style: Date2Type.body()),
                    const SizedBox(height: 6),
                    Text('Looking for: ${_lookingFor.join(', ')}', style: Date2Type.body()),
                  ],
                ),
              ),
              const Spacer(),
              Date2Button(
                label: 'Begin Discovering Connections',
                onPressed: () {
                  if (_pendingCompletedUser != null) {
                    widget.appState.updateUser(_pendingCompletedUser!);
                  }
                },
              ),
              const SizedBox(height: Date2Spacing.s12),
              Row(
                children: [
                  Expanded(
                    child: Date2Button(
                      label: 'Edit Answers',
                      variant: Date2ButtonVariant.secondary,
                      onPressed: () => setState(() {
                        _showWelcomeSuccess = false;
                        _step = 5;
                      }),
                    ),
                  ),
                  const SizedBox(width: Date2Spacing.s12),
                  Expanded(
                    child: Date2Button(
                      label: 'Reset Onboarding',
                      variant: Date2ButtonVariant.destructive,
                      onPressed: _resetOnboarding,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectRow extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SelectRow({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: selected ? Date2Colors.limeSoft : Date2Colors.surface,
        borderRadius: BorderRadius.circular(Date2Radius.r16),
        child: InkWell(
          borderRadius: BorderRadius.circular(Date2Radius.r16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(Date2Radius.r16),
              border: Border.all(color: selected ? Date2Colors.ink : Date2Colors.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(label, style: Date2Type.label()),
                if (selected) const Icon(Icons.check_rounded, color: Date2Colors.ink),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  final String title;
  final String value;
  final VoidCallback onEdit;

  const _ReviewCard({required this.title, required this.value, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(Date2Spacing.s16),
      decoration: BoxDecoration(
        color: Date2Colors.surface,
        borderRadius: BorderRadius.circular(Date2Radius.r16),
        border: Border.all(color: Date2Colors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Date2Type.eyebrow()),
                const SizedBox(height: 4),
                Text(value, style: Date2Type.body()),
              ],
            ),
          ),
          TextButton(
            onPressed: onEdit,
            child: Text('Edit', style: Date2Type.small(Date2Colors.link).copyWith(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
