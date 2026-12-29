import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_assets.dart';
import '../../core/routing/routes.dart';
import '../../core/theme/app_colors.dart';

class _Page {
  const _Page(this.image, this.title, this.body);
  final String image;
  final String title;
  final String body;
}

const _pages = [
  _Page(
    'maqluba',
    'نفسك بأكلة بيتية طيبة؟',
    'مقلوبة، منسف، محاشي وحلويات معمولة بإيد ستات وعيلات من البلد، بنفس طعم أكل الدار.',
  ),
  _Page(
    'pastries',
    'اكتشف مشاريع الأكل البيتي القريبة منك.',
    'تصفّح مطابخ بيتية بمنطقتك، شوف تقييمات الناس، واختار اللي بناسبك.',
  ),
  _Page(
    'baklava',
    'اطلب أكلك المفضل وخليه يوصلك لعند باب البيت.',
    'وكل طلب منك بيدعم مشروع صغير وعيلة أردنية بتشتغل من بيتها.',
  ),
];

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _index = 0;

  bool get _isLast => _index == _pages.length - 1;

  void _next() {
    if (_isLast) {
      context.go(Routes.location);
    } else {
      _controller.nextPage(duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: AppColors.cream,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: () => context.go(Routes.location),
                child: const Text('تخطّي', style: TextStyle(color: AppColors.textMuted)),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _pages.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (context, i) {
                  final p = _pages[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Column(
                      children: [
                        Expanded(
                          child: Center(
                            child: AspectRatio(
                              aspectRatio: 0.9,
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(36),
                                  boxShadow: AppColors.softShadow,
                                  image: DecorationImage(
                                    image: AssetImage(AppAssets.food(p.image)),
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 30),
                        Text(p.title, style: t.headlineSmall?.copyWith(fontSize: 25), textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        Text(
                          p.body,
                          textAlign: TextAlign.center,
                          style: t.bodyLarge?.copyWith(color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 26),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _pages.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: i == _index ? 26 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _index ? AppColors.primary : AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 26, 24, 20),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _next,
                  child: Text(_isLast ? 'يلا نبلّش' : 'التالي'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
