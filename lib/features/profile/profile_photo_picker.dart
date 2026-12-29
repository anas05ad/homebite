import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_image.dart';
import '../../core/widgets/feedback.dart';
import '../../data/providers.dart';

/// Picks an image from the gallery and uploads it through the active
/// backend. Returns the stored URL/path, or null if cancelled.
Future<String?> pickAndUploadImage(
  BuildContext context,
  WidgetRef ref, {
  required String folder,
  double maxWidth = 1400,
}) async {
  try {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: maxWidth,
      imageQuality: 82,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    return await ref.read(sellerRepositoryProvider).uploadFile(
          folder: folder,
          fileName: file.name,
          bytes: bytes,
          localPath: file.path,
        );
  } catch (e) {
    if (context.mounted) showErrorSnack(context, e);
    return null;
  }
}

class ProfilePhotoPicker extends ConsumerStatefulWidget {
  const ProfilePhotoPicker({super.key, required this.url, required this.onChanged, this.name = ''});

  final String? url;
  final String name;
  final ValueChanged<String> onChanged;

  @override
  ConsumerState<ProfilePhotoPicker> createState() => _ProfilePhotoPickerState();
}

class _ProfilePhotoPickerState extends ConsumerState<ProfilePhotoPicker> {
  bool _uploading = false;

  Future<void> _pick() async {
    setState(() => _uploading = true);
    final url = await pickAndUploadImage(context, ref, folder: 'avatars', maxWidth: 600);
    if (url != null) widget.onChanged(url);
    if (mounted) setState(() => _uploading = false);
  }

  @override
  Widget build(BuildContext context) {
    final initial = widget.name.trim().isEmpty ? '' : widget.name.trim()[0];
    return Center(
      child: GestureDetector(
        onTap: _uploading ? null : _pick,
        child: Stack(
          children: [
            Container(
              width: 104,
              height: 104,
              decoration: BoxDecoration(
                color: AppColors.cream,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.primarySoft, width: 3),
              ),
              clipBehavior: Clip.antiAlias,
              child: _uploading
                  ? const Center(child: CircularProgressIndicator())
                  : (widget.url != null && widget.url!.isNotEmpty)
                      ? AppImage(widget.url!, width: 104, height: 104)
                      : Center(
                          child: initial.isEmpty
                              ? const Icon(Icons.person_rounded, size: 52, color: AppColors.primary)
                              : Text(initial,
                                  style: const TextStyle(
                                      fontSize: 40, fontWeight: FontWeight.w800, color: AppColors.primary)),
                        ),
            ),
            PositionedDirectional(
              bottom: 0,
              end: 0,
              child: Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 18),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
