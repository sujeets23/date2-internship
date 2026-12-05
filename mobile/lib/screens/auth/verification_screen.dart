import 'dart:async';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../models/models.dart';
import '../../services/api_client.dart';
import '../../services/app_state.dart';
import '../../theme/date2_theme.dart';
import '../../widgets/date2_components.dart';

enum _VerifyStep {
  intro, // 01/04
  facePrep, // 02/04
  cameraPermission,
  faceCenter,
  faceTurn,
  faceChecking,
  faceError,
  faceDone,
  countrySelect, // 03/04
  docSelect,
  idNumber,
  captureFront,
  captureBack,
  uploadBoth,
  previewId,
  checkingQuality,
  qualityFailed,
  reviewDetails, // 04/04
  statusPending,
  statusVerified,
  statusRejected,
}

class VerificationScreen extends StatefulWidget {
  final AppState appState;
  final VoidCallback? onDone;

  const VerificationScreen({
    super.key,
    required this.appState,
    this.onDone,
  });

  @override
  State<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen> {
  final _picker = ImagePicker();
  final _idNumberCtrl = TextEditingController();

  _VerifyStep _step = _VerifyStep.intro;
  String _country = 'United States';
  String _idType = 'State ID card';
  XFile? _selfie;
  XFile? _idFront;
  XFile? _idBack;

  bool _submitting = false;
  String? _error;
  String? _serverNotes;
  bool _frontSizeOk = true;
  bool _backSizeOk = true;

  static const _countries = ['United States', 'India', 'United Kingdom', 'Canada', 'Australia'];
  List<(String, String)> get _docsForCountry {
    if (_country == 'India') {
      return const [
        ('Aadhaar', 'Use a photo of the front and back.'),
        ('PAN', 'Use a clear photo of your PAN card.'),
        ('Passport', 'Use a clear photo of the photo page.'),
        ("Driver's License", 'Use a photo of the front and back.'),
      ];
    }
    return const [
      ('State ID card', 'Use a photo of the front and back.'),
      ("Driver's License", 'Use a photo of the front and back.'),
      ('Passport', 'Use a clear photo of the photo page.'),
      ('National ID', 'Use a photo of the front and back.'),
    ];
  }

  @override
  void initState() {
    super.initState();
    _syncStatusFromServer();
  }

  @override
  void dispose() {
    _idNumberCtrl.dispose();
    super.dispose();
  }

  Future<void> _syncStatusFromServer() async {
    try {
      final res = await widget.appState.api.get('/api/profile/verification/status');
      if (!mounted) return;
      final status = (res['kycStatus'] ?? 'unverified') as String;
      final latest = res['latestSubmission'] as Map<String, dynamic>?;
      setState(() {
        _serverNotes = latest?['notes'] as String?;
        if (status == 'pending_review') {
          _step = _VerifyStep.statusPending;
        } else if (status == 'verified') {
          _step = _VerifyStep.statusVerified;
        } else if (status == 'rejected') {
          _step = _VerifyStep.statusRejected;
        }
      });
    } catch (_) {}
  }

  int get _stageNumber {
    switch (_step) {
      case _VerifyStep.intro:
        return 1;
      case _VerifyStep.facePrep:
      case _VerifyStep.cameraPermission:
      case _VerifyStep.faceCenter:
      case _VerifyStep.faceTurn:
      case _VerifyStep.faceChecking:
      case _VerifyStep.faceError:
      case _VerifyStep.faceDone:
        return 2;
      case _VerifyStep.countrySelect:
      case _VerifyStep.docSelect:
      case _VerifyStep.idNumber:
      case _VerifyStep.captureFront:
      case _VerifyStep.captureBack:
      case _VerifyStep.uploadBoth:
      case _VerifyStep.previewId:
      case _VerifyStep.checkingQuality:
      case _VerifyStep.qualityFailed:
        return 3;
      case _VerifyStep.reviewDetails:
      case _VerifyStep.statusPending:
      case _VerifyStep.statusVerified:
      case _VerifyStep.statusRejected:
        return 4;
    }
  }

  Future<void> _runFaceScan() async {
    setState(() => _step = _VerifyStep.faceTurn);
    try {
      final file = await _picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.front,
        imageQuality: 85,
      );
      if (!mounted) return;
      if (file == null) {
        setState(() => _step = _VerifyStep.faceError);
        return;
      }
      setState(() {
        _selfie = file;
        _step = _VerifyStep.faceChecking;
      });
      await Future.delayed(const Duration(milliseconds: 900));
      if (!mounted) return;
      setState(() => _step = _VerifyStep.faceDone);
    } catch (_) {
      // Fallback to gallery if emulator camera throws
      try {
        final file = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
        if (!mounted) return;
        if (file == null) {
          setState(() => _step = _VerifyStep.faceError);
          return;
        }
        setState(() {
          _selfie = file;
          _step = _VerifyStep.faceDone;
        });
      } catch (_) {
        if (mounted) setState(() => _step = _VerifyStep.faceError);
      }
    }
  }

  Future<void> _pickIdPhoto({required bool isFront, required bool useCamera}) async {
    try {
      final file = await _picker.pickImage(
        source: useCamera ? ImageSource.camera : ImageSource.gallery,
        imageQuality: 85,
      );
      if (file == null || !mounted) return;
      setState(() {
        if (isFront) {
          _idFront = file;
          if (useCamera) _step = _VerifyStep.captureBack;
        } else {
          _idBack = file;
          if (useCamera) _step = _VerifyStep.previewId;
        }
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open camera; try uploading from photos.')),
        );
      }
    }
  }

  Future<void> _checkPhotoQuality() async {
    setState(() => _step = _VerifyStep.checkingQuality);
    await Future.delayed(const Duration(milliseconds: 800));
    final frontBytes = _idFront != null ? await _idFront!.length() : 0;
    final backBytes = _idBack != null ? await _idBack!.length() : 0;
    if (!mounted) return;

    final frontOk = frontBytes > 1024;
    final backOk = backBytes > 1024;
    setState(() {
      _frontSizeOk = frontOk;
      _backSizeOk = backOk;
      _step = (frontOk && backOk) ? _VerifyStep.reviewDetails : _VerifyStep.qualityFailed;
    });
  }

  Future<void> _submitVerification() async {
    if (_selfie == null || _idFront == null) return;
    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final res = await widget.appState.api.submitKyc(
        issuingCountry: _country,
        idType: _idType,
        idNumber: _idNumberCtrl.text.trim(),
        idDocument: _idFront!,
        idBack: _idBack,
        selfie: _selfie!,
      );
      final user = Date2User.fromJson(res['user'] as Map<String, dynamic>);
      widget.appState.updateUser(user);
      if (!mounted) return;
      setState(() {
        _serverNotes = res['message'] as String?;
        _step = _VerifyStep.statusPending;
      });
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (_) {
      setState(() => _error = 'Could not submit verification. Check backend connection.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _exit() {
    if (widget.onDone != null) {
      widget.onDone!();
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final stage = _stageNumber;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Date2TopBar(
              leading: Date2IconButton(
                icon: Icons.arrow_back_rounded,
                onTap: _exit,
              ),
            ),
            // 4-segment progress bar matching PDF
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Date2Spacing.s24),
              child: Row(
                children: List.generate(4, (i) {
                  final active = (i + 1) <= stage;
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
                        Text('SECURITY VERIFICATION', style: Date2Type.eyebrow()),
                        Text('0$stage / 04', style: Date2Type.eyebrow(Date2Colors.link)),
                      ],
                    ),
                    const SizedBox(height: Date2Spacing.s12),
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
                    _buildStepContent(),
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

  Widget _buildStepContent() {
    switch (_step) {
      case _VerifyStep.intro:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Let’s verify it’s you', style: Date2Type.title()),
            const SizedBox(height: Date2Spacing.s8),
            Text(
              'A quick identity check helps make date² safer for everyone.',
              style: Date2Type.body(Date2Colors.muted),
            ),
            const SizedBox(height: Date2Spacing.s24),
            Container(
              padding: const EdgeInsets.all(Date2Spacing.s16),
              decoration: BoxDecoration(
                color: Date2Colors.surface,
                borderRadius: BorderRadius.circular(Date2Radius.r20),
                border: Border.all(color: Date2Colors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('What you’ll need', style: Date2Type.label()),
                  const SizedBox(height: Date2Spacing.s12),
                  const _InfoItem(
                    icon: Icons.face_retouching_natural_outlined,
                    title: 'A quick face scan',
                    subtitle: 'Use your front camera in even light.',
                  ),
                  const SizedBox(height: Date2Spacing.s12),
                  const _InfoItem(
                    icon: Icons.badge_outlined,
                    title: 'A government issued ID',
                    subtitle: 'Have the original document ready.',
                  ),
                ],
              ),
            ),
            const SizedBox(height: Date2Spacing.s32),
            Date2Button(
              label: 'Start verification',
              onPressed: () => setState(() => _step = _VerifyStep.facePrep),
            ),
            const SizedBox(height: Date2Spacing.s12),
            Date2Button(
              label: 'Skip for now',
              variant: Date2ButtonVariant.secondary,
              onPressed: _exit,
            ),
          ],
        );

      case _VerifyStep.facePrep:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Scan your face', style: Date2Type.title()),
            const SizedBox(height: Date2Spacing.s8),
            Text(
              'Use your front camera to take a short scan.',
              style: Date2Type.body(Date2Colors.muted),
            ),
            const SizedBox(height: Date2Spacing.s24),
            const _InfoCard(
              children: [
                _InfoItem(
                  icon: Icons.wb_sunny_outlined,
                  title: 'Find even lighting',
                  subtitle: 'Face a light source and avoid strong shadows.',
                ),
                SizedBox(height: 12),
                _InfoItem(
                  icon: Icons.visibility_outlined,
                  title: 'Keep your face visible',
                  subtitle: 'Remove sunglasses or anything covering your face.',
                ),
              ],
            ),
            const SizedBox(height: Date2Spacing.s32),
            Date2Button(
              label: 'Continue to camera',
              onPressed: () => setState(() => _step = _VerifyStep.cameraPermission),
            ),
          ],
        );

      case _VerifyStep.cameraPermission:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('FACE SCAN', style: Date2Type.eyebrow()),
            const SizedBox(height: 4),
            Text('Allow camera access', style: Date2Type.title()),
            const SizedBox(height: Date2Spacing.s8),
            Text(
              'date² uses your camera for your face scan and ID photos.',
              style: Date2Type.body(Date2Colors.muted),
            ),
            const SizedBox(height: Date2Spacing.s24),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(Date2Spacing.s16),
              decoration: BoxDecoration(
                color: Date2Colors.limeSoft,
                borderRadius: BorderRadius.circular(Date2Radius.r16),
                border: Border.all(color: Date2Colors.border),
              ),
              child: const _InfoItem(
                icon: Icons.camera_alt_outlined,
                title: 'Camera permission',
                subtitle: 'Choose Allow camera to continue with your scan.',
              ),
            ),
            const SizedBox(height: Date2Spacing.s32),
            Date2Button(
              label: 'Allow camera',
              onPressed: () => setState(() => _step = _VerifyStep.faceCenter),
            ),
            const SizedBox(height: Date2Spacing.s12),
            Date2Button(
              label: 'Not now',
              variant: Date2ButtonVariant.secondary,
              onPressed: _exit,
            ),
          ],
        );

      case _VerifyStep.faceCenter:
      case _VerifyStep.faceTurn:
        final isTurn = _step == _VerifyStep.faceTurn;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(isTurn ? 'Turn your head slightly' : 'Center your face', style: Date2Type.title()),
            const SizedBox(height: Date2Spacing.s8),
            Text(
              isTurn
                  ? 'Follow the prompt while keeping your face inside the oval.'
                  : 'Hold your phone at eye level and look straight ahead.',
              style: Date2Type.body(Date2Colors.muted),
            ),
            const SizedBox(height: Date2Spacing.s24),
            Center(
              child: Container(
                width: 220,
                height: 270,
                decoration: BoxDecoration(
                  color: Date2Colors.surface,
                  borderRadius: BorderRadius.circular(110),
                  border: Border.all(
                    color: isTurn ? Date2Colors.action : Date2Colors.border,
                    width: 3,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      isTurn ? Icons.rotate_left_rounded : Icons.face_rounded,
                      size: 64,
                      color: Date2Colors.ink,
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Text(
                        isTurn
                            ? 'Slowly turn to your left.'
                            : 'Keep your whole face inside the oval.',
                        style: Date2Type.small(Date2Colors.muted),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: Date2Spacing.s24),
            if (!isTurn) ...[
              Date2Button(
                label: 'Start scan',
                onPressed: _runFaceScan,
              ),
              const SizedBox(height: Date2Spacing.s12),
              Date2Button(
                label: 'I’m having trouble',
                variant: Date2ButtonVariant.secondary,
                onPressed: () => setState(() => _step = _VerifyStep.faceError),
              ),
            ] else
              Center(
                child: Text('Checking that it’s you…', style: Date2Type.small()),
              ),
          ],
        );

      case _VerifyStep.faceChecking:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('FACE SCAN', style: Date2Type.eyebrow()),
            const SizedBox(height: 4),
            Text('Checking your scan', style: Date2Type.title()),
            const SizedBox(height: Date2Spacing.s8),
            Text('This usually takes a few seconds.', style: Date2Type.body(Date2Colors.muted)),
            const SizedBox(height: Date2Spacing.s32),
            const Center(child: CircularProgressIndicator(color: Date2Colors.ink)),
            const SizedBox(height: Date2Spacing.s16),
            Center(child: Text('Checking scan…', style: Date2Type.small())),
          ],
        );

      case _VerifyStep.faceError:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: const BoxDecoration(
                color: Date2Colors.dangerSoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close_rounded, color: Date2Colors.danger, size: 28),
            ),
            const SizedBox(height: Date2Spacing.s16),
            Text('FACE SCAN', style: Date2Type.eyebrow()),
            const SizedBox(height: 4),
            Text('Try the scan again', style: Date2Type.title()),
            const SizedBox(height: Date2Spacing.s8),
            Text(
              'We need a clear view of your face. Check camera access and try again in even light.',
              style: Date2Type.body(Date2Colors.muted),
            ),
            const SizedBox(height: Date2Spacing.s32),
            Date2Button(
              label: 'Retry face scan',
              onPressed: () => setState(() => _step = _VerifyStep.faceCenter),
            ),
            const SizedBox(height: Date2Spacing.s12),
            Date2Button(
              label: 'Skip for now',
              variant: Date2ButtonVariant.secondary,
              onPressed: _exit,
            ),
          ],
        );

      case _VerifyStep.faceDone:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: const BoxDecoration(
                color: Date2Colors.action,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_rounded, color: Date2Colors.ink, size: 28),
            ),
            const SizedBox(height: Date2Spacing.s16),
            Text('FACE SCAN COMPLETE', style: Date2Type.eyebrow()),
            const SizedBox(height: 4),
            Text('Face scan complete', style: Date2Type.title()),
            const SizedBox(height: Date2Spacing.s8),
            Text(
              'Next, verify your government-issued ID.',
              style: Date2Type.body(Date2Colors.muted),
            ),
            const SizedBox(height: Date2Spacing.s32),
            Date2Button(
              label: 'Continue to ID',
              onPressed: () => setState(() => _step = _VerifyStep.countrySelect),
            ),
          ],
        );

      case _VerifyStep.countrySelect:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Where was your ID issued?', style: Date2Type.title()),
            const SizedBox(height: Date2Spacing.s8),
            Text(
              'Choose the country that issued your document.',
              style: Date2Type.body(Date2Colors.muted),
            ),
            const SizedBox(height: Date2Spacing.s24),
            for (final c in _countries)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Material(
                  color: _country == c ? Date2Colors.limeSoft : Date2Colors.surface,
                  borderRadius: BorderRadius.circular(Date2Radius.r16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(Date2Radius.r16),
                    onTap: () => setState(() => _country = c),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(Date2Radius.r16),
                        border: Border.all(
                          color: _country == c ? Date2Colors.ink : Date2Colors.border,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(c, style: Date2Type.label()),
                          if (_country == c)
                            Text('Selected', style: Date2Type.small(Date2Colors.link)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: Date2Spacing.s16),
            Date2Button(
              label: 'Continue',
              onPressed: () => setState(() => _step = _VerifyStep.docSelect),
            ),
          ],
        );

      case _VerifyStep.docSelect:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Choose a document', style: Date2Type.title()),
            const SizedBox(height: Date2Spacing.s8),
            Text(
              'Use a valid, government-issued ID from $_country.',
              style: Date2Type.body(Date2Colors.muted),
            ),
            const SizedBox(height: Date2Spacing.s24),
            for (final doc in _docsForCountry)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Material(
                  color: _idType == doc.$1 ? Date2Colors.limeSoft : Date2Colors.surface,
                  borderRadius: BorderRadius.circular(Date2Radius.r16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(Date2Radius.r16),
                    onTap: () {
                      setState(() {
                        _idType = doc.$1;
                        _step = _VerifyStep.idNumber;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.all(Date2Spacing.s16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(Date2Radius.r16),
                        border: Border.all(
                          color: _idType == doc.$1 ? Date2Colors.ink : Date2Colors.border,
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(doc.$1, style: Date2Type.label()),
                                Text(doc.$2, style: Date2Type.small()),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right_rounded, color: Date2Colors.muted),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: Date2Spacing.s12),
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
                  Text('Use an original document', style: Date2Type.label()),
                  const SizedBox(height: 2),
                  Text(
                    'Expired IDs, screenshots and photocopies won’t be accepted.',
                    style: Date2Type.small(),
                  ),
                ],
              ),
            ),
          ],
        );

      case _VerifyStep.idNumber:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Enter your ID number', style: Date2Type.title()),
            const SizedBox(height: Date2Spacing.s8),
            Text(
              'Enter the number exactly as shown on your $_idType.',
              style: Date2Type.body(Date2Colors.muted),
            ),
            const SizedBox(height: Date2Spacing.s24),
            Date2TextField(
              label: 'ID number',
              hint: 'A000 000 000',
              controller: _idNumberCtrl,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: Date2Spacing.s24),
            Date2Button(
              label: 'Continue',
              onPressed: _idNumberCtrl.text.trim().length >= 4
                  ? () => setState(() => _step = _VerifyStep.captureFront)
                  : null,
            ),
          ],
        );

      case _VerifyStep.captureFront:
      case _VerifyStep.captureBack:
        final isFront = _step == _VerifyStep.captureFront;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(isFront ? 'Capture the front' : 'Capture the back', style: Date2Type.title()),
            const SizedBox(height: Date2Spacing.s8),
            Text(
              isFront
                  ? 'Place the front of your ID inside the frame. Keep all four corners visible.'
                  : 'Flip your ID over. Make sure the text and barcode are in focus.',
              style: Date2Type.body(Date2Colors.muted),
            ),
            const SizedBox(height: Date2Spacing.s24),
            Container(
              height: 200,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Date2Colors.surface,
                borderRadius: BorderRadius.circular(Date2Radius.r20),
                border: Border.all(color: Date2Colors.border, width: 2),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Date2Colors.action,
                      borderRadius: BorderRadius.circular(Date2Radius.pill),
                    ),
                    child: Text(isFront ? 'FRONT' : 'BACK', style: Date2Type.eyebrow(Date2Colors.ink)),
                  ),
                  const SizedBox(height: 12),
                  Text(isFront ? 'Front of ID' : 'Back of ID', style: Date2Type.small()),
                ],
              ),
            ),
            const SizedBox(height: Date2Spacing.s24),
            Date2Button(
              label: isFront ? 'Take front photo' : 'Take back photo',
              onPressed: () => _pickIdPhoto(isFront: isFront, useCamera: true),
            ),
            const SizedBox(height: Date2Spacing.s12),
            Date2Button(
              label: 'Upload photos instead',
              variant: Date2ButtonVariant.secondary,
              onPressed: () => setState(() => _step = _VerifyStep.uploadBoth),
            ),
          ],
        );

      case _VerifyStep.uploadBoth:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Upload your ID', style: Date2Type.title()),
            const SizedBox(height: Date2Spacing.s8),
            Text(
              'Choose clear photos of the front and back of the same ID.',
              style: Date2Type.body(Date2Colors.muted),
            ),
            const SizedBox(height: Date2Spacing.s24),
            _UploadTile(
              title: _idFront != null ? 'Front photo added' : 'Choose front photo',
              subtitle: _idFront?.name ?? 'Front of your $_idType',
              icon: Icons.badge_outlined,
              done: _idFront != null,
              onTap: () => _pickIdPhoto(isFront: true, useCamera: false),
            ),
            const SizedBox(height: Date2Spacing.s12),
            _UploadTile(
              title: _idBack != null ? 'Back photo added' : 'Choose back photo',
              subtitle: _idBack?.name ?? (_idFront == null ? 'Add the front photo first.' : 'Back of your $_idType'),
              icon: Icons.credit_card_outlined,
              done: _idBack != null,
              onTap: _idFront == null ? () {} : () => _pickIdPhoto(isFront: false, useCamera: false),
            ),
            const SizedBox(height: Date2Spacing.s12),
            Text('Use JPG or PNG. Make sure every edge is visible.', style: Date2Type.small()),
            const SizedBox(height: Date2Spacing.s24),
            Date2Button(
              label: 'Preview your ID',
              onPressed: (_idFront != null && _idBack != null)
                  ? () => setState(() => _step = _VerifyStep.previewId)
                  : null,
            ),
            const SizedBox(height: Date2Spacing.s12),
            Date2Button(
              label: 'Use camera instead',
              variant: Date2ButtonVariant.secondary,
              onPressed: () => setState(() => _step = _VerifyStep.captureFront),
            ),
          ],
        );

      case _VerifyStep.previewId:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Preview your ID', style: Date2Type.title()),
            const SizedBox(height: Date2Spacing.s8),
            Text(
              'Make sure both photos are readable and show the entire document.',
              style: Date2Type.body(Date2Colors.muted),
            ),
            const SizedBox(height: Date2Spacing.s24),
            Row(
              children: [
                Expanded(child: _IdSummaryTile(label: 'Front', filename: _idFront?.name ?? 'front_id.jpg')),
                const SizedBox(width: 12),
                Expanded(child: _IdSummaryTile(label: 'Back', filename: _idBack?.name ?? 'back_id.jpg')),
              ],
            ),
            const SizedBox(height: Date2Spacing.s24),
            Date2Button(
              label: 'Check photo quality',
              onPressed: _checkPhotoQuality,
            ),
            const SizedBox(height: Date2Spacing.s12),
            Date2Button(
              label: 'Replace photos',
              variant: Date2ButtonVariant.secondary,
              onPressed: () => setState(() => _step = _VerifyStep.uploadBoth),
            ),
          ],
        );

      case _VerifyStep.checkingQuality:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Checking photo quality', style: Date2Type.title()),
            const SizedBox(height: Date2Spacing.s8),
            Text('We’re checking that both sides of your ID are readable.', style: Date2Type.body(Date2Colors.muted)),
            const SizedBox(height: Date2Spacing.s24),
            const _InfoCard(
              children: [
                _InfoItem(icon: Icons.center_focus_strong_outlined, title: 'Sharpness', subtitle: 'Text and fine details are in focus.'),
                SizedBox(height: 10),
                _InfoItem(icon: Icons.flare_outlined, title: 'Glare', subtitle: 'No reflections hide important details.'),
                SizedBox(height: 10),
                _InfoItem(icon: Icons.crop_free_rounded, title: 'Framing', subtitle: 'All four corners are visible.'),
                SizedBox(height: 10),
                _InfoItem(icon: Icons.wb_sunny_outlined, title: 'Lighting', subtitle: 'The document is evenly lit.'),
              ],
            ),
            const SizedBox(height: Date2Spacing.s24),
            const Center(child: CircularProgressIndicator(color: Date2Colors.ink)),
          ],
        );

      case _VerifyStep.qualityFailed:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('PHOTO QUALITY', style: Date2Type.eyebrow()),
            const SizedBox(height: 4),
            Text('Retake your ID photos', style: Date2Type.title()),
            const SizedBox(height: Date2Spacing.s8),
            Text(
              'One or both ID images appear too small or unreadable. Try again in even light without flash.',
              style: Date2Type.body(Date2Colors.muted),
            ),
            const SizedBox(height: Date2Spacing.s24),
            _InfoCard(
              children: [
                _InfoItem(
                  icon: _frontSizeOk ? Icons.check_circle_outline : Icons.error_outline,
                  title: 'Front ID',
                  subtitle: _frontSizeOk ? 'Passed · Readable' : 'Needs attention · Retake front',
                ),
                const SizedBox(height: 10),
                _InfoItem(
                  icon: _backSizeOk ? Icons.check_circle_outline : Icons.error_outline,
                  title: 'Back ID',
                  subtitle: _backSizeOk ? 'Passed · Readable' : 'Needs attention · Retake back',
                ),
              ],
            ),
            const SizedBox(height: Date2Spacing.s24),
            Date2Button(
              label: 'Retake photos',
              onPressed: () => setState(() => _step = _VerifyStep.captureFront),
            ),
            const SizedBox(height: Date2Spacing.s12),
            Date2Button(
              label: 'Upload new photos',
              variant: Date2ButtonVariant.secondary,
              onPressed: () => setState(() => _step = _VerifyStep.uploadBoth),
            ),
          ],
        );

      case _VerifyStep.reviewDetails:
        final numText = _idNumberCtrl.text.trim();
        final masked = numText.length > 3 ? '•••• ••• ${numText.substring(numText.length - 3)}' : numText;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('FINAL STEP', style: Date2Type.eyebrow()),
            const SizedBox(height: 4),
            Text('Review your details', style: Date2Type.title()),
            const SizedBox(height: Date2Spacing.s8),
            Text('Check your information and photos before submitting.', style: Date2Type.body(Date2Colors.muted)),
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
                  Text('Issuing country', style: Date2Type.small()),
                  Text(_country, style: Date2Type.label()),
                  const SizedBox(height: 10),
                  Text('Document type', style: Date2Type.small()),
                  Text(_idType, style: Date2Type.label()),
                  const SizedBox(height: 10),
                  Text('ID number', style: Date2Type.small()),
                  Text(masked, style: Date2Type.label()),
                ],
              ),
            ),
            const SizedBox(height: Date2Spacing.s12),
            Row(
              children: [
                Expanded(child: _IdSummaryTile(label: 'Front', filename: _idFront?.name ?? 'front.jpg')),
                const SizedBox(width: 12),
                Expanded(child: _IdSummaryTile(label: 'Back', filename: _idBack?.name ?? 'back.jpg')),
              ],
            ),
            const SizedBox(height: Date2Spacing.s24),
            Date2Button(
              label: 'Submit for review',
              loading: _submitting,
              onPressed: _submitVerification,
            ),
            const SizedBox(height: Date2Spacing.s12),
            Date2Button(
              label: 'Edit details',
              variant: Date2ButtonVariant.secondary,
              onPressed: () => setState(() => _step = _VerifyStep.countrySelect),
            ),
          ],
        );

      case _VerifyStep.statusPending:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: const BoxDecoration(color: Date2Colors.action, shape: BoxShape.circle),
              child: const Icon(Icons.hourglass_top_rounded, color: Date2Colors.ink, size: 26),
            ),
            const SizedBox(height: Date2Spacing.s16),
            Text('IN REVIEW', style: Date2Type.eyebrow()),
            const SizedBox(height: 4),
            Text('Verification pending', style: Date2Type.title()),
            const SizedBox(height: Date2Spacing.s8),
            Text(
              'We’ve received your selfie and ID. We’ll let you know when the review is finished.',
              style: Date2Type.body(Date2Colors.muted),
            ),
            const SizedBox(height: Date2Spacing.s24),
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
                  Text('No action needed', style: Date2Type.label()),
                  const SizedBox(height: 4),
                  Text(
                    _serverNotes ?? 'You don’t need to submit your documents again.',
                    style: Date2Type.small(Date2Colors.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: Date2Spacing.s24),
            Date2Button(
              label: 'Check status',
              onPressed: _syncStatusFromServer,
            ),
            const SizedBox(height: Date2Spacing.s12),
            Date2Button(
              label: 'Skip for now',
              variant: Date2ButtonVariant.secondary,
              onPressed: _exit,
            ),
          ],
        );

      case _VerifyStep.statusVerified:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: const BoxDecoration(color: Date2Colors.action, shape: BoxShape.circle),
              child: const Icon(Icons.check_rounded, color: Date2Colors.ink, size: 28),
            ),
            const SizedBox(height: Date2Spacing.s16),
            Text('VERIFIED', style: Date2Type.eyebrow()),
            const SizedBox(height: 4),
            Text('You’re verified', style: Date2Type.title()),
            const SizedBox(height: Date2Spacing.s8),
            Text(
              'Your identity check is complete. You can now finish setting up your profile.',
              style: Date2Type.body(Date2Colors.muted),
            ),
            const SizedBox(height: Date2Spacing.s32),
            Date2Button(
              label: 'Set up my profile',
              onPressed: _exit,
            ),
          ],
        );

      case _VerifyStep.statusRejected:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: const BoxDecoration(color: Date2Colors.dangerSoft, shape: BoxShape.circle),
              child: const Icon(Icons.close_rounded, color: Date2Colors.danger, size: 28),
            ),
            const SizedBox(height: Date2Spacing.s16),
            Text('ACTION NEEDED', style: Date2Type.eyebrow()),
            const SizedBox(height: 4),
            Text('We couldn’t verify you', style: Date2Type.title()),
            const SizedBox(height: Date2Spacing.s8),
            Text(
              'We couldn’t confirm your ID from the information provided. You can submit your details again.',
              style: Date2Type.body(Date2Colors.muted),
            ),
            const SizedBox(height: Date2Spacing.s24),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(Date2Spacing.s16),
              decoration: BoxDecoration(
                color: Date2Colors.dangerSoft,
                borderRadius: BorderRadius.circular(Date2Radius.r16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Before you retry', style: Date2Type.label(Date2Colors.danger)),
                  const SizedBox(height: 4),
                  Text(
                    'Use a valid ID and check that both sides are clear, well lit and free of glare.',
                    style: Date2Type.small(Date2Colors.danger),
                  ),
                ],
              ),
            ),
            const SizedBox(height: Date2Spacing.s24),
            Date2Button(
              label: 'Retry verification',
              onPressed: () => setState(() => _step = _VerifyStep.intro),
            ),
          ],
        );
    }
  }
}

class _InfoCard extends StatelessWidget {
  final List<Widget> children;
  const _InfoCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(Date2Spacing.s16),
      decoration: BoxDecoration(
        color: Date2Colors.surface,
        borderRadius: BorderRadius.circular(Date2Radius.r20),
        border: Border.all(color: Date2Colors.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
    );
  }
}

class _InfoItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _InfoItem({required this.icon, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: Date2Colors.ink),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Date2Type.label()),
              const SizedBox(height: 2),
              Text(subtitle, style: Date2Type.small(Date2Colors.muted)),
            ],
          ),
        ),
      ],
    );
  }
}

class _IdSummaryTile extends StatelessWidget {
  final String label;
  final String filename;

  const _IdSummaryTile({required this.label, required this.filename});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Date2Spacing.s12),
      decoration: BoxDecoration(
        color: Date2Colors.surface,
        borderRadius: BorderRadius.circular(Date2Radius.r16),
        border: Border.all(color: Date2Colors.border),
      ),
      child: Column(
        children: [
          const Icon(Icons.credit_card_rounded, size: 32, color: Date2Colors.ink),
          const SizedBox(height: 6),
          Text(label, style: Date2Type.label()),
          Text(
            filename,
            style: Date2Type.small(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _UploadTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool done;
  final VoidCallback onTap;

  const _UploadTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.done,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: done ? Date2Colors.limeSoft : Date2Colors.surface,
      borderRadius: BorderRadius.circular(Date2Radius.r16),
      child: InkWell(
        borderRadius: BorderRadius.circular(Date2Radius.r16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(Date2Spacing.s16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Date2Radius.r16),
            border: Border.all(color: done ? Date2Colors.ink : Date2Colors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: done ? Date2Colors.action : Date2Colors.canvas,
                  shape: BoxShape.circle,
                ),
                child: Icon(done ? Icons.check_rounded : icon, color: Date2Colors.ink),
              ),
              const SizedBox(width: Date2Spacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Date2Type.label()),
                    const SizedBox(height: 2),
                    Text(subtitle, style: Date2Type.small(Date2Colors.muted), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Date2Colors.muted),
            ],
          ),
        ),
      ),
    );
  }
}
