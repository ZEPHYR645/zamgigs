import 'package:material_ui/material_ui.dart';

import '../data/repository.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/blurhash.dart';
import '../widgets/ui.dart';

/// Freelancers post their work here. It shows on the home feed.
class CreatePostScreen extends StatefulWidget {
  const CreatePostScreen({super.key, required this.state, required this.onPosted});

  final AppState state;
  final VoidCallback onPosted;

  @override
  State<CreatePostScreen> createState() => CreatePostScreenState();
}

class CreatePostScreenState extends State<CreatePostScreen> {
  final _title = TextEditingController();
  final _description = TextEditingController();
  PickedImage? _image;
  bool _posting = false;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  void reset() {
    _title.clear();
    _description.clear();
    setState(() => _image = null);
  }

  Future<void> _pickImage() async {
    try {
      final picked = await pickImageFile(maxWidth: 1400);
      if (picked == null || !mounted) return;
      setState(() => _image = picked);
    } catch (e) {
      if (mounted) showErrorToast(context, 'Could not open your photos. ${friendlyError(e)}');
    }
  }

  Future<void> _submit() async {
    final title = _title.text.trim();
    if (title.length < 3) {
      showErrorToast(context, 'Give your work a short title first.');
      return;
    }
    setState(() => _posting = true);
    try {
      // A small BlurHash lets the feed show the photo's colours before the
      // full photo arrives. The database stores it next to the photo URL.
      final image = _image;
      var blurHash = '';
      if (image != null) {
        blurHash = await computeImageBlurHash(image.bytes);
      }
      final postId = await widget.state.repo.createPost(
        authorId: widget.state.userId,
        title: title,
        description: _description.text,
        category: widget.state.profile?.category ?? '',
        imageBytes: image?.bytes,
        imageContentType: image?.contentType,
        imageBlurhash: blurHash,
      );
      if (!mounted) return;
      reset();
      showUndoToast(
        context,
        message: 'Your work is live on the feed.',
        onUndo: () async {
          try {
            await widget.state.repo.deletePost(postId);
            widget.onPosted();
          } catch (e) {
            if (mounted) showErrorToast(context, friendlyError(e));
          }
        },
      );
      widget.onPosted();
    } catch (e) {
      if (mounted) showErrorToast(context, friendlyError(e));
    } finally {
      if (mounted) setState(() => _posting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final category = widget.state.profile?.category ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 16, 20, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Post your work', style: AppText.h1),
              SizedBox(height: 3),
              Text('Show clients what you made or what you can do.', style: AppText.small),
            ],
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final side = ((constraints.maxWidth - 660) / 2).clamp(16.0, 400.0);
              return ListView(
                padding: EdgeInsets.fromLTRB(side, 6, side, 30),
                children: [
                  SquircleBox(
                    radius: Squircle.xl,
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildImageArea(),
                        const SizedBox(height: 18),
                        AppTextField(
                          controller: _title,
                          label: 'Title',
                          hint: 'e.g. Hand-made mukwa coffee table',
                          maxLength: 90,
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: 16),
                        AppTextField(
                          controller: _description,
                          label: 'Description',
                          hint: 'Describe the work, what you used, and how a client can ask for the same.',
                          maxLines: 5,
                          minLines: 4,
                          maxLength: 1200,
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            const Text('CATEGORY', style: AppText.label),
                            const SizedBox(width: 10),
                            if (category.isNotEmpty)
                              CategoryBadge(label: category, dense: true)
                            else
                              const Text('General', style: AppText.small),
                            const Spacer(),
                            const Text('From your profile', style: AppText.small),
                          ],
                        ),
                        const SizedBox(height: 20),
                        AppButton(
                          label: _posting ? 'Posting...' : 'Post to feed',
                          icon: Icons.send_rounded,
                          loading: _posting,
                          onPressed: _submit,
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildImageArea() {
    if (_image == null) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _posting ? null : _pickImage,
        child: Container(
          height: 170,
          decoration: ShapeDecoration(
            color: AppColors.surface2,
            shape: Squircle.of(Squircle.lg, borderColor: AppColors.borderStrong),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: ShapeDecoration(
                  color: AppColors.violet.withValues(alpha: 0.18),
                  shape: Squircle.plain(14),
                ),
                child: const Icon(Icons.add_photo_alternate_outlined, color: AppColors.violetLight, size: 24),
              ),
              const SizedBox(height: 10),
              const Text('Add a photo of your work', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.textPrimary)),
              const SizedBox(height: 3),
              const Text('Optional. Tap to choose from your device.', style: AppText.small),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Stack(
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: SquircleImage(bytes: _image!.bytes, radius: 16, width: double.infinity, height: double.infinity),
            ),
            Positioned(
              top: 2,
              right: 2,
              child: HitSlop(
                tooltip: 'Remove photo',
                onTap: _posting ? null : () => setState(() => _image = null),
                child: Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: ShapeDecoration(
                    color: const Color(0xCC141414),
                    shape: Squircle.of(Squircle.sm),
                  ),
                  child: const Icon(Icons.close_rounded, size: 18, color: AppColors.white),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: AppButton(
            label: 'Change photo',
            kind: AppButtonKind.secondary,
            icon: Icons.swap_horiz_rounded,
            expand: false,
            onPressed: _posting ? null : _pickImage,
          ),
        ),
      ],
    );
  }
}
