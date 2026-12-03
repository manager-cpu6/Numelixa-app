import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../screens/app_shell.dart';

/// Shows the three-page introduction once per installation, then hands off to
/// the existing AppShell/authentication flow. Completion is persisted securely.
class LaunchGate extends StatefulWidget {
  const LaunchGate({super.key});

  @override
  State<LaunchGate> createState() => _LaunchGateState();
}

class _LaunchGateState extends State<LaunchGate> {
  static const _storage = FlutterSecureStorage();
  static const _completedKey = 'numelixa_onboarding_completed_v1';
  bool? _completed;
  int _page = 0;
  bool _transitioning = false;
  late final PageController _pages = PageController();

  static const _items = <_WelcomeContent>[
    _WelcomeContent(
      eyebrow: 'GLOBAL VIRTUAL NUMBERS',
      title: 'Quick Verification',
      description: 'Get verification codes from the services you use, in seconds.',
      icon: Icons.verified_user_rounded,
      chips: ['🇨🇦  Canada', '🇬🇧  United Kingdom', '🇺🇸  United States'],
      services: ['WhatsApp', 'Telegram'],
    ),
    _WelcomeContent(
      eyebrow: 'ONE ACCOUNT. MORE POSSIBILITIES.',
      title: 'Stay connected',
      description: 'Choose numbers for popular platforms and manage your activations in one place.',
      icon: Icons.public_rounded,
      chips: ['🇬🇧  +44', '🇺🇸  +1', '🇨🇦  +1'],
      services: ['Telegram', 'WhatsApp', 'TikTok', 'imo'],
    ),
    _WelcomeContent(
      eyebrow: 'YOUR WORLD. OUR CONNECTION.',
      title: 'Connect Without Limits',
      description: 'A faster, secure and simple way to stay connected worldwide with Numelixa.',
      icon: Icons.language_rounded,
      chips: ['Fast & reliable', 'Secure & private', 'Global coverage'],
      services: ['Global access', 'One secure account'],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadState();
  }

  Future<void> _loadState() async {
    var done = false;
    try {
      done = await _storage.read(key: _completedKey) == 'true';
    } catch (_) {
      // If secure storage is temporarily unavailable, keep onboarding usable.
    }
    if (mounted) setState(() => _completed = done);
  }

  Future<void> _advance() async {
    if (_transitioning || _page >= 2 || !_pages.hasClients) return;
    setState(() => _transitioning = true);
    try {
      await _pages.nextPage(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    } finally {
      if (mounted && _page < 2) setState(() => _transitioning = false);
    }
  }

  Future<void> _finish() async {
    if (_transitioning) return;
    setState(() => _transitioning = true);
    try {
      await _storage.write(key: _completedKey, value: 'true');
    } catch (_) {
      if (!mounted) return;
      setState(() => _transitioning = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save setup. Please try again.')),
      );
      return;
    }
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const AppShell()),
    );
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_completed == null) {
      return const Scaffold(
        backgroundColor: Color(0xFF061225),
        body: Center(child: CircularProgressIndicator(color: Color(0xFF35D6E3))),
      );
    }
    if (_completed!) return const AppShell();

    return Scaffold(
      backgroundColor: const Color(0xFF061225),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF102D58), Color(0xFF07172D), Color(0xFF030A15)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset('assets/numelixa_app_icon.webp', width: 38, height: 38),
                  const SizedBox(width: 10),
                  const Text('Numelixa', style: TextStyle(
                    color: Colors.white, fontSize: 25, fontWeight: FontWeight.w900,
                    letterSpacing: -.7,
                  )),
                ],
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pages,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _items.length,
                  onPageChanged: (value) => setState(() {
                    _page = value;
                    _transitioning = false;
                  }),
                  itemBuilder: (context, index) => _WelcomePage(content: _items[index]),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(26, 8, 26, 22),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(3, (index) => AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        margin: const EdgeInsets.symmetric(horizontal: 5),
                        width: index == _page ? 23 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: index == _page ? const Color(0xFF35D6E3) : const Color(0xFF45617F),
                          borderRadius: BorderRadius.circular(20),
                        ),
                      )),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: FilledButton(
                        onPressed: _transitioning ? null : (_page == 2 ? _finish : _advance),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF087BFF),
                          foregroundColor: Colors.white,
                          elevation: 7,
                          shadowColor: const Color(0x66358DFF),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                        ),
                        child: _transitioning && _page == 2
                            ? const SizedBox(width: 21, height: 21,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(_page == 2 ? 'Get Started' : 'Next',
                              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                            const SizedBox(width: 9),
                            Icon(_page == 2 ? Icons.arrow_forward_rounded : Icons.arrow_forward_rounded),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WelcomeContent {
  const _WelcomeContent({
    required this.eyebrow,
    required this.title,
    required this.description,
    required this.icon,
    required this.chips,
    required this.services,
  });
  final String eyebrow;
  final String title;
  final String description;
  final IconData icon;
  final List<String> chips;
  final List<String> services;
}

class _WelcomePage extends StatelessWidget {
  const _WelcomePage({required this.content});
  final _WelcomeContent content;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final compact = constraints.maxHeight < 610;
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight - 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 8),
              Container(
                height: compact ? 270 : 330,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(32),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF173E70), Color(0xFF0A2345), Color(0xFF08172D)],
                  ),
                  border: Border.all(color: const Color(0xFF285A8B)),
                  boxShadow: const [BoxShadow(color: Color(0x55328BFF), blurRadius: 30, offset: Offset(0, 14))],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned(top: 25, left: 22, child: _floatingChip(content.chips.first)),
                    Positioned(top: 74, right: 18, child: _floatingChip(content.chips.length > 1 ? content.chips[1] : '🌍  Worldwide')),
                    Positioned(bottom: 28, left: 18, child: _floatingChip(content.chips.last)),
                    Container(
                      width: compact ? 154 : 174,
                      height: compact ? 218 : 248,
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: const Color(0xFF020B19),
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(color: const Color(0xFF75C9FF), width: 2),
                        boxShadow: const [BoxShadow(color: Color(0x77358DFF), blurRadius: 28, spreadRadius: 2)],
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          gradient: const LinearGradient(colors: [Color(0xFF0D3670), Color(0xFF06172F)]),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.waves_rounded, size: 43, color: Color(0xFF35D6E3)),
                            const SizedBox(height: 9),
                            const Text('NUMELIXA', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
                            const SizedBox(height: 22),
                            Icon(content.icon, color: const Color(0xFF35D6E3), size: 45),
                            const SizedBox(height: 9),
                            const Text('Verified', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 5),
                            const Text('Your world connected', textAlign: TextAlign.center,
                              style: TextStyle(color: Color(0xFFA9C6E7), fontSize: 10)),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 18,
                      right: 22,
                      child: Container(
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: const Color(0xFF087BFF),
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: const [BoxShadow(color: Color(0x88358DFF), blurRadius: 18)],
                        ),
                        child: const Icon(Icons.verified_rounded, color: Colors.white, size: 27),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 26),
              Text(content.eyebrow, textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFF35D6E3), fontSize: 10, letterSpacing: 2, fontWeight: FontWeight.w900)),
              const SizedBox(height: 9),
              Text(content.title, textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 29, height: 1.12, fontWeight: FontWeight.w900, letterSpacing: -.8)),
              const SizedBox(height: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 330),
                child: Text(content.description, textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFFB1C5DD), fontSize: 14, height: 1.55)),
              ),
              const SizedBox(height: 17),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: content.services.map((service) => Container(
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF102A49),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: const Color(0xFF2A527A)),
                  ),
                  child: Text(service, style: const TextStyle(color: Color(0xFFD9E9FA), fontSize: 11, fontWeight: FontWeight.w700)),
                )).toList(),
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _floatingChip(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
    decoration: BoxDecoration(
      color: const Color(0xEE0B2341),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xFF3A78A8)),
    ),
    child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
  );
}
