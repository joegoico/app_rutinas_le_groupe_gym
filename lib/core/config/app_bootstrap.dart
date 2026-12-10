import 'package:flutter/widgets.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/local/datasources/auth_local_datasource.dart';
import '../constants/app_assets.dart';
import '../constants/supabase_constants.dart';
import 'env_config.dart';

/// Inicializador central de infraestructura para arranque de la PWA / App móvil.
abstract final class AppBootstrap {
  /// Inicializa el binding de Flutter, carga `.env`, abre las cajas locales
  /// `Hive` (`IndexedDB` en Web / archivos binarios en móvil), configura el
  /// cliente `Supabase` y restaura el Custom JWT si existe una sesión guardada.
  ///
  /// Lanza [StateError] si faltan las credenciales requeridas de Supabase.
  static Future<void> initialize() async {
    WidgetsFlutterBinding.ensureInitialized();

    // 1. Carga de variables de entorno (.env en desarrollo local)
    await dotenv.load(fileName: AppAssets.envFile, isOptional: true);

    // 2. Almacenamiento Local-First (IndexedDB en Web / binario local en móvil)
    await Hive.initFlutter();
    await Future.wait([
      Hive.openBox<dynamic>(SupabaseConstants.boxAuthSession),
      Hive.openBox<dynamic>(SupabaseConstants.boxActiveWorkout),
      Hive.openBox<dynamic>(SupabaseConstants.boxSyncOutbox),
      Hive.openBox<dynamic>(SupabaseConstants.boxRoutinesCache),
      Hive.openBox<dynamic>(SupabaseConstants.boxProgressCache),
    ]);

    // 3. Cliente Supabase conectado al stack local / nube
    await Supabase.initialize(
      url: EnvConfig.supabaseUrl,
      publishableKey: EnvConfig.supabasePublishableKey,
    );

    // 4. Restaurar Custom JWT en PostgREST y Functions si hay sesión persistida
    await _restoreSupabaseAuthHeader();
  }

  /// Aplica el JWT persistido en `Hive` sobre `rest` y `functions` de [SupabaseClient].
  static Future<void> _restoreSupabaseAuthHeader() async {
    final sessionBox = Hive.box<dynamic>(SupabaseConstants.boxAuthSession);
    final localDataSource = HiveAuthLocalDataSource(sessionBox);
    final savedSession = await localDataSource.readSession();
    final token = savedSession?.accessToken.trim() ?? '';
    if (token.isEmpty) return;

    final client = Supabase.instance.client;
    client.rest.setAuth(token);
    client.functions.setAuth(token);
  }
}
