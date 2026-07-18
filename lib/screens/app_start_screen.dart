import 'package:flutter/material.dart';

import '../models/auth_session.dart';
import '../services/session_storage.dart';
import 'login_screen.dart';
import 'table_list_screen.dart';

class AppStartScreen extends StatelessWidget {
  const AppStartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AuthSession?>(
      future: SessionStorage().load(),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasData) {
          return TableListScreen(session: snapshot.data!);
        }

        return const LoginScreen();
      },
    );
  }
}
