import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:printing/printing.dart';

import 'core/config/app_theme.dart';
import 'data/local/local_database.dart';
import 'data/remote/api_client.dart';
import 'data/sync/sync_service.dart';
import 'domain/models/product.dart';
import 'domain/models/staff_user.dart';
import 'features/store/store_controller.dart';
import 'services/analytics_service.dart';
import 'services/auth_security_service.dart';
import 'services/backup_service.dart';
import 'services/image_optimizer_service.dart';
import 'services/improved_sync_service.dart';
import 'services/localization_service.dart';
import 'services/proforma_pdf_service.dart';
import 'services/theme_service.dart';
import 'widgets/animated_icon_button.dart';
import 'widgets/app_tour.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TiendalaApp());
}

/// Available currencies for the store.
const _kCurrencies = [
  (label: 'Soles (S/)', symbol: 'S/', locale: 'es_PE'),
  (label: 'Dólares (\$)', symbol: '\$', locale: 'en_US'),
  (label: 'Pesos colombianos (\$)', symbol: 'COP\$', locale: 'es_CO'),
  (label: 'Pesos mexicanos (\$)', symbol: 'MX\$', locale: 'es_MX'),
  (label: 'Euros (€)', symbol: '€', locale: 'eu'),
];

class _BootstrapData {
  _BootstrapData({
    required this.localDatabase,
    required this.controller,
    required this.apiClient,
    required this.onboardingDone,
    required this.currencyLocale,
    required this.currencySymbol,
    required this.backupService,
    required this.analyticsService,
    required this.localizationService,
    required this.improvedSyncService,
  });

  final LocalDatabase localDatabase;
  final StoreController controller;
  final ApiClient apiClient;
  final bool onboardingDone;
  final String currencyLocale;
  final String currencySymbol;
  final BackupService backupService;
  final AnalyticsService analyticsService;
  final LocalizationService localizationService;
  final ImprovedSyncService improvedSyncService;
}

class UserSession {
  const UserSession({
    required this.storeName,
    required this.username,
    required this.displayName,
    required this.role,
  });

  final String storeName;
  final String username;
  final String displayName;
  final String role;

  bool get isOwner => role == 'owner';
}

Future<_BootstrapData> _bootstrapApp() async {
  final local = LocalDatabase.instance;
  final api = ApiClient();
  final sync = SyncService(localDatabase: local, apiClient: api);
  final controller = StoreController(
    localDatabase: local,
    syncService: sync,
    apiClient: api,
  );

  await controller.initialize();
  final onboardingDone = (await local.getMeta('onboarding_done')) == '1';
  final savedLocale = await local.getMeta('currency_locale');
  final savedSymbol = await local.getMeta('currency_symbol');

  // Initialize new services
  final backupService = BackupService(localDatabase: local);
  final analyticsService = AnalyticsService(localDatabase: local);
  final localizationService = LocalizationService(localDatabase: local);
  final improvedSyncService = ImprovedSyncService(
    localDatabase: local,
    apiClient: api,
  );

  return _BootstrapData(
    localDatabase: local,
    controller: controller,
    apiClient: api,
    onboardingDone: onboardingDone,
    currencyLocale: savedLocale ?? 'es_PE',
    currencySymbol: savedSymbol ?? 'S/',
    backupService: backupService,
    analyticsService: analyticsService,
    localizationService: localizationService,
    improvedSyncService: improvedSyncService,
  );
}

class TiendalaApp extends StatefulWidget {
  const TiendalaApp({super.key});

  @override
  State<TiendalaApp> createState() => _TiendalaAppState();
}

class _TiendalaAppState extends State<TiendalaApp>
    with SingleTickerProviderStateMixin {
  late final Future<_BootstrapData> _bootstrapFuture = _bootstrapApp();
  _BootstrapData? _bootstrapData;
  UserSession? _session;
  String _currencyLocale = 'es_PE';
  String _currencySymbol = 'S/';
  bool _isDarkMode = false;
  late ThemeService _themeService;
  AnimationController? _themeAnimationController;

  AnimationController _ensureThemeAnimationController() {
    return _themeAnimationController ??= AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
  }

  @override
  void initState() {
    super.initState();
    _ensureThemeAnimationController();
  }

  Future<void> _loadThemePreference() async {
    try {
      final isDark = await _themeService.isDarkModeEnabled();
      setState(() {
        _isDarkMode = isDark;
      });
    } catch (e) {
      // Si hay error al cargar, usa el tema claro por defecto
      setState(() {
        _isDarkMode = false;
      });
    }
  }

  void _toggleTheme() async {
    final animationController = _ensureThemeAnimationController();
    animationController.forward(from: 0).then((_) {
      animationController.reset();
    });
    final isDark = await _themeService.toggleTheme();
    setState(() {
      _isDarkMode = isDark;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: _isDarkMode ? ThemeMode.dark : ThemeMode.light,
      home: FutureBuilder<_BootstrapData>(
        future: _bootstrapFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          if (snapshot.hasError) {
            return Scaffold(
              body: Center(child: Text('Error al iniciar: ${snapshot.error}')),
            );
          }

          final data = _bootstrapData ?? snapshot.data!;
          _bootstrapData = data;
          _themeService = ThemeService(localDatabase: data.localDatabase);

          // Sync currency from persisted meta on first load.
          if (_currencyLocale == 'es_PE' && data.currencyLocale != 'es_PE') {
            _currencyLocale = data.currencyLocale;
            _currencySymbol = data.currencySymbol;
          }

          if (!data.onboardingDone) {
            return OnboardingPage(
              onFinish: () async {
                await data.localDatabase.setMeta('onboarding_done', '1');
                setState(() {
                  _bootstrapData = _BootstrapData(
                    localDatabase: data.localDatabase,
                    controller: data.controller,
                    apiClient: data.apiClient,
                    onboardingDone: true,
                    currencyLocale: data.currencyLocale,
                    currencySymbol: data.currencySymbol,
                    backupService: data.backupService,
                    analyticsService: data.analyticsService,
                    localizationService: data.localizationService,
                    improvedSyncService: data.improvedSyncService,
                  );
                });
              },
            );
          }

          if (_session == null) {
            return LoginPage(
              localDatabase: data.localDatabase,
              apiClient: data.apiClient,
              onAuthenticated: (session) {
                setState(() {
                  _session = session;
                });
                data.controller.syncNow();
              },
            );
          }

          _themeService = ThemeService(localDatabase: data.localDatabase);
          // Cargar preferencia de tema después de inicializar
          _loadThemePreference();
          return StorePage(
            controller: data.controller,
            localDatabase: data.localDatabase,
            storeTitle: _session!.storeName,
            currentUserDisplayName: _session!.displayName,
            isOwner: _session!.isOwner,
            currencyLocale: _currencyLocale,
            currencySymbol: _currencySymbol,
            themeService: _themeService,
            backupService: data.backupService,
            analyticsService: data.analyticsService,
            localizationService: data.localizationService,
            improvedSyncService: data.improvedSyncService,
            onLogout: () {
              setState(() {
                _session = null;
              });
            },
            onCurrencyChanged: (locale, symbol) {
              setState(() {
                _currencyLocale = locale;
                _currencySymbol = symbol;
              });
            },
            onThemeChanged: (isDark) {
              setState(() {
                _isDarkMode = isDark;
              });
            },
            onToggleTheme: _toggleTheme,
            themeAnimationController: _ensureThemeAnimationController(),
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _themeAnimationController?.dispose();
    super.dispose();
  }
}

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key, required this.onFinish});

  final Future<void> Function() onFinish;

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final PageController _pageController = PageController();
  int _index = 0;

  static const _slides = [
    (
      title: 'Bienvenido a Tiendala',
      body:
          'Registra productos, proformas y ventas con velocidad para tienda de barrio.',
      icon: Icons.storefront_outlined,
    ),
    (
      title: 'Funciona sin internet',
      body:
          'Todo se guarda primero en SQLite y se sincroniza cuando vuelva la conexion.',
      icon: Icons.cloud_sync_outlined,
    ),
    (
      title: 'Listo para operar rapido',
      body:
          'Busca, escanea codigo de barras, genera PDF e imprime en pocos toques.',
      icon: Icons.bolt_outlined,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final lastPage = _index == _slides.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _slides.length,
                onPageChanged: (value) {
                  setState(() {
                    _index = value;
                  });
                },
                itemBuilder: (context, index) {
                  final slide = _slides[index];
                  return Padding(
                    padding: const EdgeInsets.all(24),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surface,
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: [
                          BoxShadow(
                            color: Theme.of(context).shadowColor.withOpacity(0.08),
                            blurRadius: 22,
                            offset: const Offset(0, 12),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(slide.icon,
                              size: 90,
                              color: Theme.of(context).colorScheme.primary),
                        const SizedBox(height: 24),
                        Text(
                          slide.title,
                          style: const TextStyle(
                              fontSize: 26, fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 14),
                        Text(
                          slide.body,
                          style: const TextStyle(fontSize: 16),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                    )
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  TextButton(
                    onPressed: () async {
                      await widget.onFinish();
                    },
                    child: const Text('Saltar'),
                  ),
                  const Spacer(),
                  FilledButton(
                    onPressed: () async {
                      if (lastPage) {
                        await widget.onFinish();
                        return;
                      }
                      await _pageController.nextPage(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOut,
                      );
                    },
                    child: Text(lastPage ? 'Empezar' : 'Siguiente'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({
    super.key,
    required this.localDatabase,
    required this.apiClient,
    required this.onAuthenticated,
  });

  final LocalDatabase localDatabase;
  final ApiClient apiClient;
  final ValueChanged<UserSession> onAuthenticated;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _storeController = TextEditingController();
  final _userController = TextEditingController(text: 'owner');
  final _displayNameController = TextEditingController(text: 'Owner');
  final _pinController = TextEditingController();
  bool _loading = true;
  bool _submitting = false;
  bool _hasOwner = false;
  bool _ownerMode = true;
  bool _obscurePin = true;
  int _failedAttempts = 0;
  DateTime? _lockedUntil;

  @override
  void initState() {
    super.initState();
    _loadCredentials();
  }

  Future<void> _loadCredentials() async {
    await _migrateLegacyPinIfNeeded();
    final savedStore = await widget.localDatabase.getMeta('store_login_name');
    final hasOwner = await widget.localDatabase.ownerExists();

    setState(() {
      _hasOwner = hasOwner;
      _storeController.text = savedStore ?? '';
      _ownerMode = true;
      _loading = false;
    });
  }

  Future<void> _migrateLegacyPinIfNeeded() async {
    final hasAnyUser = await widget.localDatabase.hasAnyStaffUser();
    if (hasAnyUser) {
      return;
    }

    final legacyStore = await widget.localDatabase.getMeta('store_login_name');
    final legacyPin = await widget.localDatabase.getMeta('store_login_pin');
    if ((legacyStore ?? '').isEmpty || (legacyPin ?? '').isEmpty) {
      return;
    }

    final salt = AuthSecurityService.generateSalt();
    final hash = AuthSecurityService.hashPin(pin: legacyPin!, salt: salt);
    await widget.localDatabase.createStaffUser(
      userId: 'owner',
      username: 'owner',
      displayName: 'Owner',
      role: 'owner',
      pinHash: hash,
      pinSalt: salt,
    );
  }

  bool get _isLocked {
    if (_lockedUntil == null) {
      return false;
    }
    return DateTime.now().isBefore(_lockedUntil!);
  }

  Future<void> _submit() async {
    if (_submitting) {
      return;
    }

    final storeName = _storeController.text.trim();
    final username = _userController.text.trim().toLowerCase();
    final displayName = _displayNameController.text.trim();
    final pin = _pinController.text.trim();

    if (_isLocked) {
      final wait = _lockedUntil!.difference(DateTime.now()).inSeconds;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Demasiados intentos. Espera ${wait + 1}s.')),
      );
      return;
    }

    if (storeName.isEmpty || username.isEmpty || pin.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Ingresa tienda, usuario y PIN de 4 digitos o mas.')),
      );
      return;
    }

    setState(() {
      _submitting = true;
    });

    if (!_hasOwner) {
      if (displayName.isEmpty) {
        setState(() {
          _submitting = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ingresa nombre del owner.')),
        );
        return;
      }

      // Intentar recuperar tienda existente en el servidor
      String? remoteStoreId;
      try {
        final remoteStore = await widget.apiClient.lookupStoreByName(storeName);
        if (remoteStore != null) {
          remoteStoreId = remoteStore.storeId;
        }
      } catch (_) {
        // Sin conexion o error del servidor: crear nueva tienda local
      }

      final storeId = await widget.localDatabase.getOrCreateStoreId(
        storeName,
        existingStoreId: remoteStoreId,
      );

      // Si se encontro una tienda existente, descargar productos inmediatamente
      if (remoteStoreId != null) {
        try {
          final remoteProducts =
              await widget.apiClient.pullProducts(null, storeId: storeId);
          for (final product in remoteProducts) {
            await widget.localDatabase.upsertProduct(product);
          }
        } catch (_) {
          // Si falla, los productos se descargaran en el siguiente sync
        }
      }

      final salt = AuthSecurityService.generateSalt();
      final hash = AuthSecurityService.hashPin(pin: pin, salt: salt);

      await widget.localDatabase.createStaffUser(
        userId: 'owner',
        username: username,
        displayName: displayName,
        role: 'owner',
        pinHash: hash,
        pinSalt: salt,
      );
      await widget.localDatabase.setMeta('store_login_name', storeName);
      setState(() {
        _hasOwner = true;
        _submitting = false;
      });

      widget.onAuthenticated(
        UserSession(
          storeName: storeName,
          username: username,
          displayName: displayName,
          role: 'owner',
        ),
      );
      return;
    }

    final authRecord = await widget.localDatabase.getStaffAuthRecord(username);
    if (authRecord == null) {
      _registerAuthFailure();
      setState(() {
        _submitting = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Credenciales invalidas.')),
      );
      return;
    }

    final role = authRecord['role'] as String;
    if ((_ownerMode && role != 'owner') || (!_ownerMode && role != 'worker')) {
      _registerAuthFailure();
      setState(() {
        _submitting = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Este usuario no pertenece a ese rol.')),
      );
      return;
    }

    final salt = authRecord['pin_salt'] as String;
    final expectedHash = authRecord['pin_hash'] as String;
    final ok = AuthSecurityService.verifyPin(
      pin: pin,
      salt: salt,
      expectedHash: expectedHash,
    );
    if (!ok) {
      _registerAuthFailure();
      setState(() {
        _submitting = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Credenciales invalidas.')),
      );
      return;
    }

    _failedAttempts = 0;
    _lockedUntil = null;
    await widget.localDatabase.setMeta('store_login_name', storeName);
    await widget.localDatabase.getOrCreateStoreId(storeName);
    setState(() {
      _submitting = false;
    });
    widget.onAuthenticated(
      UserSession(
        storeName: storeName,
        username: username,
        displayName: authRecord['display_name'] as String,
        role: role,
      ),
    );
  }

  void _registerAuthFailure() {
    setState(() {
      _failedAttempts += 1;
      if (_failedAttempts >= 5) {
        final lockSeconds = (_failedAttempts - 4) * 20;
        _lockedUntil = DateTime.now().add(Duration(seconds: lockSeconds));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Card(
                elevation: 10,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                clipBehavior: Clip.antiAlias,
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.lock_outline, size: 54),
                      const SizedBox(height: 10),
                      Text(
                        _hasOwner
                            ? (_ownerMode
                                ? 'Ingreso Owner'
                                : 'Ingreso Trabajador')
                            : 'Crear acceso Owner',
                        style: const TextStyle(
                            fontSize: 22, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 14),
                      if (_hasOwner)
                        SegmentedButton<bool>(
                          segments: const [
                            ButtonSegment<bool>(
                              value: true,
                              icon: Icon(Icons.admin_panel_settings_outlined),
                              label: Text('Owner'),
                            ),
                            ButtonSegment<bool>(
                              value: false,
                              icon: Icon(Icons.badge_outlined),
                              label: Text('Trabajador'),
                            ),
                          ],
                          selected: {_ownerMode},
                          onSelectionChanged: (value) {
                            setState(() {
                              _ownerMode = value.first;
                            });
                          },
                        ),
                      if (_hasOwner) const SizedBox(height: 12),
                      TextField(
                        controller: _storeController,
                        decoration: const InputDecoration(
                            labelText: 'Nombre de la tienda'),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _userController,
                        decoration: const InputDecoration(
                            labelText: 'Usuario',
                            hintText: 'ej. owner o maria'),
                      ),
                      if (!_hasOwner) ...[
                        const SizedBox(height: 10),
                        TextField(
                          controller: _displayNameController,
                          decoration: const InputDecoration(
                              labelText: 'Nombre visible del owner'),
                        ),
                      ],
                      const SizedBox(height: 10),
                      TextField(
                        controller: _pinController,
                        obscureText: _obscurePin,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'PIN',
                          suffixIcon: IconButton(
                            onPressed: () {
                              setState(() {
                                _obscurePin = !_obscurePin;
                              });
                            },
                            icon: Icon(_obscurePin
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        onPressed: (_isLocked || _submitting) ? null : _submit,
                        icon: _submitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.login),
                        label: Text(_submitting
                            ? 'Un momento...'
                            : (_hasOwner ? 'Entrar' : 'Guardar y entrar')),
                      ),
                      if (_isLocked) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Bloqueado temporalmente por intentos fallidos.',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _storeController.dispose();
    _userController.dispose();
    _displayNameController.dispose();
    _pinController.dispose();
    super.dispose();
  }
}

class StorePage extends StatefulWidget {
  const StorePage({
    super.key,
    required this.controller,
    required this.localDatabase,
    required this.storeTitle,
    required this.currentUserDisplayName,
    required this.isOwner,
    required this.currencyLocale,
    required this.currencySymbol,
    required this.themeService,
    required this.backupService,
    required this.analyticsService,
    required this.localizationService,
    required this.improvedSyncService,
    required this.onLogout,
    required this.onCurrencyChanged,
    required this.onThemeChanged,
    required this.onToggleTheme,
    required this.themeAnimationController,
  });

  final StoreController controller;
  final LocalDatabase localDatabase;
  final String storeTitle;
  final String currentUserDisplayName;
  final bool isOwner;
  final String currencyLocale;
  final String currencySymbol;
  final ThemeService themeService;
  final BackupService backupService;
  final AnalyticsService analyticsService;
  final LocalizationService localizationService;
  final ImprovedSyncService improvedSyncService;
  final VoidCallback onLogout;
  final void Function(String locale, String symbol) onCurrencyChanged;
  final ValueChanged<bool> onThemeChanged;
  final VoidCallback onToggleTheme;
  final AnimationController themeAnimationController;

  @override
  State<StorePage> createState() => _StorePageState();
}

class _StorePageState extends State<StorePage> {
  final _customerController = TextEditingController();
  final _noteController = TextEditingController();
  final _pdfService = ProformaPdfService();
  final _imageOptimizer = ImageOptimizerService();
  final _picker = ImagePicker();
  late final PageController _pageController;
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _tabIndex);
  }

  Future<String?> _scanBarcode() async {
    return showDialog<String>(
      context: context,
      barrierDismissible: true,
      builder: (context) {
        var detected = false;
        return Dialog.fullscreen(
          child: Stack(
            children: [
              MobileScanner(
                onDetect: (capture) {
                  if (detected) {
                    return;
                  }
                  if (capture.barcodes.isEmpty) {
                    return;
                  }
                  final raw = capture.barcodes.first.rawValue;
                  if (raw == null || raw.isEmpty) {
                    return;
                  }
                  detected = true;
                  Navigator.of(context).pop(raw);
                },
              ),
              Positioned(
                top: 42,
                right: 12,
                child: FilledButton.icon(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                  label: const Text('Cerrar'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final money = NumberFormat.currency(
      locale: widget.currencyLocale,
      symbol: widget.currencySymbol,
      decimalDigits: 2,
    );

    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: Text(widget.storeTitle),
            actions: [
              if (widget.controller.syncing)
                const Padding(
                  padding: EdgeInsets.only(right: 12),
                  child: Center(
                    child: SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                )
              else
                IconButton(
                  onPressed: () async {
                    await widget.controller.syncNow();
                    if (!mounted) {
                      return;
                    }
                    if (widget.controller.lastError != null) {
                      ScaffoldMessenger.of(this.context).showSnackBar(
                        SnackBar(content: Text(widget.controller.lastError!)),
                      );
                    }
                  },
                  icon: const Icon(Icons.sync),
                  tooltip: 'Sincronizar',
                ),
              AnimatedIconButton(
                onPressed: widget.onToggleTheme,
                animationController: widget.themeAnimationController,
                isDarkMode: widget.themeAnimationController.isAnimating
                    ? widget.themeAnimationController.value > 0.5
                    : false,
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert),
                tooltip: 'Más opciones',
                onSelected: (value) {
                  switch (value) {
                    case 'store_id':
                      _showStoreIdDialog(context);
                      break;
                    case 'currency':
                      _showCurrencyDialog(context);
                      break;
                    case 'tour':
                      _showAppTour();
                      break;
                    case 'workers':
                      _showWorkerManager();
                      break;
                    case 'daily_sync':
                      _syncEndOfDay();
                      break;
                    case 'analytics':
                      _showAnalytics();
                      break;
                    case 'backup':
                      _showBackupDialog();
                      break;
                    case 'language':
                      _showLanguageDialog();
                      break;
                    case 'logout':
                      widget.onLogout();
                      break;
                  }
                },
                itemBuilder: (BuildContext context) => [
                  PopupMenuItem<String>(
                    enabled: false,
                    value: 'user_header',
                    child: Text('Usuario: ${widget.currentUserDisplayName}'),
                  ),
                  const PopupMenuDivider(),
                  const PopupMenuItem<String>(
                    value: 'store_id',
                    child: Row(
                      children: [
                        Icon(Icons.store_outlined),
                        SizedBox(width: 8),
                        Text('ID de tienda'),
                      ],
                    ),
                  ),
                  const PopupMenuItem<String>(
                    value: 'currency',
                    child: Row(
                      children: [
                        Icon(Icons.tune_rounded),
                        SizedBox(width: 8),
                        Text('Moneda y configuracion'),
                      ],
                    ),
                  ),
                  const PopupMenuItem<String>(
                    value: 'tour',
                    child: Row(
                      children: [
                        Icon(Icons.help_outline),
                        SizedBox(width: 8),
                        Text('Guía de la app'),
                      ],
                    ),
                  ),
                  if (widget.isOwner)
                    const PopupMenuItem<String>(
                      value: 'workers',
                      child: Row(
                        children: [
                          Icon(Icons.group_outlined),
                          SizedBox(width: 8),
                          Text('Trabajadores'),
                        ],
                      ),
                    ),
                  if (widget.isOwner)
                    const PopupMenuItem<String>(
                      value: 'daily_sync',
                      child: Row(
                        children: [
                          Icon(Icons.upload_file_outlined),
                          SizedBox(width: 8),
                          Text('Subida diaria a Mongo'),
                        ],
                      ),
                    ),
                  const PopupMenuItem<String>(
                    value: 'analytics',
                    child: Row(
                      children: [
                        Icon(Icons.bar_chart),
                        SizedBox(width: 8),
                        Text('Reportes'),
                      ],
                    ),
                  ),
                  const PopupMenuItem<String>(
                    value: 'backup',
                    child: Row(
                      children: [
                        Icon(Icons.backup),
                        SizedBox(width: 8),
                        Text('Respaldo'),
                      ],
                    ),
                  ),
                  const PopupMenuItem<String>(
                    value: 'language',
                    child: Row(
                      children: [
                        Icon(Icons.language),
                        SizedBox(width: 8),
                        Text('Idioma'),
                      ],
                    ),
                  ),
                  const PopupMenuDivider(),
                  const PopupMenuItem<String>(
                    value: 'logout',
                    child: Row(
                      children: [
                        Icon(Icons.logout),
                        SizedBox(width: 8),
                        Text('Cerrar sesion'),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          body: PageView(
            controller: _pageController,
            onPageChanged: (index) {
              setState(() => _tabIndex = index);
            },
            children: [
              _ProductsTab(
                controller: widget.controller,
                onCreateProduct: () => _showProductDialog(context),
                money: money,
                onAddToCart: (productName) => _showAddedFeedback(productName),
              ),
              _ProformaTab(
                controller: widget.controller,
                customerController: _customerController,
                noteController: _noteController,
                money: money,
                onSave: () => _saveProforma(),
                onPrint: () => _printProforma(),
                onPdf: () => _downloadPdf(),
                onShare: () => _shareProforma(),
              ),
            ],
          ),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              boxShadow: [
                BoxShadow(
                  color: Theme.of(context).shadowColor.withOpacity(0.08),
                  blurRadius: 18,
                  offset: const Offset(0, -6),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              child: BottomNavigationBar(
                currentIndex: _tabIndex,
                onTap: (index) {
                  _pageController.animateToPage(
                    index,
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                  );
                },
                type: BottomNavigationBarType.fixed,
                backgroundColor: Theme.of(context).colorScheme.surface,
                selectedItemColor: Theme.of(context).colorScheme.primary,
                unselectedItemColor: Theme.of(context).colorScheme.onSurfaceVariant,
                items: const [
                  BottomNavigationBarItem(
                    icon: Icon(Icons.inventory_2_outlined),
                    label: 'Productos',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.receipt_long_outlined),
                    label: 'Proforma',
                  ),
                ],
              ),
            ),
          ),
          );
      },
    );
  }

  Future<void> _showProductDialog(BuildContext context) async {
    final name = TextEditingController();
    final barcode = TextEditingController();
    final price = TextEditingController();
    final stock = TextEditingController(text: '0');
    String selectedImagePath = '';
    String selectedCategory = 'Abarrotes';
    String selectedUnit = 'unidad';
    var showAdvanced = false;

    const categories = [
      'Abarrotes',
      'Aceites',
      'Granos',
      'Limpieza',
      'Bebidas',
      'General'
    ];
    const units = ['unidad', 'kg', 'litro', 'paquete'];

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            Future<void> pickPhoto(ImageSource source) async {
              final picked =
                  await _picker.pickImage(source: source, imageQuality: 100);
              if (picked == null) {
                return;
              }
              final optimizedPath =
                  await _imageOptimizer.toWebpCompressed(picked.path);
              setModalState(() {
                selectedImagePath = optimizedPath;
              });
            }

            return Container(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
              ),
              padding: EdgeInsets.only(
                left: 18,
                right: 18,
                top: 12,
                bottom: MediaQuery.of(context).viewInsets.bottom + 18,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 58,
                        height: 6,
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.outlineVariant,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Registro rapido',
                      style: Theme.of(context).textTheme.displaySmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    Text(
                      'Anade un nuevo producto al inventario',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                    const SizedBox(height: 18),
                    InkWell(
                      onTap: () => pickPhoto(ImageSource.camera),
                      borderRadius: BorderRadius.circular(24),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(26),
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .colorScheme
                              .surfaceVariant
                              .withOpacity(0.5),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: Theme.of(context).colorScheme.outline,
                            width: 2,
                            style: BorderStyle.solid,
                          ),
                        ),
                        child: Column(
                          children: [
                            if (selectedImagePath.isNotEmpty)
                              ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: Image.file(
                                  File(selectedImagePath),
                                  height: 132,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                ),
                              )
                            else
                              Container(
                                width: 76,
                                height: 76,
                                decoration: BoxDecoration(
                                  color: Theme.of(context).colorScheme.primary,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.photo_camera_outlined,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onPrimary,
                                  size: 34,
                                ),
                              ),
                            const SizedBox(height: 12),
                            Text(
                              'TOMAR FOTO DEL PRODUCTO',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelMedium
                                  ?.copyWith(
                                    color:
                                        Theme.of(context).colorScheme.primary,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.1,
                                  ),
                            ),
                            const SizedBox(height: 8),
                            TextButton.icon(
                              onPressed: () => pickPhoto(ImageSource.gallery),
                              icon: const Icon(Icons.image_outlined),
                              label: const Text('Elegir desde galeria'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: name,
                      decoration: const InputDecoration(
                        labelText: 'Nombre del producto',
                        hintText: 'Ej. Arroz Integral 1kg',
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: price,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration:
                                const InputDecoration(labelText: 'Precio (\$)'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: stock,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration:
                                const InputDecoration(labelText: 'Stock'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: selectedCategory,
                      decoration: const InputDecoration(labelText: 'Categoria'),
                      items: categories
                          .map((item) => DropdownMenuItem<String>(
                              value: item, child: Text(item)))
                          .toList(),
                      onChanged: (value) {
                        if (value == null) {
                          return;
                        }
                        setModalState(() {
                          selectedCategory = value;
                        });
                      },
                    ),
                    const SizedBox(height: 6),
                    TextButton.icon(
                      onPressed: () {
                        setModalState(() {
                          showAdvanced = !showAdvanced;
                        });
                      },
                      icon: Icon(showAdvanced ? Icons.expand_less : Icons.tune),
                      label: Text(showAdvanced
                          ? 'Ocultar opciones avanzadas'
                          : 'Mostrar codigo y unidad'),
                    ),
                    if (showAdvanced) ...[
                      TextField(
                        controller: barcode,
                        decoration: InputDecoration(
                          labelText: 'Codigo de barras',
                          suffixIcon: IconButton(
                            onPressed: () async {
                              final scanned = await _scanBarcode();
                              if (scanned == null || scanned.isEmpty) {
                                return;
                              }
                              setModalState(() {
                                barcode.text = scanned;
                              });
                            },
                            icon: const Icon(Icons.qr_code_scanner_outlined),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        initialValue: selectedUnit,
                        decoration: const InputDecoration(labelText: 'Unidad'),
                        items: units
                            .map((item) => DropdownMenuItem<String>(
                                value: item, child: Text(item)))
                            .toList(),
                        onChanged: (value) {
                          if (value == null) {
                            return;
                          }
                          setModalState(() {
                            selectedUnit = value;
                          });
                        },
                      ),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          backgroundColor: const Color(0xFF1557D6),
                        ),
                        onPressed: () async {
                          if (name.text.trim().isEmpty ||
                              price.text.trim().isEmpty) {
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              const SnackBar(
                                  content: Text(
                                      'Completa nombre y precio para continuar.')),
                            );
                            return;
                          }
                          await widget.controller.addOrUpdateProduct(
                            name: name.text.trim(),
                            category: selectedCategory,
                            barcode: barcode.text.trim(),
                            unit: selectedUnit,
                            price: double.tryParse(price.text.trim()) ?? 0,
                            stock: double.tryParse(stock.text.trim()) ?? 0,
                            imageLocalPath: selectedImagePath.isEmpty
                                ? null
                                : selectedImagePath,
                          );
                          if (!mounted) {
                            return;
                          }
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            SnackBar(
                              content: const Text(
                                  'Producto registrado correctamente'),
                              behavior: SnackBarBehavior.floating,
                              margin: const EdgeInsets.fromLTRB(12, 0, 12, 100),
                              duration: const Duration(milliseconds: 1500),
                            ),
                          );
                          Navigator.of(this.context).pop();
                        },
                        icon: const Icon(Icons.add_card_outlined),
                        label: const Text(
                          'Registrar Producto',
                          style: TextStyle(
                              fontSize: 20, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _saveProforma() async {
    try {
      await widget.controller.saveCurrentProforma(
        customerName: _customerController.text.trim(),
        note: _noteController.text.trim(),
      );
      if (!mounted) {
        return;
      }
      _customerController.clear();
      _noteController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text(
                'Proforma guardada localmente. Se sincronizara en segundo plano.')),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _printProforma() async {
    final bytes = await _pdfService.buildPdf(
      customerName: _customerController.text.trim(),
      note: _noteController.text.trim(),
      items: widget.controller.proformaItems,
      total: widget.controller.proformaTotal,
      currencyLocale: widget.currencyLocale,
      currencySymbol: widget.currencySymbol,
    );
    await Printing.layoutPdf(onLayout: (format) async => bytes);
  }

  Future<void> _downloadPdf() async {
    final bytes = await _pdfService.buildPdf(
      customerName: _customerController.text.trim(),
      note: _noteController.text.trim(),
      items: widget.controller.proformaItems,
      total: widget.controller.proformaTotal,
      currencyLocale: widget.currencyLocale,
      currencySymbol: widget.currencySymbol,
    );
    await Printing.sharePdf(bytes: bytes, filename: 'proforma_tiendala.pdf');
  }

  Future<void> _shareProforma() async {
    final bytes = await _pdfService.buildPdf(
      customerName: _customerController.text.trim(),
      note: _noteController.text.trim(),
      items: widget.controller.proformaItems,
      total: widget.controller.proformaTotal,
      currencyLocale: widget.currencyLocale,
      currencySymbol: widget.currencySymbol,
    );
    await Printing.sharePdf(bytes: bytes, filename: 'boleta_tiendala.pdf');
  }

  void _showAppTour() {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AppTourDialog(
        steps: [
          TourStep(
            title: 'Bienvenido a Tiendala',
            description:
                'Tu asistente de ventas rápido y confiable. Gestiona productos, proformas y sincroniza con la nube.',
            icon: Icons.storefront_outlined,
          ),
          TourStep(
            title: 'Catálogo de Productos',
            description:
                'Aquí puedes ver todos tus productos. Busca por nombre, filtra por categoría y añade nuevos productos.',
            icon: Icons.inventory_2_outlined,
          ),
          TourStep(
            title: 'Crear Proforma',
            description:
                'Genera cotizaciones. Selecciona productos del catálogo, especifica cantidad y guarda para sincronizar.',
            icon: Icons.receipt_long_outlined,
          ),
          TourStep(
            title: 'Reportes y Respaldos',
            description:
                'Visualiza ventas diarias, productos más vendidos, ingresos totales y respalda tus datos en la nube.',
            icon: Icons.bar_chart_outlined,
          ),
          TourStep(
            title: 'Cambiar Idioma',
            description:
                'Disponible en Español, Inglés y Portugués. Cambia el idioma según tu preferencia desde el menú.',
            icon: Icons.language_outlined,
          ),
          TourStep(
            title: 'Modo Oscuro',
            description:
                'Activa o desactiva el modo oscuro con el botón de tema en la barra superior. Perfecto para trabajar en cualquier luz.',
            icon: Icons.brightness_4_outlined,
          ),
        ],
        onComplete: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('¡Tour completado! Ya estás listo para usar Tiendala.'),
              duration: Duration(seconds: 2),
            ),
          );
        },
      ),
    );
  }

  Future<void> _syncEndOfDay() async {
    await widget.controller.syncNow();
    if (!mounted) {
      return;
    }

    if (widget.controller.lastError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('No se pudo subir: ${widget.controller.lastError}')),
      );
      return;
    }

    await widget.localDatabase.setMeta(
      'last_daily_upload_at',
      DateTime.now().toUtc().toIso8601String(),
    );
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Cierre diario sincronizado con Mongo.')),
    );
  }

  Future<void> _showWorkerManager() async {
    final displayNameCtrl = TextEditingController();
    final usernameCtrl = TextEditingController();
    final pinCtrl = TextEditingController();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheet) {
            return Container(
               decoration: BoxDecoration(
                 color: Theme.of(ctx).colorScheme.surface,
                 borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
               ),
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: FutureBuilder<List<StaffUser>>(
                future: widget.localDatabase.listWorkers(),
                builder: (context, snapshot) {
                  final workers = snapshot.data ?? const <StaffUser>[];
                  return SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                         Text(
                          'Trabajadores',
                           style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                 fontWeight: FontWeight.w800,
                               ),
                        ),
                         const SizedBox(height: 4),
                         Text(
                          'Gestiona accesos desde el celular del owner.',
                           style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                 color: Theme.of(context).colorScheme.onSurfaceVariant,
                               ),
                        ),
                        const SizedBox(height: 14),
                        ...workers.map(
                          (worker) => ListTile(
                            contentPadding: EdgeInsets.zero,
                             leading: CircleAvatar(
                               backgroundColor:
                                   Theme.of(context).colorScheme.primaryContainer,
                               child: Icon(
                                 Icons.badge_outlined,
                                 color: Theme.of(context).colorScheme.primary,
                               ),
                            ),
                            title: Text(worker.displayName),
                            subtitle: Text('@${worker.username}'),
                            trailing: IconButton(
                              onPressed: () async {
                                await widget.localDatabase
                                    .deactivateWorker(worker.userId);
                                setSheet(() {});
                              },
                              icon: const Icon(Icons.person_remove_outlined),
                              tooltip: 'Desactivar',
                            ),
                          ),
                        ),
                         Divider(
                           height: 24,
                           color: Theme.of(context).colorScheme.outlineVariant,
                         ),
                         Text(
                          'Nuevo trabajador',
                           style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                 fontWeight: FontWeight.w700,
                               ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: displayNameCtrl,
                          decoration: const InputDecoration(
                              labelText: 'Nombre visible'),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: usernameCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Usuario'),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: pinCtrl,
                          obscureText: true,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'PIN'),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: () async {
                              final displayName = displayNameCtrl.text.trim();
                              final username =
                                  usernameCtrl.text.trim().toLowerCase();
                              final pin = pinCtrl.text.trim();

                              if (displayName.isEmpty ||
                                  username.isEmpty ||
                                  pin.length < 4) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                        'Completa nombre, usuario y PIN (min 4).'),
                                  ),
                                );
                                return;
                              }

                              final existing = await widget.localDatabase
                                  .getStaffAuthRecord(username);
                              if (existing != null) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Ese usuario ya existe.'),
                                  ),
                                );
                                return;
                              }

                              final salt = AuthSecurityService.generateSalt();
                              final hash = AuthSecurityService.hashPin(
                                  pin: pin, salt: salt);
                              await widget.localDatabase.createStaffUser(
                                userId:
                                    'worker_${DateTime.now().microsecondsSinceEpoch}',
                                username: username,
                                displayName: displayName,
                                role: 'worker',
                                pinHash: hash,
                                pinSalt: salt,
                              );

                              displayNameCtrl.clear();
                              usernameCtrl.clear();
                              pinCtrl.clear();
                              setSheet(() {});
                            },
                            icon: const Icon(Icons.person_add_alt_1_outlined),
                            label: const Text('Crear trabajador'),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    );

    displayNameCtrl.dispose();
    usernameCtrl.dispose();
    pinCtrl.dispose();
  }

  Future<void> _showStoreIdDialog(BuildContext context) async {
    final storeId = await widget.localDatabase.getStoreId();
    final storeName = await widget.localDatabase.getMeta('store_login_name');

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ID de tienda'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tienda: $storeName'),
            const SizedBox(height: 12),
            const Text(
              'Usa este ID para importaciones masivas desde el backend:',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceVariant,
                borderRadius: BorderRadius.circular(8),
              ),
              child: SelectableText(
                storeId ?? '',
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  Future<void> _showCurrencyDialog(BuildContext context) async {
    var tempLocale = widget.currencyLocale;
    var tempSymbol = widget.currencySymbol;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheet) {
            return Container(
               decoration: BoxDecoration(
                 color: Theme.of(ctx).colorScheme.surface,
                 borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
               ),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 58,
                      height: 6,
                      decoration: BoxDecoration(
                         color: Theme.of(ctx).colorScheme.outlineVariant,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                   Text(
                    'Moneda',
                     style: Theme.of(context).textTheme.displaySmall?.copyWith(
                           fontWeight: FontWeight.w800,
                         ),
                  ),
                  const SizedBox(height: 4),
                   Text(
                    'Elige la moneda que se usara en precios, proformas y PDF.',
                     style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                           color: Theme.of(context).colorScheme.onSurfaceVariant,
                         ),
                  ),
                  const SizedBox(height: 16),
                  ...(_kCurrencies.map((opt) {
                    final selected = opt.locale == tempLocale;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => setSheet(() {
                          tempLocale = opt.locale;
                          tempSymbol = opt.symbol;
                        }),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                             color: selected
                               ? Theme.of(context)
                                 .colorScheme
                                 .primaryContainer
                                 .withOpacity(0.3)
                               : Theme.of(context)
                                 .colorScheme
                                 .surfaceVariant
                                 .withOpacity(0.5),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                                 color: selected
                                   ? Theme.of(context).colorScheme.primary
                                   : Theme.of(context)
                                     .colorScheme
                                     .outlineVariant,
                              width: selected ? 2 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                     color: selected
                                       ? Theme.of(context).colorScheme.primary
                                       : Theme.of(context)
                                         .colorScheme
                                         .primaryContainer,
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: Text(
                                    opt.symbol,
                                    style: TextStyle(
                                         color: selected
                                           ? Theme.of(context)
                                             .colorScheme
                                             .onPrimary
                                           : Theme.of(context)
                                             .colorScheme
                                             .primary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Text(
                                  opt.label,
                                  style: TextStyle(
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                     color: Theme.of(context)
                                       .colorScheme
                                       .onSurface,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                              if (selected)
                                 Icon(
                                   Icons.check_circle_rounded,
                                   color: Theme.of(context).colorScheme.primary,
                                 ),
                            ],
                          ),
                        ),
                      ),
                    );
                  })),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                       style: FilledButton.styleFrom(
                         padding: const EdgeInsets.symmetric(vertical: 14),
                       ),
                      onPressed: () async {
                        await widget.localDatabase
                            .setMeta('currency_locale', tempLocale);
                        await widget.localDatabase
                            .setMeta('currency_symbol', tempSymbol);
                        widget.onCurrencyChanged(tempLocale, tempSymbol);
                        if (ctx.mounted) Navigator.of(ctx).pop();
                      },
                      child: const Text(
                        'Guardar',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showAddedFeedback(String productName) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                '$productName añadido al carrito',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF0B7E4B),
        duration: const Duration(milliseconds: 1200),
        showCloseIcon: false,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 100),
      ),
    );
  }

  Future<void> _showAnalytics() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: Theme.of(context).colorScheme.surface,
            ),
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Reportes de Ventas',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(ctx).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Divider(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
                const SizedBox(height: 16),
                FutureBuilder<SalesAnalytics>(
                  future: widget.analyticsService.getSalesAnalytics(
                    startDate: DateTime.now().subtract(const Duration(days: 30)),
                    endDate: DateTime.now(),
                  ),
                  builder: (ctx, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return Text('Error: ${snapshot.error}');
                    }
                    final analytics = snapshot.data;
                    if (analytics == null) {
                      return const Text('Sin datos');
                    }
                    final money = NumberFormat.currency(
                      locale: widget.currencyLocale,
                      symbol: widget.currencySymbol,
                      decimalDigits: 2,
                    );
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _InfoCard(
                          label: 'Período',
                          value: 'Últimos 30 días',
                          icon: Icons.calendar_today_outlined,
                        ),
                        const SizedBox(height: 12),
                        _InfoCard(
                          label: 'Ingresos Totales',
                          value: money.format(analytics.totalRevenue),
                          icon: Icons.attach_money_outlined,
                        ),
                        const SizedBox(height: 12),
                        _InfoCard(
                          label: 'Total de Proformas',
                          value: '${analytics.totalProformas}',
                          icon: Icons.receipt_outlined,
                        ),
                        const SizedBox(height: 12),
                        _InfoCard(
                          label: 'Venta Promedio',
                          value: money.format(analytics.averageSaleValue),
                          icon: Icons.trending_up_outlined,
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _InfoCard({
    required String label,
    required String value,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: Theme.of(context).colorScheme.primaryContainer.withOpacity(0.3),
        border: Border.all(
          color: Theme.of(context).colorScheme.outlineVariant,
        ),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: Theme.of(context).colorScheme.primary,
            size: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurfaceVariant
                            .withOpacity(0.7),
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showBackupDialog() async {
    var isLoading = false;
    var lastBackup = await widget.backupService.getLastBackupTime();
    
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: Theme.of(context).colorScheme.surface,
            ),
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Respaldo de Datos',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(ctx).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Divider(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
                const SizedBox(height: 16),
                StatefulBuilder(
                  builder: (ctx, setState) {
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            color: Theme.of(context)
                                .colorScheme
                                .secondaryContainer
                                .withOpacity(0.3),
                            border: Border.all(
                              color: Theme.of(context).colorScheme.outlineVariant,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.cloud_sync_outlined,
                                color: Theme.of(context).colorScheme.secondary,
                                size: 24,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Estado del respaldo',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurfaceVariant
                                                .withOpacity(0.7),
                                          ),
                                    ),
                                    const SizedBox(height: 4),
                                    if (lastBackup != null)
                                      Text(
                                        DateFormat('dd/MM/yyyy HH:mm')
                                            .format(lastBackup!),
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.bold,
                                            ),
                                      )
                                    else
                                      Text(
                                        'Sin respaldos aún',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium
                                            ?.copyWith(
                                              fontStyle: FontStyle.italic,
                                            ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: isLoading
                                ? null
                                : () async {
                                    setState(() => isLoading = true);
                                    try {
                                      await widget.backupService.uploadBackup(
                                        storeName: widget.storeTitle,
                                      );
                                      lastBackup = DateTime.now();
                                      if (ctx.mounted) {
                                        ScaffoldMessenger.of(ctx)
                                            .showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              '✓ Respaldo completado exitosamente',
                                            ),
                                          ),
                                        );
                                      }
                                    } catch (e) {
                                      if (ctx.mounted) {
                                        ScaffoldMessenger.of(ctx)
                                            .showSnackBar(
                                          SnackBar(
                                            content:
                                                Text('Error al respaldar: $e'),
                                          ),
                                        );
                                      }
                                    }
                                    setState(() => isLoading = false);
                                  },
                            icon: isLoading
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.backup),
                            label: Text(
                              isLoading ? 'Respaldando...' : 'Respaldar Ahora',
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Los datos se sincronizan a la nube de forma segura y se pueden restaurar en cualquier momento.',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant
                                    .withOpacity(0.6),
                              ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showLanguageDialog() async {
    final languages = widget.localizationService.getAvailableLanguages();
    final current = await widget.localizationService.getCurrentLanguage();
    
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: Theme.of(context).colorScheme.surface,
            ),
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Selecciona tu Idioma',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(ctx).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Divider(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
                const SizedBox(height: 16),
                ...languages.map(
                  (lang) {
                    final isSelected = lang.code == current;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: InkWell(
                        onTap: () async {
                          await widget.localizationService.setLanguage(lang.code);
                          if (ctx.mounted) Navigator.of(ctx).pop();
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            color: isSelected
                                ? Theme.of(context)
                                    .colorScheme
                                    .primaryContainer
                                    .withOpacity(0.3)
                                : Theme.of(context)
                                    .colorScheme
                                    .surfaceVariant
                                    .withOpacity(0.5),
                            border: Border.all(
                              color: isSelected
                                  ? Theme.of(context).colorScheme.primary
                                  : Theme.of(context)
                                      .colorScheme
                                      .outlineVariant,
                              width: isSelected ? 2 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isSelected
                                      ? Theme.of(context).colorScheme.primary
                                      : Theme.of(context)
                                          .colorScheme
                                          .primaryContainer,
                                ),
                                child: Center(
                                  child: Text(
                                    lang.code.toUpperCase(),
                                    style: TextStyle(
                                      color: isSelected
                                          ? Colors.white
                                          : Theme.of(context)
                                              .colorScheme
                                              .primary,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  lang.name,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(
                                        fontWeight: isSelected
                                            ? FontWeight.bold
                                            : FontWeight.normal,
                                      ),
                                ),
                              ),
                              if (isSelected)
                                Icon(
                                  Icons.check_circle_rounded,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                Text(
                  'El idioma se aplicará inmediatamente en toda la aplicación.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurfaceVariant
                            .withOpacity(0.6),
                      ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _customerController.dispose();
    _noteController.dispose();
    _pageController.dispose();
    super.dispose();
  }
}

class _ProductsTab extends StatefulWidget {
  const _ProductsTab({
    required this.controller,
    required this.onCreateProduct,
    required this.money,
    required this.onAddToCart,
  });

  final StoreController controller;
  final VoidCallback onCreateProduct;
  final NumberFormat money;
  final void Function(String productName) onAddToCart;

  @override
  State<_ProductsTab> createState() => _ProductsTabState();
}

class _ProductsTabState extends State<_ProductsTab> {
  late final TextEditingController _searchController;
  String _selectedCategory = 'Todos';

  @override
  void initState() {
    super.initState();
    _searchController =
        TextEditingController(text: widget.controller.searchQuery);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final money = widget.money;
    final filteredBySearch = widget.controller.filteredProducts;

    final chips = ['Todos', ..._extractCategories(widget.controller.products)];
    final products = filteredBySearch.where((product) {
      if (_selectedCategory == 'Todos') {
        return true;
      }
      return product.category == _selectedCategory;
    }).toList();

    return Column(
      key: const ValueKey('products-tab'),
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(18, 4, 18, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Catalogo de Productos',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF121C34)),
              ),
              SizedBox(height: 4),
              Text(
                'Gestion rapida de inventario y proformas',
                style: TextStyle(fontSize: 14, color: Color(0xFF68728A)),
              ),
            ],
          ),
        ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 12),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
            boxShadow: [
              BoxShadow(
                color: Theme.of(context).shadowColor.withOpacity(0.08),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              const SizedBox(width: 4),
              Icon(
                Icons.search_rounded,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                size: 28,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: 'Buscar arroz, azucar, aceites',
                    hintStyle: TextStyle(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurfaceVariant
                          .withOpacity(0.6),
                    ),
                  ),
                  onChanged: widget.controller.setSearch,
                ),
              ),
              IconButton(
                tooltip: 'Limpiar busqueda',
                onPressed: () {
                  _searchController.clear();
                  widget.controller.setSearch('');
                },
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 48,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            scrollDirection: Axis.horizontal,
            itemCount: chips.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final chip = chips[index];
              final selected = chip == _selectedCategory;
              return ChoiceChip(
                label: Text(chip),
                selected: selected,
                onSelected: (_) {
                  setState(() {
                    _selectedCategory = chip;
                  });
                },
                selectedColor: const Color(0xFF1557D6),
                backgroundColor: const Color(0xFFDCE6F8),
                labelStyle: TextStyle(
                  color: selected ? Colors.white : const Color(0xFF162549),
                  fontWeight: FontWeight.w600,
                ),
                side: BorderSide.none,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999)),
              );
            },
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: products.isEmpty
              ? GestureDetector(
                  onTap: () => widget.controller.syncNow(),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.inventory_2_outlined,
                              size: 44, color: Color(0xFF647298)),
                          const SizedBox(height: 10),
                          Text(
                            widget.controller.products.isEmpty
                                ? 'No hay productos aun. Registra tu primer producto para verlo aqui.'
                                : 'No hay productos para "$_selectedCategory" con este termino de busqueda.',
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: () => widget.controller.syncNow(),
                  child: ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: products.length,
                    itemBuilder: (context, index) {
                final product = products[index];
                final stockLow = product.stock <= 5;

                return TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.92, end: 1),
                  duration:
                      Duration(milliseconds: 120 + (index * 25).clamp(0, 320)),
                  curve: Curves.easeOut,
                  builder: (context, value, child) =>
                      Transform.scale(scale: value, child: child),
                  child: Container(
                    margin: const EdgeInsets.fromLTRB(12, 4, 12, 10),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFD0D8E8)),
                    ),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            _ProductImage(product: product),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    product.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF0A1632)),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'SKU: ${product.barcode.isEmpty ? product.productId.substring(0, 8).toUpperCase() : product.barcode}',
                                    style: const TextStyle(
                                        fontSize: 14, color: Color(0xFF6D7489)),
                                  ),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: stockLow
                                              ? const Color(0xFFFFECEA)
                                              : const Color(0xFFD5F7E7),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          stockLow
                                              ? 'Stock bajo ${product.stock.toStringAsFixed(0)}'
                                              : 'Stock ${product.stock.toStringAsFixed(0)}',
                                          style: TextStyle(
                                            color: stockLow
                                                ? const Color(0xFFAC1D10)
                                                : const Color(0xFF0B7E4B),
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFE9F0FF),
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          product.category,
                                          style: const TextStyle(
                                              color: Color(0xFF1A459F),
                                              fontWeight: FontWeight.w600),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 46),
                          ],
                        ),
                        Positioned(
                          right: 4,
                          top: 0,
                          child: Text(
                            money.format(product.price),
                            style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF164EBE)),
                          ),
                        ),
                        Positioned(
                          right: -2,
                          bottom: -2,
                          child: Material(
                            color: const Color(0xFF1557D6),
                            shape: const CircleBorder(),
                            elevation: 4,
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () {
                                widget.controller.addToProforma(product);
                                widget.onAddToCart(product.name);
                              },
                              child: const SizedBox(
                                width: 56,
                                height: 56,
                                child: Icon(Icons.add,
                                    color: Colors.white, size: 34),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF1557D6),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: widget.onCreateProduct,
              icon: const Icon(Icons.add_box_outlined),
              label: const Text('Registro rapido de producto'),
            ),
          ),
        ),
      ],
    );
  }

  List<String> _extractCategories(List<Product> products) {
    final categories = <String>{};
    for (final product in products) {
      final normalized = product.category.trim();
      categories.add(normalized.isEmpty ? 'General' : normalized);
    }
    final sorted = categories.toList()..sort();
    return sorted;
  }
}

class _ProductImage extends StatelessWidget {
  const _ProductImage({required this.product});

  final Product product;
  static const double _size = 78;

  @override
  Widget build(BuildContext context) {
    if (product.imageLocalPath.isNotEmpty &&
        File(product.imageLocalPath).existsSync()) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Image.file(File(product.imageLocalPath),
            width: _size, height: _size, fit: BoxFit.cover),
      );
    }

    if (product.imageUrl.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Image.network(
          product.imageUrl,
          width: _size,
          height: _size,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => _placeholder(),
        ),
      );
    }

    return _placeholder();
  }

  Widget _placeholder() {
    return Container(
      width: _size,
      height: _size,
      decoration: BoxDecoration(
        color: const Color(0xFFEDF1F8),
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Icon(Icons.inventory_2_outlined, color: Color(0xFF637196)),
    );
  }
}

class _ProformaTab extends StatelessWidget {
  const _ProformaTab({
    required this.controller,
    required this.customerController,
    required this.noteController,
    required this.money,
    required this.onSave,
    required this.onPrint,
    required this.onPdf,
    required this.onShare,
  });

  final StoreController controller;
  final TextEditingController customerController;
  final TextEditingController noteController;
  final NumberFormat money;
  final VoidCallback onSave;
  final VoidCallback onPrint;
  final VoidCallback onPdf;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey('proforma-tab'),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: TextField(
            controller: customerController,
            decoration: const InputDecoration(labelText: 'Cliente (opcional)'),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: TextField(
            controller: noteController,
            decoration: const InputDecoration(labelText: 'Nota'),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: controller.proformaItems.isEmpty
              ? const Center(
                  child: Text('Agrega productos desde la pestaña de Productos'))
              : ListView.builder(
                  itemCount: controller.proformaItems.length,
                  itemBuilder: (context, index) {
                    final item = controller.proformaItems[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 5),
                      child: ListTile(
                        title: Text(item.name),
                        subtitle: Text(
                            '${money.format(item.price)} c/u • Subtotal: ${money.format(item.subtotal)}'),
                        leading: IconButton(
                          onPressed: () => controller.updateQty(
                              item.productId, item.qty - 1),
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('${item.qty}'),
                            IconButton(
                              onPressed: () => controller.updateQty(
                                  item.productId, item.qty + 1),
                              icon: const Icon(Icons.add_circle_outline),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        Container(
          width: double.infinity,
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Total: ${money.format(controller.proformaTotal)}',
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                      onPressed: onSave,
                      icon: const Icon(Icons.save_alt),
                      label: const Text('Guardar')),
                  OutlinedButton.icon(
                      onPressed: onPdf,
                      icon: const Icon(Icons.picture_as_pdf_outlined),
                      label: const Text('PDF')),
                  OutlinedButton.icon(
                      onPressed: onPrint,
                      icon: const Icon(Icons.print_outlined),
                      label: const Text('Imprimir')),
                  OutlinedButton.icon(
                      onPressed: onShare,
                      icon: const Icon(Icons.share_outlined),
                      label: const Text('Compartir')),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
