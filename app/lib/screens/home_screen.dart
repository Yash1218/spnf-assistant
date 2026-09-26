import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../strings.dart';
import '../theme.dart';
import 'chat_screen.dart';
import 'learn_screen.dart';
import '../widgets/app_brand.dart';

/// Shell holding the two tabs.
///
/// Ask is index 0 and the default, per docs/01_Concept.md §5: the assistant is
/// available the moment the app opens, with no onboarding to get through first.
class HomeScreen extends StatefulWidget {
  final String lang;
  final ValueChanged<String> onLangChanged;

  const HomeScreen({
    super.key,
    required this.lang,
    required this.onLangChanged,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;

  /// null = not yet checked. Drives the offline banner and the chat input.
  bool? _online;

  @override
  void initState() {
    super.initState();
    _checkConnection();
  }

  Future<void> _checkConnection() async {
    final reachable = await ApiService.instance.isReachable();
    if (mounted) setState(() => _online = reachable);
  }

  @override
  Widget build(BuildContext context) {
    final s = S(widget.lang);

    return Scaffold(
      appBar: AppBar(
        leading: const Padding(padding: EdgeInsets.all(8), child: AppLogo()),
        titleSpacing: 0,
        title: Text(
          s.appName,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 20),
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          // Language toggle stays in the app bar on every screen: a user who
          // lands in the wrong language must be able to escape immediately.
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: SegmentedButton<String>(
              style: const ButtonStyle(
                visualDensity: VisualDensity.compact,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              segments: const [
                ButtonSegment(value: 'mr', label: Text('मराठी')),
                ButtonSegment(value: 'en', label: Text('EN')),
              ],
              selected: {widget.lang},
              showSelectedIcon: false,
              onSelectionChanged: (set) => widget.onLangChanged(set.first),
            ),
          ),
        ],
        bottom: _online == false
            ? PreferredSize(
                preferredSize: const Size.fromHeight(32),
                child: InkWell(
                  onTap: _checkConnection,
                  child: Container(
                    width: double.infinity,
                    color: AppTheme.warnBg,
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.cloud_off,
                            size: 16, color: AppTheme.warn),
                        const SizedBox(width: 8),
                        Text(
                          s.offlineBanner,
                          style: const TextStyle(
                            color: AppTheme.warn,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            : null,
      ),
      body: BrandWatermark(child: IndexedStack(
        index: _tab,
        children: [
          ChatScreen(
            lang: widget.lang,
            online: _online ?? true,
            onRetryConnection: _checkConnection,
            onGoToLearn: () => setState(() => _tab = 1),
          ),
          LearnScreen(lang: widget.lang),
        ],
      ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) {
          setState(() => _tab = i);
          if (i == 0) _checkConnection();
        },
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.chat_bubble_outline),
            selectedIcon: const Icon(Icons.chat_bubble),
            label: s.askTab,
          ),
          NavigationDestination(
            icon: const Icon(Icons.menu_book_outlined),
            selectedIcon: const Icon(Icons.menu_book),
            label: s.learnTab,
          ),
        ],
      ),
    );
  }
}
