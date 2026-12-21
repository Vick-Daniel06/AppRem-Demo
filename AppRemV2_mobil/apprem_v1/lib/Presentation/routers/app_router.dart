import 'package:apprem_v1/Domain/entities/remission.dart';
import 'package:apprem_v1/Presentation/blocs/clients/client_bloc.dart';
import 'package:apprem_v1/Presentation/blocs/clients/client_event.dart';
import 'package:apprem_v1/Presentation/blocs/deviceAction/device_action_bloc.dart';
import 'package:apprem_v1/Presentation/blocs/historial/historial_bloc.dart';
import 'package:apprem_v1/Presentation/blocs/historial/historial_event.dart';
import 'package:apprem_v1/Presentation/blocs/pdfGenerate/pdf_generate_bloc.dart';
import 'package:apprem_v1/Presentation/blocs/pdfGenerate/pdf_generate_event.dart';
import 'package:apprem_v1/Presentation/blocs/products/product_bloc.dart';
import 'package:apprem_v1/Presentation/blocs/products/products_event.dart';
import 'package:apprem_v1/Presentation/blocs/remissionForm/remForm_bloc.dart';
import 'package:apprem_v1/Presentation/blocs/remissionForm/remForm_event.dart';

import 'package:apprem_v1/Presentation/blocs/session/session_bloc.dart';
import 'package:apprem_v1/Presentation/blocs/session/session_event.dart';
import 'package:apprem_v1/Presentation/blocs/session/session_state.dart';
import 'package:apprem_v1/injection_container.dart' as di;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Nombres y rutas centralizadas para evitar strings mágicos en la UI
abstract final class AppRoutes {
  // Ramas principales de la barra inferior (Páginas 1-4)
  static const String home = '/home';
  static const String createRemission = '/create-remission';
  static const String search = '/search';
  static const String profile = '/profile';

  // Subrutas dentro de Search (Páginas 5-7, conservan barra inferior)
  static const String clients = '/search/clients';
  static const String products = '/search/products';
  static const String remissionsHistory = '/search/remissions';

  // Ruta raíz a pantalla completa (Página 8, oculta barra inferior)
  static const String pdfPreview = '/pdf-preview';
}

/// Argumentos tipados para navegar al visor de PDF desde cualquier pantalla
class PdfPreviewArgs {
  final Remission? remission;
  final String? remissionId;
  final String? clientLocation;

  const PdfPreviewArgs({
    this.remission,
    this.remissionId,
    this.clientLocation,
  }) : assert(
          remission != null || remissionId != null,
          'Debes enviar la entidad Remission o su remissionId.',
        );
}

class AppRouter {
  static final GlobalKey<NavigatorState> _rootNavigatorKey =
      GlobalKey<NavigatorState>(debugLabel: 'root');

  static final GoRouter router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: AppRoutes.home,
    routes: [
      // =======================================================================
      // SHELL CON BARRA INFERIOR PERSISTENTE (Páginas 1 a 7)
      // =======================================================================
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return _MainShellScaffold(navigationShell: navigationShell);
        },
        branches: [
          // -------------------------------------------------------------------
          // RAMA 0 — PÁGINA 1: HOME (Resumen negocio + CTA + últimas 10 notas)
          // -------------------------------------------------------------------
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                name: 'home',
                builder: (context, state) => BlocProvider<HistorialBloc>(
                  create: (_) =>
                      di.sl<HistorialBloc>()..add(const LoadHistoryEvent()),
                  // TODO: Reemplazar por const HomePage()
                  child: const _PlaceholderPage(
                    title: 'Inicio (Home)',
                    subtitle: 'Resumen de cuenta + botón Crear + últimas 10 remisiones',
                  ),
                ),
              ),
            ],
          ),

          // -------------------------------------------------------------------
          // RAMA 1 — PÁGINA 3: CREAR REMISIÓN (Formulario + Evidencia + Firmas)
          // -------------------------------------------------------------------
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.createRemission,
                name: 'createRemission',
                builder: (context, state) => MultiBlocProvider(
                  providers: [
                    BlocProvider<RemformBloc>(
                      create: (_) => di.sl<RemformBloc>()
                        ..add(const InitializeRemissionFormEvent()),
                    ),
                    BlocProvider<DeviceActionBloc>(
                      create: (_) => di.sl<DeviceActionBloc>(),
                    ),
                  ],
                  // TODO: Reemplazar por const CreateRemissionPage()
                  child: const _PlaceholderPage(
                    title: 'Crear Remisión',
                    subtitle: 'Cliente, productos, foto de evidencia y firmas',
                  ),
                ),
              ),
            ],
          ),

          // -------------------------------------------------------------------
          // RAMA 2 — PÁGINA 4: BUSCADOR GLOBAL + SUBRUTAS (Páginas 5, 6 y 7)
          // -------------------------------------------------------------------
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.search,
                name: 'search',
                builder: (context, state) => MultiBlocProvider(
                  providers: [
                    BlocProvider<ClientBloc>(
                      create: (_) =>
                          di.sl<ClientBloc>()..add(const LoadClientsEvent()),
                    ),
                    BlocProvider<ProductBloc>(
                      create: (_) =>
                          di.sl<ProductBloc>()..add(const LoadProductsEvent()),
                    ),
                    BlocProvider<HistorialBloc>(
                      create: (_) =>
                          di.sl<HistorialBloc>()..add(const LoadHistoryEvent()),
                    ),
                  ],
                  // TODO: Reemplazar por const SearchPage()
                  child: const _PlaceholderPage(
                    title: 'Buscar',
                    subtitle: 'Buscador global + accesos a Clientes, Productos y Remisiones',
                    showCatalogShortcuts: true,
                  ),
                ),
                routes: [
                  // PÁGINA 5: HISTORIAL / CATÁLOGO DE CLIENTES
                  GoRoute(
                    path: 'clients',
                    name: 'clients',
                    builder: (context, state) => BlocProvider<ClientBloc>(
                      create: (_) =>
                          di.sl<ClientBloc>()..add(const LoadClientsEvent()),
                      // TODO: Reemplazar por const ClientsPage()
                      child: const _PlaceholderPage(
                        title: 'Clientes',
                        subtitle: 'Listado, búsqueda local, alta, edición y Soft Delete',
                      ),
                    ),
                  ),

                  // PÁGINA 6: HISTORIAL / CATÁLOGO DE PRODUCTOS
                  GoRoute(
                    path: 'products',
                    name: 'products',
                    builder: (context, state) => BlocProvider<ProductBloc>(
                      create: (_) =>
                          di.sl<ProductBloc>()..add(const LoadProductsEvent()),
                      // TODO: Reemplazar por const ProductsPage()
                      child: const _PlaceholderPage(
                        title: 'Productos',
                        subtitle: 'Listado, búsqueda local, Unidad/Peso/Metro y Soft Delete',
                      ),
                    ),
                  ),

                  // PÁGINA 7: HISTORIAL COMPLETO DE REMISIONES
                  GoRoute(
                    path: 'remissions',
                    name: 'remissionsHistory',
                    builder: (context, state) => BlocProvider<HistorialBloc>(
                      create: (_) =>
                          di.sl<HistorialBloc>()..add(const LoadHistoryEvent()),
                      // TODO: Reemplazar por const RemissionsHistoryPage()
                      child: const _PlaceholderPage(
                        title: 'Todas las Remisiones',
                        subtitle: 'Historial completo con búsqueda y scroll infinito',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),

          // -------------------------------------------------------------------
          // RAMA 3 — PÁGINA 2: PERFIL (Account, User, Firma fija y Promote/Subs)
          // -------------------------------------------------------------------
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                name: 'profile',
                // Usa directamente el SessionBloc global provisto en main.dart
                builder: (context, state) => const _PlaceholderPage(
                  // TODO: Reemplazar por const ProfilePage()
                  title: 'Perfil y Negocio',
                  subtitle: 'Nombre empresa, logo, vendedor, firma fija y suscripción',
                ),
              ),
            ],
          ),
        ],
      ),

      // =======================================================================
      // PÁGINA 8: PREVISUALIZACIÓN Y COMPARTIR PDF (Sin barra inferior)
      // =======================================================================
      GoRoute(
        path: AppRoutes.pdfPreview,
        name: 'pdfPreview',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final args = state.extra is PdfPreviewArgs
              ? state.extra! as PdfPreviewArgs
              : null;
          final sellerName = context.read<SessionBloc>().state.user?.userName;

          return MultiBlocProvider(
            providers: [
              BlocProvider<PdfGenerateBloc>(
                create: (_) {
                  final bloc = di.sl<PdfGenerateBloc>();
                  if (args?.remission != null) {
                    bloc.add(
                      GeneratePdfPreviewEvent(
                        remission: args!.remission!,
                        clientLocation: args.clientLocation,
                        sellerName: sellerName,
                      ),
                    );
                  }
                  return bloc;
                },
              ),
              BlocProvider<HistorialBloc>(
                create: (_) {
                  final bloc = di.sl<HistorialBloc>();
                  if (args?.remission == null && args?.remissionId != null) {
                    bloc.add(LoadRemissionDetailEvent(args!.remissionId!));
                  }
                  return bloc;
                },
              ),
            ],
            // TODO: Reemplazar por PdfPreviewPage(args: args)
            child: const _PlaceholderPage(
              title: 'Vista Previa PDF',
              subtitle: 'Previsualización del comprobante y botón Compartir',
            ),
          );
        },
      ),
    ],
  );
}

// =============================================================================
// SHELL PRINCIPAL: GUARDIÁN DE SESSIONBLOC + BARRA INFERIOR DE 4 PESTAÑAS
// =============================================================================

class _MainShellScaffold extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const _MainShellScaffold({required this.navigationShell});

  void _onDestinationSelected(int index) {
    navigationShell.goBranch(
      index,
      // Si el usuario toca la pestaña ya activa (ej. estando en /search/clients),
      // regresa a la pantalla raíz de esa pestaña (/search).
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SessionBloc, SessionState>(
      builder: (context, sessionState) {
        // 1. Mientras arranca SQLite en Día 1, evita que las vistas lean account == null
        if (!sessionState.isInitialized) {
          if (sessionState.status == SessionStatus.error) {
            return Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.error_outline, size: 48),
                      const SizedBox(height: 12),
                      Text(
                        sessionState.errorMessage ??
                            'No se pudo inicializar la sesión local.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: () => context
                            .read<SessionBloc>()
                            .add(const InitializeSessionEvent()),
                        child: const Text('Reintentar'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          
      }

          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // 2. Sesión lista: pinta la rama activa + barra inferior persistente
        final isOnHome = navigationShell.currentIndex == 0;

        return PopScope(
          canPop: isOnHome,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            navigationShell.goBranch(0);
          },
          child: Scaffold(
            body: navigationShell,
            bottomNavigationBar: NavigationBar(
              selectedIndex: navigationShell.currentIndex,
              onDestinationSelected: _onDestinationSelected,
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home),
                  label: 'Inicio',
                ),
                NavigationDestination(
                  icon: Icon(Icons.add_circle_outline),
                  selectedIcon: Icon(Icons.add_circle),
                  label: 'Crear',
                ),
                NavigationDestination(
                  icon: Icon(Icons.search_outlined),
                  selectedIcon: Icon(Icons.search),
                  label: 'Buscar',
                ),
                NavigationDestination(
                  icon: Icon(Icons.person_outline),
                  selectedIcon: Icon(Icons.person),
                  label: 'Perfil',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// =============================================================================
// PLACEHOLDER TEMPORAL (Eliminar al terminar las pantallas reales)
// =============================================================================

class _PlaceholderPage extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool showCatalogShortcuts;

  const _PlaceholderPage({
    required this.title,
    required this.subtitle,
    this.showCatalogShortcuts = false,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(subtitle, textAlign: TextAlign.center),
              if (showCatalogShortcuts) ...[
                const SizedBox(height: 20),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    FilledButton.tonal(
                      onPressed: () => context.go(AppRoutes.clients),
                      child: const Text('Clientes'),
                    ),
                    FilledButton.tonal(
                      onPressed: () => context.go(AppRoutes.products),
                      child: const Text('Productos'),
                    ),
                    FilledButton.tonal(
                      onPressed: () => context.go(AppRoutes.remissionsHistory),
                      child: const Text('Remisiones'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}