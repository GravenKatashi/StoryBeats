import 'package:flutter/material.dart';
import 'main.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  Widget _tile(
    BuildContext context,
    String title,
    bool isDarkMode,
    VoidCallback onTap,
  ) {
    return Column(
      children: [
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 20),
          title: Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 20,
              color: isDarkMode ? Colors.white : Colors.black,
            ),
          ),
          trailing: Icon(
            Icons.arrow_forward_ios,
            size: 18,
            color: isDarkMode ? Colors.white : Colors.black,
          ),
          onTap: onTap,
        ),
        Divider(
          height: 1,
          thickness: 1,
          color: isDarkMode ? Colors.white24 : Colors.grey,
        ),
      ],
    );
  }

  void _openPage(BuildContext context, Widget page) {
    Navigator.push(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (_, __, ___) => page,
        transitionsBuilder: (_, animation, __, child) {
          final offset = Tween<Offset>(
            begin: const Offset(1, 0),
            end: Offset.zero,
          ).animate(animation);

          return SlideTransition(position: offset, child: child);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = MyApp.of(context);
    final isDarkMode = appState.isDarkMode;

    return Container(
      color: isDarkMode ? Colors.black : Colors.white,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          _tile(context, "Appearance", isDarkMode, () {
            _openPage(context, const AppearancePage());
          }),
          _tile(context, "Storage", isDarkMode, () {}),
          _tile(context, "Music", isDarkMode, () {}),
          _tile(context, "Library", isDarkMode, () {}),
          _tile(context, "About", isDarkMode, () {}),
        ],
      ),
    );
  }
}

class AppearancePage extends StatelessWidget {
  const AppearancePage({super.key});

  Widget _divider(bool isDarkMode) {
    return Divider(
      height: 1,
      thickness: 1,
      color: isDarkMode ? Colors.white24 : Colors.grey,
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = MyApp.of(context);
    final isDarkMode = appState.isDarkMode;

    return Scaffold(
      backgroundColor: isDarkMode ? Colors.black : Colors.white,

      appBar: AppBar(
        title: const Text("Appearance"),
        backgroundColor:
            isDarkMode ? Colors.grey[900] : Colors.lightBlue,
        iconTheme: const IconThemeData(color: Colors.white),
        titleTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),

      body: Column(
        children: [
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20),
            title: Text(
              "Dark Mode",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: isDarkMode ? Colors.white : Colors.black,
              ),
            ),
            trailing: Switch(
              value: appState.isDarkMode,
              onChanged: (value) {
                appState.toggleDarkMode(value);
              },
            ),
          ),
          _divider(isDarkMode),

          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20),
            title: Text(
              "Font Size",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: isDarkMode ? Colors.white : Colors.black,
              ),
            ),
            trailing: Icon(
              Icons.arrow_forward_ios,
              size: 18,
              color: isDarkMode ? Colors.white : Colors.black,
            ),
            onTap: () {
              Navigator.push(
                context,
                PageRouteBuilder(
                  transitionDuration: const Duration(milliseconds: 300),
                  pageBuilder: (_, __, ___) => const FontSizePage(),
                  transitionsBuilder: (_, animation, __, child) {
                    final offset = Tween<Offset>(
                      begin: const Offset(1, 0),
                      end: Offset.zero,
                    ).animate(animation);

                    return SlideTransition(position: offset, child: child);
                  },
                ),
              );
            },
          ),
          _divider(isDarkMode),
        ],
      ),
    );
  }
}

class FontSizePage extends StatelessWidget {
  const FontSizePage({super.key});

  Widget _option(
    BuildContext context,
    String label,
    double value,
    bool isDarkMode,
    double current,
  ) {
    final appState = MyApp.of(context);
    final selected = current == value;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      title: Text(
        label,
        style: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: isDarkMode ? Colors.white : Colors.black,
        ),
      ),
      trailing: selected
          ? const Icon(Icons.check, color: Colors.green)
          : null,
      onTap: () {
        appState.setFontScale(value);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = MyApp.of(context);
    final isDarkMode = appState.isDarkMode;
    final current = appState.fontScale;

    return Scaffold(
      backgroundColor: isDarkMode ? Colors.black : Colors.white,

      appBar: AppBar(
        title: const Text("Font Size"),
        backgroundColor:
            isDarkMode ? Colors.grey[900] : Colors.lightBlue,
        iconTheme: const IconThemeData(color: Colors.white),
        titleTextStyle: const TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),

      body: Column(
        children: [
          _option(context, "Small", 0.85, isDarkMode, current),
          Divider(color: isDarkMode ? Colors.white24 : Colors.grey),
          _option(context, "Medium (Default)", 1.0, isDarkMode, current),
          Divider(color: isDarkMode ? Colors.white24 : Colors.grey),
          _option(context, "Large", 1.15, isDarkMode, current),
        ],
      ),
    );
  }
}