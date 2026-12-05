import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/models.dart';
import '../../services/api_client.dart';
import '../../services/app_state.dart';
import '../../theme/date2_theme.dart';
import '../../widgets/date2_components.dart';

class EditProfileScreen extends StatefulWidget {
  final AppState appState;

  const EditProfileScreen({super.key, required this.appState});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _cityCtrl;
  late final TextEditingController _promptCtrl;
  late List<String> _photos;
  late Set<String> _interests;
  bool _saving = false;
  bool _uploading = false;
  String? _error;

  final _picker = ImagePicker();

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
    _promptCtrl = TextEditingController(text: u.promptAnswer);
    _photos = List<String>.from(u.photos);
    _interests = Set<String>.from(u.interests);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _cityCtrl.dispose();
    _promptCtrl.dispose();
    super.dispose();
  }

  Future<void> _addPhoto() async {
    final file = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (file == null) return;
    setState(() => _uploading = true);
    try {
      final url = await widget.appState.api.uploadPhoto(file);
      setState(() => _photos.add(url));
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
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
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Photos', style: Date2Type.label()),
                        Text('${_photos.length} of 6', style: Date2Type.small()),
                      ],
                    ),
                    const SizedBox(height: Date2Spacing.s8),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: 6,
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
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
                                borderRadius: BorderRadius.circular(Date2Radius.r12),
                              ),
                              Positioned(
                                right: 4,
                                top: 4,
                                child: Date2IconButton(
                                  icon: Icons.close_rounded,
                                  size: 24,
                                  onTap: () => setState(() => _photos.removeAt(i)),
                                ),
                              ),
                            ],
                          );
                        }
                        return GestureDetector(
                          onTap: _uploading ? null : _addPhoto,
                          child: Container(
                            decoration: BoxDecoration(
                              color: Date2Colors.surface,
                              borderRadius: BorderRadius.circular(Date2Radius.r12),
                              border: Border.all(color: Date2Colors.border),
                            ),
                            child: Center(
                              child: _uploading && i == _photos.length
                                  ? const CircularProgressIndicator(strokeWidth: 2, color: Date2Colors.ink)
                                  : const Icon(Icons.add_rounded, color: Date2Colors.ink),
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: Date2Spacing.s16),
                    Date2TextField(label: 'First name', hint: 'Alex', controller: _nameCtrl),
                    const SizedBox(height: Date2Spacing.s16),
                    Date2TextField(label: 'Location', hint: 'Brooklyn, NY', controller: _cityCtrl),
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
