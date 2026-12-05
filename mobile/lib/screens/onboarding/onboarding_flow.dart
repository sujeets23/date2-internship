import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/models.dart';
import '../../services/api_client.dart';
import '../../services/app_state.dart';
import '../../theme/date2_theme.dart';
import '../../widgets/date2_components.dart';

class OnboardingFlow extends StatefulWidget {
  final AppState appState;
  final VoidCallback? onSkip;

  const OnboardingFlow({super.key, required this.appState, this.onSkip});

  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends State<OnboardingFlow> {
  int _step = 0; // 0..3 -> 01/04 .. 04/04
  bool _saving = false;
  bool _uploadingPhoto = false;
  String? _error;

  late final TextEditingController _nameCtrl;
  final _cityCtrl = TextEditingController(text: 'Brooklyn, NY');
  final _promptCtrl = TextEditingController();
  DateTime _dob = DateTime(1998, 11, 1);
  String _pronouns = '';

  final List<String> _photos = [];
  final Set<String> _selectedInterests = {'Film photos', 'Good coffee', 'Live music'};
  String _selectedPrompt = 'A perfect Sunday';

  final _picker = ImagePicker();

  static const _pronounOptions = ['', 'She/Her', 'He/Him', 'They/Them', 'She/They', 'He/They'];
  static const _interestCategories = {
    'Culture': ['Film photos', 'Live music', 'Museums', 'Books', 'Indie films'],
    'Food & drink': ['Good coffee', 'Cooking', 'Food markets'],
    'Out & about': ['Long walks', 'Hiking', 'Weekend trips'],
  };
  static const _prompts = [
    'A perfect Sunday',
    'My go-to late night move',
    'Where you’ll find me on weekends',
    'I’m weirdly good at',
  ];

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.appState.currentUser?.firstName ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _cityCtrl.dispose();
    _promptCtrl.dispose();
    super.dispose();
  }

  String _formatDob(DateTime d) {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December',
    ];
    return '${months[d.month - 1]} ${d.day}, ${d.year}';
  }

  Future<void> _pickDob() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dob,
      firstDate: DateTime(1945),
      lastDate: DateTime.now().subtract(const Duration(days: 365 * 18)),
    );
    if (picked != null) setState(() => _dob = picked);
  }

  Future<void> _addPhoto() async {
    final file = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (file == null) return;
    setState(() {
      _uploadingPhoto = true;
      _error = null;
    });
    try {
      final url = await widget.appState.api.uploadPhoto(file);
      setState(() => _photos.add(url));
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  void _nextStep() {
    setState(() => _error = null);
    if (_step == 0) {
      if (_nameCtrl.text.trim().isEmpty || _cityCtrl.text.trim().isEmpty) {
        setState(() => _error = 'Please enter your first name and city.');
        return;
      }
    } else if (_step == 1) {
      if (_photos.isEmpty) {
        setState(() => _error = 'Add at least 1 photo to continue.');
        return;
      }
    } else if (_step == 2) {
      if (_selectedInterests.length < 3 || _selectedInterests.length > 5) {
        setState(() => _error = 'Pick 3 to 5 interests to continue.');
        return;
      }
    }
    if (_step < 3) {
      setState(() => _step++);
    }
  }

  Future<void> _finish() async {
    if (_promptCtrl.text.trim().length < 3) {
      setState(() => _error = 'Write a short answer for your opener prompt.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final res = await widget.appState.api.put('/api/profile/onboarding', {
        'firstName': _nameCtrl.text.trim(),
        'dateOfBirth': _dob.toIso8601String().split('T').first,
        'city': _cityCtrl.text.trim(),
        'pronouns': _pronouns,
        'photos': _photos,
        'interests': _selectedInterests.toList(),
        'promptQuestion': _selectedPrompt,
        'promptAnswer': _promptCtrl.text.trim(),
      });
      final user = Date2User.fromJson(res['user'] as Map<String, dynamic>);
      widget.appState.updateUser(user);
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
              leading: _step > 0
                  ? Date2IconButton(
                      icon: Icons.arrow_back_rounded,
                      onTap: () => setState(() => _step--),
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
            // 4-segment progress bar matching PDF
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Date2Spacing.s24),
              child: Row(
                children: List.generate(4, (i) {
                  final active = i <= _step;
                  return Expanded(
                    child: Container(
                      height: 4,
                      margin: EdgeInsets.only(right: i < 3 ? 6 : 0),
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
                        Text('CREATE YOUR PROFILE', style: Date2Type.eyebrow()),
                        Text('0${_step + 1} / 04', style: Date2Type.eyebrow(Date2Colors.link)),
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
                    const SizedBox(height: Date2Spacing.s32),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep1() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Let’s start with you', style: Date2Type.title()),
        const SizedBox(height: Date2Spacing.s8),
        Text(
          'Add a few details so people know who they’re meeting.',
          style: Date2Type.body(Date2Colors.muted),
        ),
        const SizedBox(height: Date2Spacing.s24),
        Date2TextField(label: 'First name', hint: 'Alex', controller: _nameCtrl),
        const SizedBox(height: Date2Spacing.s16),
        Text('Date of birth', style: Date2Type.label()),
        const SizedBox(height: Date2Spacing.s8),
        GestureDetector(
          onTap: _pickDob,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              border: Border.all(color: Date2Colors.border),
              borderRadius: BorderRadius.circular(Date2Radius.r12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(_formatDob(_dob), style: Date2Type.body()),
                const Icon(Icons.calendar_today_outlined, size: 18, color: Date2Colors.muted),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            const Icon(Icons.lock_outline_rounded, size: 14, color: Date2Colors.muted),
            const SizedBox(width: 6),
            Text('Only your age will be shown on your profile.', style: Date2Type.small()),
          ],
        ),
        const SizedBox(height: Date2Spacing.s16),
        Date2TextField(label: 'City', hint: 'Brooklyn, NY', controller: _cityCtrl),
        const SizedBox(height: Date2Spacing.s16),
        Text('Pronouns (Optional)', style: Date2Type.label()),
        const SizedBox(height: Date2Spacing.s8),
        DropdownButtonFormField<String>(
          initialValue: _pronouns,
          decoration: InputDecoration(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(Date2Radius.r12),
              borderSide: const BorderSide(color: Date2Colors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(Date2Radius.r12),
              borderSide: const BorderSide(color: Date2Colors.border),
            ),
          ),
          items: _pronounOptions
              .map((p) => DropdownMenuItem(value: p, child: Text(p.isEmpty ? 'Select pronouns' : p)))
              .toList(),
          onChanged: (v) => setState(() => _pronouns = v ?? ''),
        ),
        const SizedBox(height: Date2Spacing.s24),
        Date2Button(
          label: 'Continue',
          trailingIcon: Icons.arrow_forward_rounded,
          onPressed: _nextStep,
        ),
      ],
    );
  }

  Widget _buildStep2() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Show up as yourself', style: Date2Type.title()),
        const SizedBox(height: Date2Spacing.s8),
        Text(
          'Add at least one photo. Start with a clear shot of your face.',
          style: Date2Type.body(Date2Colors.muted),
        ),
        const SizedBox(height: Date2Spacing.s16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Your photos', style: Date2Type.label()),
            Text('${_photos.length} of 4 added', style: Date2Type.small(Date2Colors.link)),
          ],
        ),
        const SizedBox(height: Date2Spacing.s12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 4,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.85,
          ),
          itemBuilder: (context, i) {
            if (i < _photos.length) {
              return Stack(
                fit: StackFit.expand,
                children: [
                  Date2NetworkImage(
                    url: _photos[i],
                    baseUrl: widget.appState.api.baseUrl,
                    borderRadius: BorderRadius.circular(Date2Radius.r16),
                  ),
                  if (i == 0)
                    Positioned(
                      left: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Date2Colors.action,
                          borderRadius: BorderRadius.circular(Date2Radius.pill),
                        ),
                        child: Text('MAIN PHOTO', style: Date2Type.eyebrow(Date2Colors.ink)),
                      ),
                    ),
                  Positioned(
                    right: 8,
                    top: 8,
                    child: Date2IconButton(
                      icon: Icons.close_rounded,
                      size: 30,
                      onTap: () => setState(() => _photos.removeAt(i)),
                    ),
                  ),
                ],
              );
            }
            return GestureDetector(
              onTap: _uploadingPhoto ? null : _addPhoto,
              child: Container(
                decoration: BoxDecoration(
                  color: Date2Colors.surface,
                  borderRadius: BorderRadius.circular(Date2Radius.r16),
                  border: Border.all(color: Date2Colors.border),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (_uploadingPhoto && i == _photos.length)
                      const CircularProgressIndicator(strokeWidth: 2, color: Date2Colors.ink)
                    else ...[
                      const Icon(Icons.add_a_photo_outlined, color: Date2Colors.ink),
                      const SizedBox(height: 6),
                      Text('Add photo', style: Date2Type.small(Date2Colors.ink)),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: Date2Spacing.s16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(Date2Spacing.s16),
          decoration: BoxDecoration(
            color: Date2Colors.limeSoft,
            borderRadius: BorderRadius.circular(Date2Radius.r16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Make it easy to spot you', style: Date2Type.label()),
              const SizedBox(height: 2),
              Text('Save group shots for later slots.', style: Date2Type.small()),
            ],
          ),
        ),
        const SizedBox(height: Date2Spacing.s24),
        Date2Button(
          label: 'Continue',
          trailingIcon: Icons.arrow_forward_rounded,
          onPressed: _nextStep,
        ),
      ],
    );
  }

  Widget _buildStep3() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('What are you into?', style: Date2Type.title()),
        const SizedBox(height: Date2Spacing.s8),
        Text(
          'Pick 3 to 5 interests to give your matches something to ask about.',
          style: Date2Type.body(Date2Colors.muted),
        ),
        const SizedBox(height: Date2Spacing.s16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Find your favorites', style: Date2Type.label()),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Date2Colors.limeSoft,
                borderRadius: BorderRadius.circular(Date2Radius.pill),
              ),
              child: Text(
                '${_selectedInterests.length} selected',
                style: Date2Type.small(Date2Colors.link).copyWith(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        const SizedBox(height: Date2Spacing.s16),
        for (final entry in _interestCategories.entries) ...[
          Text(entry.key, style: Date2Type.label()),
          const SizedBox(height: Date2Spacing.s8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: entry.value.map((tag) {
              final selected = _selectedInterests.contains(tag);
              return Date2Chip(
                label: selected ? '✓ $tag' : tag,
                selected: selected,
                onTap: () {
                  setState(() {
                    if (selected) {
                      _selectedInterests.remove(tag);
                    } else if (_selectedInterests.length < 5) {
                      _selectedInterests.add(tag);
                    }
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: Date2Spacing.s16),
        ],
        const SizedBox(height: Date2Spacing.s8),
        Date2Button(
          label: 'Continue',
          trailingIcon: Icons.arrow_forward_rounded,
          onPressed: _nextStep,
        ),
      ],
    );
  }

  Widget _buildStep4() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Give them an opener', style: Date2Type.title()),
        const SizedBox(height: Date2Spacing.s8),
        Text(
          'Answer a prompt that makes it easy to start a conversation.',
          style: Date2Type.body(Date2Colors.muted),
        ),
        const SizedBox(height: Date2Spacing.s24),
        Text('Choose a prompt', style: Date2Type.label()),
        const SizedBox(height: Date2Spacing.s8),
        DropdownButtonFormField<String>(
          initialValue: _selectedPrompt,
          decoration: InputDecoration(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(Date2Radius.r12),
              borderSide: const BorderSide(color: Date2Colors.border),
            ),
          ),
          items: _prompts.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
          onChanged: (v) => setState(() => _selectedPrompt = v ?? _prompts.first),
        ),
        const SizedBox(height: Date2Spacing.s16),
        Date2TextField(
          label: 'Your answer',
          hint: 'Coffee, a long walk, and nowhere to be.',
          controller: _promptCtrl,
          maxLines: 3,
          maxLength: 150,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: Date2Spacing.s16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(Date2Spacing.s16),
          decoration: BoxDecoration(
            color: Date2Colors.limeSoft,
            borderRadius: BorderRadius.circular(Date2Radius.r16),
            border: Border.all(color: Date2Colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('ON YOUR PROFILE', style: Date2Type.eyebrow()),
              const SizedBox(height: 6),
              Text(_selectedPrompt.toUpperCase(), style: Date2Type.eyebrow(Date2Colors.ink)),
              const SizedBox(height: 4),
              Text(
                _promptCtrl.text.trim().isEmpty
                    ? 'Coffee, a long walk, and nowhere to be.'
                    : _promptCtrl.text.trim(),
                style: Date2Type.body(),
              ),
            ],
          ),
        ),
        const SizedBox(height: Date2Spacing.s24),
        Date2Button(
          label: 'Finish profile',
          trailingIcon: Icons.check_rounded,
          loading: _saving,
          onPressed: _finish,
        ),
      ],
    );
  }
}
