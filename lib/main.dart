import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'game/game_state.dart';
import 'services/ad_service.dart';
import 'services/save_service.dart';
import 'ui/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  final adService = UnityAdService();
  await adService.init();

  runApp(AirMergeApp(adService: adService));
}

class AirMergeApp extends StatelessWidget {
  final AdService adService;
  const AirMergeApp({super.key, required this.adService});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => GameState(SaveService())..init(),
        ),
        Provider<AdService>.value(
          value: adService,
        ),
      ],
      child: MaterialApp(
        title: 'Air Merge',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.lightBlue,
            brightness: Brightness.dark,
          ),
          fontFamily: 'Roboto',
        ),
        home: const SplashScreen(),
      ),
    );
  }
}
