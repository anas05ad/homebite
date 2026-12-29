import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/constants/app_config.dart';
import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'data/models/models.dart';
import 'data/providers.dart';

final rootMessengerKey = GlobalKey<ScaffoldMessengerState>();

class HomeBiteApp extends ConsumerWidget {
  const HomeBiteApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    // Register the device for push notifications once a user signs in.
    ref.listen<AppUser?>(currentUserProvider, (prev, next) {
      if (next != null && prev?.id != next.id) {
        ref.read(backendProvider).push?.registerUser(next.id);
      }
    });

    return MaterialApp.router(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      routerConfig: router,
      scaffoldMessengerKey: rootMessengerKey,
      locale: const Locale('ar', 'JO'),
      supportedLocales: const [Locale('ar', 'JO'), Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
    );
  }
}
