import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'screens/home_screen.dart';
import 'screens/editor_screen.dart';
import 'services/media_service.dart';
import 'services/ffmpeg_service.dart';
import 'providers/project_provider.dart';
import 'models/project.dart';

void main() {
  runApp(const VideoEditorApp());
}

class AppLifecycleHandler extends StatefulWidget {
  final Widget child;
  const AppLifecycleHandler({super.key, required this.child});

  @override
  State<AppLifecycleHandler> createState() => _AppLifecycleHandlerState();
}

class _AppLifecycleHandlerState extends State<AppLifecycleHandler> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached ||
        state == AppLifecycleState.inactive) {
      // App is going to background or closing - save current project
      _saveCurrentProject();
    }
  }

  void _saveCurrentProject() async {
    try {
      final projectProvider = context.read<ProjectProvider>();
      if (projectProvider.hasProject) {
        await projectProvider.saveProject();
        print('Project auto-saved on app lifecycle change');
      }
    } catch (e) {
      print('Error auto-saving project: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}

class VideoEditorApp extends StatelessWidget {
  const VideoEditorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ProjectProvider()),
        Provider(create: (_) => MediaService()),
        Provider(create: (_) => FFmpegService()),
      ],
      child: AppLifecycleHandler(
        child: MaterialApp(
          title: 'QCrea8 Video Editor',
          debugShowCheckedModeBanner: false,
          theme: _buildTheme(),
          home: const HomeScreen(),
          routes: {
            '/home': (context) => const HomeScreen(),
            '/editor': (context) => const EditorScreen(),
          },
          onGenerateRoute: (settings) {
            if (settings.name == '/editor') {
              final project = settings.arguments as VideoProject?;
              return MaterialPageRoute(
                builder: (context) => EditorScreen(project: project),
              );
            }
            return null;
          },
        ),
      ),
    );
  }

  ThemeData _buildTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF6C5CE7),
        brightness: Brightness.dark,
      ).copyWith(
        surface: const Color(0xFF1A1A1A),
        surfaceContainerHighest: const Color(0xFF2D2D2D),
        onSurface: Colors.white,
        primary: const Color(0xFF6C5CE7),
        secondary: const Color(0xFFA29BFE),
      ),
      scaffoldBackgroundColor: const Color(0xFF0F0F0F),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF1A1A1A),
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),
      cardTheme: const CardThemeData(
        color: Color(0xFF1A1A1A),
        elevation: 8,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF6C5CE7),
          foregroundColor: Colors.white,
          elevation: 8,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        ),
      ),
      iconTheme: const IconThemeData(
        color: Colors.white70,
        size: 24,
      ),
      textTheme: const TextTheme(
        headlineLarge: TextStyle(
          color: Colors.white,
          fontSize: 32,
          fontWeight: FontWeight.bold,
        ),
        headlineMedium: TextStyle(
          color: Colors.white,
          fontSize: 24,
          fontWeight: FontWeight.w600,
        ),
        titleLarge: TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.w500,
        ),
        titleMedium: TextStyle(
          color: Colors.white,
          fontSize: 16,
          fontWeight: FontWeight.w500,
        ),
        bodyLarge: TextStyle(
          color: Colors.white70,
          fontSize: 16,
        ),
        bodyMedium: TextStyle(
          color: Colors.white60,
          fontSize: 14,
        ),
        labelLarge: TextStyle(
          color: Colors.white,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: const Color(0xFF6C5CE7),
        inactiveTrackColor: const Color(0xFF2D2D2D),
        thumbColor: const Color(0xFF6C5CE7),
        overlayColor: const Color(0xFF6C5CE7).withValues(alpha: 0.2),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Color(0xFF1A1A1A),
        selectedItemColor: Color(0xFF6C5CE7),
        unselectedItemColor: Colors.white54,
        elevation: 16,
      ),
    );
  }
}
