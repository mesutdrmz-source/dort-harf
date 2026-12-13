import 'package:material_ui/material_ui.dart';

import 'screens/home_screen.dart';
import 'services/cloud_service.dart';
import 'services/dictionary_service.dart';
import 'services/monetization_service.dart';
import 'services/sound_service.dart';
import 'services/storage_service.dart';
import 'theme/wood_theme.dart';
import 'widgets/parchment_scaffold.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DortHarfApp());
}

class DortHarfApp extends StatelessWidget {
  const DortHarfApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Dört Harf: Kelime Zinciri',
      debugShowCheckedModeBanner: false,
      theme: WoodTheme.materialTheme,
      home: const _BootstrapScreen(),
    );
  }
}

class _BootstrapScreen extends StatefulWidget {
  const _BootstrapScreen();

  @override
  State<_BootstrapScreen> createState() => _BootstrapScreenState();
}

class _BootstrapScreenState extends State<_BootstrapScreen> {
  DictionaryService? _dictionary;
  StorageService? _storage;
  SoundService? _sound;
  CloudService? _cloud;
  MonetizationService? _monetization;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initServices();
  }

  Future<void> _initServices() async {
    try {
      final results = await Future.wait([
        DictionaryService.loadFromAsset(),
        StorageService.init(),
      ]);
      final dict = results[0] as DictionaryService;
      final storage = results[1] as StorageService;
      final sound = SoundService(storage);
      final cloud = CloudService(storage: storage);
      final monetization = MonetizationService(storage: storage, cloud: cloud);

      // Initialize cloud profile sync, AdMob & RevenueCat without blocking startup
      cloud.initialize();
      monetization.initialize();

      if (!mounted) return;
      setState(() {
        _dictionary = dict;
        _storage = storage;
        _sound = sound;
        _cloud = cloud;
        _monetization = monetization;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    }
  }

  @override
  void dispose() {
    _monetization?.dispose();
    _cloud?.dispose();
    _sound?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return ParchmentScaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Sözlük yüklenirken bir hata oluştu:\n$_error',
              textAlign: TextAlign.center,
              style: const TextStyle(color: WoodTheme.crimsonError),
            ),
          ),
        ),
      );
    }

    if (_dictionary == null ||
        _storage == null ||
        _sound == null ||
        _cloud == null ||
        _monetization == null) {
      return const ParchmentScaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: WoodTheme.walnut),
              SizedBox(height: 16),
              Text(
                'Dört Harf hazırlanıyor...',
                style: TextStyle(
                  fontFamily: 'Georgia',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: WoodTheme.inkDark,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return HomeScreen(
      dictionary: _dictionary!,
      storage: _storage!,
      sound: _sound!,
      cloud: _cloud!,
      monetization: _monetization!,
    );
  }
}
