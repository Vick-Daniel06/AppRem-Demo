
import 'package:apprem_v1/Presentation/blocs/session/session_bloc.dart';
import 'package:apprem_v1/Presentation/blocs/session/session_event.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'injection_container.dart' as di;
import 'package:apprem_v1/Presentation/routers/app_router.dart';

void main() async {
  // Asegura que los bindings nativos de Flutter estén listos antes de inicializar dependencias
  WidgetsFlutterBinding.ensureInitialized();
  // inicia el contenedor de dependencias
  await di.init();

  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
   return BlocProvider<SessionBloc>(
    create: (_)=> di.sl<SessionBloc>()..add(const InitializeSessionEvent()),
    child: MaterialApp.router(
      title: 'AppRemV2',
      debugShowCheckedModeBanner: false,
      
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF1E3A5F),
      ),
      routerConfig: AppRouter.router,
    ),
   );
   
  }
}
