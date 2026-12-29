import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/widgets/common.dart';
import '../../../data/models/models.dart';

class ReviewCard extends StatelessWidget {
  const ReviewCard(this.review, {super.key});
  final Review review;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return SoftCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.cream,
                child: Text(
                  review.customerName.isEmpty ? '?' : review.customerName[0],
                  style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(review.customerName, style: t.titleSmall),
                    Text(AppDate.relative(review.createdAt), style: t.bodySmall),
                  ],
                ),
              ),
              StarRow(rating: review.rating),
            ],
          ),
          if (review.comment.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(review.comment, style: t.bodyMedium),
          ],
        ],
      ),
    );
  }
}

class StarRow extends StatelessWidget {
  const StarRow({super.key, required this.rating, this.size = 16});
  final int rating;
  final double size;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 1; i <= 5; i++)
            Icon(i <= rating ? Icons.star_rounded : Icons.star_outline_rounded, color: AppColors.star, size: size),
        ],
      );
}

class ReviewList extends StatelessWidget {
  const ReviewList({super.key, required this.reviews, required this.rating, required this.count});
  final List<Review> reviews;
  final double rating;
  final int count;

  @override
  Widget build(BuildContext context) {
    if (reviews.isEmpty) {
      return const EmptyState(
        icon: Icons.rate_review_outlined,
        title: 'لسا ما في تقييمات',
        message: 'كون أول واحد بيقيّم بعد ما يوصلك طلبك.',
      );
    }
    final dist = List.filled(5, 0);
    for (final r in reviews) {
      dist[(r.rating - 1).clamp(0, 4)]++;
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SoftCard(
          child: Row(
            children: [
              Column(
                children: [
                  Text(rating.toStringAsFixed(1),
                      style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w800, height: 1.1)),
                  StarRow(rating: rating.round()),
                  const SizedBox(height: 4),
                  Text('$count تقييم', style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  children: [
                    for (var s = 5; s >= 1; s--)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: [
                            Text('$s', style: const TextStyle(fontSize: 12)),
                            const SizedBox(width: 6),
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: dist[s - 1] / reviews.length,
                                  minHeight: 7,
                                  backgroundColor: AppColors.border,
                                  color: AppColors.star,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (final r in reviews) ...[ReviewCard(r), const SizedBox(height: 10)],
      ],
    );
  }
}
