import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:optiflow/services/auth_state.dart';
import 'package:go_router/go_router.dart';
import 'package:optiflow/router/app_router.dart';
import 'package:optiflow/widgets/theme.dart';
import 'package:optiflow/widgets/theme_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final authState = AuthState();
  await authState.initialize();

  // Create the router once and reuse it. This prevents the router from being
  // recreated on every widget rebuild which can reset navigation state.
  final router = AppRouter.createRouter(authState);

  runApp(MyApp(authState: authState, router: router));
}

class MyApp extends StatelessWidget {
  final AuthState authState;
  final GoRouter router;

  const MyApp({super.key, required this.authState, required this.router});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: authState),
        ChangeNotifierProvider(
          create: (_) => ThemeProvider(),
        ), // add ThemeProvider
      ],
      child: Consumer2<AuthState, ThemeProvider>(
        builder: (context, auth, themeProvider, child) {
          return MaterialApp.router(
            title: 'MAXX NATURAL MINERAL WATER',
            debugShowCheckedModeBanner: false,
            theme: appTheme, //  light theme
            darkTheme: darkTheme, //  you define this in theme.dart
            themeMode:
                themeProvider
                    .themeMode, //  controlled by ThemeProvider. Dynamic
            routerConfig: router,
          );
        },
      ),
    );
  }
}
