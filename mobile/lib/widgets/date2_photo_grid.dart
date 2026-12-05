import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_client.dart';
import '../services/app_state.dart';
import '../theme/date2_theme.dart';
import 'date2_components.dart';

class Date2PhotoGrid extends StatefulWidget {
  final AppState appState;
  final List<String> photos;
  final ValueChanged<List<String>> onChanged;

  const Date2PhotoGrid({
    super.key,
    required this.appState,
    required this.photos,
    required this.onChanged,
  });

  @override
  State<Date2PhotoGrid> createState() => _Date2PhotoGridState();
}

class _Date2PhotoGridState extends State<Date2PhotoGrid> {
  final _picker = ImagePicker();
  bool _uploading = false;

  static const _sampleAvatars = [
    'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=800&q=80',
    'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?auto=format&fit=crop&w=800&q=80',
    'https://images.unsplash.com/photo-1524504388940-b1c1722653e1?auto=format&fit=crop&w=800&q=80',
    'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=800&q=80',
  ];

  Future<void> _pickAndSet(ImageSource source, {int? replaceIndex}) async {
    Navigator.pop(context);
    final file = await _picker.pickImage(source: source, imageQuality: 85);
    if (file == null) return;
    setState(() => _uploading = true);
    try {
      String url;
      if (widget.appState.currentUser?.id == 'preview-user' || widget.appState.api.token == null) {
        url = _sampleAvatars[widget.photos.length % _sampleAvatars.length];
      } else {
        url = await widget.appState.api.uploadPhoto(file);
      }
      final next = List<String>.from(widget.photos);
      if (replaceIndex != null && replaceIndex < next.length) {
        next[replaceIndex] = url;
      } else if (next.length < 6) {
        next.add(url);
      }
      widget.onChanged(next);
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  void _openAddSheet({int? replaceIndex}) {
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
              Text(replaceIndex != null ? 'Replace photo' : 'Add photo', style: Date2Type.heading()),
              const SizedBox(height: Date2Spacing.s12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.photo_library_outlined),
                title: Text('Choose from Gallery', style: Date2Type.label()),
                onTap: () => _pickAndSet(ImageSource.gallery, replaceIndex: replaceIndex),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.camera_alt_outlined),
                title: Text('Take a Photo', style: Date2Type.label()),
                onTap: () => _pickAndSet(ImageSource.camera, replaceIndex: replaceIndex),
              ),
              const SizedBox(height: Date2Spacing.s12),
              Text('Sample avatars', style: Date2Type.small()),
              const SizedBox(height: Date2Spacing.s8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: _sampleAvatars.map((url) {
                  return GestureDetector(
                    onTap: () {
                      final next = List<String>.from(widget.photos);
                      if (replaceIndex != null && replaceIndex < next.length) {
                        next[replaceIndex] = url;
                      } else if (next.length < 6) {
                        next.add(url);
                      }
                      widget.onChanged(next);
                      Navigator.pop(context);
                    },
                    child: Container(
                      width: 62,
                      height: 62,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Date2Colors.border),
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

  void _openSlotMenu(int index) {
    final url = widget.photos[index];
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
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.fullscreen_rounded),
                title: Text('Preview photo', style: Date2Type.label()),
                onTap: () {
                  Navigator.pop(context);
                  showDialog(
                    context: context,
                    builder: (_) => Dialog(
                      backgroundColor: Date2Colors.ink,
                      child: Stack(
                        children: [
                          InteractiveViewer(
                            child: Date2NetworkImage(
                              url: url,
                              baseUrl: widget.appState.api.baseUrl,
                              fit: BoxFit.contain,
                            ),
                          ),
                          Positioned(
                            right: 8,
                            top: 8,
                            child: Date2IconButton(
                              icon: Icons.close_rounded,
                              onTap: () => Navigator.pop(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              if (index != 0)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.star_outline_rounded),
                  title: Text('Set as cover photo', style: Date2Type.label()),
                  onTap: () {
                    final next = List<String>.from(widget.photos);
                    final item = next.removeAt(index);
                    next.insert(0, item);
                    widget.onChanged(next);
                    Navigator.pop(context);
                  },
                ),
              if (index > 0)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.arrow_back_rounded),
                  title: Text('Move earlier', style: Date2Type.label()),
                  onTap: () {
                    final next = List<String>.from(widget.photos);
                    final item = next.removeAt(index);
                    next.insert(index - 1, item);
                    widget.onChanged(next);
                    Navigator.pop(context);
                  },
                ),
              if (index < widget.photos.length - 1)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.arrow_forward_rounded),
                  title: Text('Move later', style: Date2Type.label()),
                  onTap: () {
                    final next = List<String>.from(widget.photos);
                    final item = next.removeAt(index);
                    next.insert(index + 1, item);
                    widget.onChanged(next);
                    Navigator.pop(context);
                  },
                ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.swap_horiz_rounded),
                title: Text('Replace photo', style: Date2Type.label()),
                onTap: () {
                  Navigator.pop(context);
                  _openAddSheet(replaceIndex: index);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.delete_outline_rounded, color: Date2Colors.danger),
                title: Text('Remove photo', style: Date2Type.label(Date2Colors.danger)),
                onTap: () {
                  final next = List<String>.from(widget.photos)..removeAt(index);
                  widget.onChanged(next);
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final photos = widget.photos;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Your Photos', style: Date2Type.label()),
            Text(
              '${photos.length} of 6 added',
              style: Date2Type.small(Date2Colors.link).copyWith(fontWeight: FontWeight.w600),
            ),
          ],
        ),
        const SizedBox(height: Date2Spacing.s8),
        // Prominent Cover Photo + 5 additional slots
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 2,
              child: AspectRatio(
                aspectRatio: 0.85,
                child: _buildSlot(0, isCover: true),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 1,
              child: Column(
                children: [
                  AspectRatio(aspectRatio: 0.85, child: _buildSlot(1)),
                  const SizedBox(height: 10),
                  AspectRatio(aspectRatio: 0.85, child: _buildSlot(2)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: AspectRatio(aspectRatio: 0.85, child: _buildSlot(3))),
            const SizedBox(width: 10),
            Expanded(child: AspectRatio(aspectRatio: 0.85, child: _buildSlot(4))),
            const SizedBox(width: 10),
            Expanded(child: AspectRatio(aspectRatio: 0.85, child: _buildSlot(5))),
          ],
        ),
      ],
    );
  }

  Widget _buildSlot(int index, {bool isCover = false}) {
    final hasPhoto = index < widget.photos.length;
    if (!hasPhoto) {
      return GestureDetector(
        onTap: _uploading ? null : () => _openAddSheet(),
        child: Container(
          decoration: BoxDecoration(
            color: Date2Colors.surface,
            borderRadius: BorderRadius.circular(Date2Radius.r16),
            border: Border.all(color: Date2Colors.border),
          ),
          child: Center(
            child: _uploading && index == widget.photos.length
                ? const CircularProgressIndicator(strokeWidth: 2, color: Date2Colors.ink)
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.add_a_photo_outlined, size: isCover ? 26 : 18, color: Date2Colors.ink),
                      if (isCover) ...[
                        const SizedBox(height: 6),
                        Text('Add cover photo', style: Date2Type.small(Date2Colors.ink)),
                      ],
                    ],
                  ),
          ),
        ),
      );
    }

    return GestureDetector(
      onTap: () => _openSlotMenu(index),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Date2Radius.r16),
          border: Border.all(color: isCover ? Date2Colors.ink : Date2Colors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Date2NetworkImage(
              url: widget.photos[index],
              baseUrl: widget.appState.api.baseUrl,
            ),
            if (isCover)
              Positioned(
                left: 8,
                top: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Date2Colors.action,
                    borderRadius: BorderRadius.circular(Date2Radius.pill),
                  ),
                  child: Text('COVER', style: Date2Type.eyebrow(Date2Colors.ink)),
                ),
              ),
            Positioned(
              right: 6,
              bottom: 6,
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: Date2Colors.canvas.withValues(alpha: 0.92),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.more_horiz_rounded, size: 16, color: Date2Colors.ink),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
