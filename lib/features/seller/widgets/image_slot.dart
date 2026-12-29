import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_image.dart';
import '../../profile/profile_photo_picker.dart';

/// A tappable box that picks and uploads an image.
class ImageSlot extends ConsumerStatefulWidget {
  const ImageSlot({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    required this.folder,
    this.height = 140,
    this.width,
    this.circle = false,
  });

  final String label;
  final String? value;
  final ValueChanged<String> onChanged;
  final String folder;
  final double height;
  final double? width;
  final bool circle;

  @override
  ConsumerState<ImageSlot> createState() => _ImageSlotState();
}

class _ImageSlotState extends ConsumerState<ImageSlot> {
  bool _busy = false;

  Future<void> _pick() async {
    setState(() => _busy = true);
    final url = await pickAndUploadImage(context, ref, folder: widget.folder);
    if (url != null) widget.onChanged(url);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final has = widget.value != null && widget.value!.isNotEmpty;
    final radius = widget.circle ? BorderRadius.circular(widget.height) : BorderRadius.circular(16);
    return InkWell(
      onTap: _busy ? null : _pick,
      borderRadius: radius,
      child: Container(
        height: widget.height,
        width: widget.width ?? double.infinity,
        decoration: BoxDecoration(
          color: AppColors.cream,
          borderRadius: radius,
          border: Border.all(color: AppColors.primarySoft, width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: _busy
            ? const Center(child: CircularProgressIndicator())
            : has
                ? Stack(
                    fit: StackFit.expand,
                    children: [
                      AppImage(widget.value!),
                      Align(
                        alignment: AlignmentDirectional.bottomEnd,
                        child: Container(
                          margin: const EdgeInsets.all(6),
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                          child: const Icon(Icons.edit_rounded, size: 16, color: AppColors.primary),
                        ),
                      ),
                    ],
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.add_a_photo_outlined, color: AppColors.primary, size: 30),
                      const SizedBox(height: 6),
                      Text(widget.label,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppColors.primaryDark, fontWeight: FontWeight.w700, fontSize: 13)),
                    ],
                  ),
      ),
    );
  }
}
