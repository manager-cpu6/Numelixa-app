import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../screens/app_shell.dart';
import '../widgets/service_brand_icon.dart';

/// A one-time, photo-led introduction to Numelixa.
class LaunchGate extends StatefulWidget {
  const LaunchGate({super.key});
  @override
  State<LaunchGate> createState() => _LaunchGateState();
}

class _LaunchGateState extends State<LaunchGate> {
  static const _storage = FlutterSecureStorage();
  static const _completedKey = 'numelixa_onboarding_completed_v2';
  bool? _completed;
  int _page = 0;
  bool _transitioning = false;
  late final PageController _pages = PageController();

  static const _items = <_WelcomeContent>[
    _WelcomeContent(
      photo: 'https://images.unsplash.com/photo-1615261293927-98277f3ecf83?auto=format&fit=crop&w=1200&q=88',
      examples: ['+1', '+44', '+251'],
      title: 'Quick Verification',
      description: 'Get verification codes from the services you use, in seconds.',
      flag: '🇨🇦',
      otherFlags: ['🇬🇧', '🇺🇸'],
      number: '+1 (343) 482-1301',
      services: ['WhatsApp'],
      eyebrow: 'GLOBAL VIRTUAL NUMBERS',
    ),
    _WelcomeContent(
      photo: 'https://images.unsplash.com/photo-1659080547650-8ca2aea5531e?auto=format&fit=crop&w=1200&q=88',
      examples: ['+44', '+1', '+251'],
      title: 'Stay connected',
      description: 'Choose numbers for popular platforms and manage activations in one place.',
      flag: '🇬🇧',
      otherFlags: ['🇺🇸', '🇨🇦'],
      number: '+44 7911 123456',
      services: ['Telegram', 'WhatsApp', 'imo', 'TikTok'],
      eyebrow: 'ONE ACCOUNT. MORE POSSIBILITIES.',
    ),
    _WelcomeContent(
      photo: 'https://images.unsplash.com/photo-1649399041424-0d758fba690b?auto=format&fit=crop&w=1200&q=88',
      examples: ['+1', '+44', '+251'],
      title: 'Connect Without Limits',
      description: 'Stay connected worldwide with a faster, secure and simple Numelixa experience.',
      flag: '🌍',
      otherFlags: ['🇺🇸', '🇬🇧'],
      number: '160+ countries',
      services: ['WhatsApp', 'Telegram', 'Facebook', 'TikTok', 'imo'],
      eyebrow: 'YOUR WORLD. OUR CONNECTION.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadState();
  }

  Future<void> _loadState() async {
    var done = false;
    try { done = await _storage.read(key: _completedKey) == 'true'; } catch (_) {}
    if (!done) {
      // Preload all welcome photos before showing page one.
      try { await Future.wait(_items.map((item) => precacheImage(NetworkImage(item.photo), context))); } catch (_) {}
    }
    if (mounted) setState(() => _completed = done);
  }

  Future<void> _advance() async {
    if (_transitioning || _page >= 2 || !_pages.hasClients) return;
    setState(() => _transitioning = true);
    try {
      await _pages.nextPage(duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic);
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
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => const AppShell()));
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_completed == null) {
      return const Scaffold(backgroundColor: Color(0xFFF5F9FF),
        body: Center(child: CircularProgressIndicator(color: Color(0xFF087BFF))));
    }
    if (_completed!) return const AppShell();
    return Scaffold(
      backgroundColor: const Color(0xFF050D1C),
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 13, 22, 4),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Image.asset('assets/numelixa_app_icon.webp', width: 38, height: 38),
              const SizedBox(width: 9),
              const Text('Numelixa', style: TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.w900, letterSpacing: -.8)),
            ]),
          ),
          Expanded(child: PageView.builder(
            controller: _pages,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _items.length,
            onPageChanged: (value) => setState(() { _page = value; _transitioning = false; }),
            itemBuilder: (context, index) => _WelcomePage(content: _items[index]),
          )),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 18),
            child: Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(3, (index) =>
                AnimatedContainer(duration: const Duration(milliseconds: 180),
                  margin: const EdgeInsets.symmetric(horizontal: 5),
                  width: index == _page ? 22 : 8, height: 8,
                  decoration: BoxDecoration(color: index == _page ? const Color(0xFF087BFF) : const Color(0xFFC8D5E7), borderRadius: BorderRadius.circular(20))))),
              const SizedBox(height: 16),
              SizedBox(width: double.infinity, height: 56,
                child: FilledButton(
                  onPressed: _transitioning ? null : (_page == 2 ? _finish : _advance),
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFF087BFF), foregroundColor: Colors.white,
                    elevation: 5, shadowColor: const Color(0x443B8DFF),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
                  child: _transitioning && _page == 2
                    ? const SizedBox(width: 21, height: 21, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text(_page == 2 ? 'Get Started' : 'Next', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                        const SizedBox(width: 9), const Icon(Icons.arrow_forward_rounded),
                      ]),
                )),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _WelcomeContent {
  const _WelcomeContent({required this.photo, required this.examples, required this.title, required this.description,
    required this.flag, required this.otherFlags, required this.number, required this.services, required this.eyebrow});
  final String photo, title, description, flag, number, eyebrow;
  final List<String> examples;
  final List<String> otherFlags, services;
}

class _WelcomePage extends StatelessWidget {
  const _WelcomePage({required this.content});
  final _WelcomeContent content;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
    final compact = constraints.maxHeight < 650;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: Column(children: [
        Container(
          height: compact ? 330 : 390,
          width: double.infinity,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: const Color(0xFFDCEEFF),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: const Color(0xFFD0E2F8)),
            boxShadow: const [BoxShadow(color: Color(0x18315C9A), blurRadius: 20, offset: Offset(0, 9))],
          ),
          child: Stack(fit: StackFit.expand, children: [
            Image.network(content.photo, fit: BoxFit.cover, alignment: Alignment.center,
              errorBuilder: (_, __, ___) => const DecoratedBox(decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                  colors: [Color(0xFF0B2A54), Color(0xFF07172F)])))),
            const DecoratedBox(decoration: BoxDecoration(
              gradient: LinearGradient(begin: Alignment.centerLeft, end: Alignment.centerRight,
                colors: [Color(0x00000000), Color(0x22030A18), Color(0xBB030A18)],
                stops: [0, .48, 1]))),
            Positioned(top: 16, left: 14, child: _FlagPill(flag: content.flag)),
            Positioned(top: 70, left: 14, child: _FlagPill(flag: content.otherFlags[0])),
            Positioned(top: 124, left: 14, child: _FlagPill(flag: content.otherFlags[1])),
            Positioned(left: 12, right: 12, bottom: 14, child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
              decoration: BoxDecoration(color: Colors.white.withOpacity(.97), borderRadius: BorderRadius.circular(19),
                border: Border.all(color: const Color(0xFFB8D9FF)), boxShadow: const [BoxShadow(color: Color(0x22315C9A), blurRadius: 14, offset: Offset(0, 5))]),
              child: Row(children: [
                Container(width: 38, height: 38, alignment: Alignment.center,
                  decoration: BoxDecoration(color: const Color(0xFFE8F3FF), borderRadius: BorderRadius.circular(12)),
                  child: Text(content.flag, style: const TextStyle(fontSize: 23))),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(content.number, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Color(0xFF071B45), fontSize: 15, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 3),
                  const Text('Numelixa · Verified number', style: TextStyle(color: Color(0xFF64748B), fontSize: 10, fontWeight: FontWeight.w600)),
                ])),
                const Icon(Icons.verified_rounded, color: Color(0xFF087BFF), size: 25),
              ]),
            )),
            if (content.services.isNotEmpty)
              Positioned(top: 16, right: 13, child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
                decoration: BoxDecoration(color: Colors.white.withOpacity(.94), borderRadius: BorderRadius.circular(15),
                  boxShadow: const [BoxShadow(color: Color(0x22315C9A), blurRadius: 12)]),
                child: Column(mainAxisSize: MainAxisSize.min, children: content.services.take(3).map((name) =>
                  Padding(padding: const EdgeInsets.symmetric(vertical: 4),
                    child: ServiceBrandIcon(name: name, size: 25))).toList()),
              )),
          ]),
        ),
        const SizedBox(height: 21),
        Text(content.eyebrow, textAlign: TextAlign.center,
          style: const TextStyle(color: Color(0xFF42D8F5), fontSize: 10, letterSpacing: 1.8, fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        Text(content.title, textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white, fontSize: 29, height: 1.12, fontWeight: FontWeight.w900, letterSpacing: -.8)),
        const SizedBox(height: 9),
        ConstrainedBox(constraints: const BoxConstraints(maxWidth: 340),
          child: Text(content.description, textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFFB5C9E2), fontSize: 14, height: 1.5))),
        const SizedBox(height: 12),
        Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8,
          children: content.examples.map((code) => Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(color: const Color(0xFF10284A), borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFF2C5B8D))),
            child: Text(code, style: const TextStyle(color: Color(0xFFBDEBFF), fontSize: 12, fontWeight: FontWeight.w900)),
          )).toList()),
        const SizedBox(height: 12),
        Wrap(alignment: WrapAlignment.center, spacing: 9, runSpacing: 9,
          children: content.services.map((name) => Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30),
              border: Border.all(color: const Color(0xFFD7E5F5))),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              ServiceBrandIcon(name: name, size: 18), const SizedBox(width: 7),
              Text(name, style: const TextStyle(color: Color(0xFF102B53), fontSize: 11, fontWeight: FontWeight.w800)),
            ]),
          )).toList()),
      ]),
    );
  });
}

class _FlagPill extends StatelessWidget {
  const _FlagPill({required this.flag});
  final String flag;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(color: Colors.white.withOpacity(.96), borderRadius: BorderRadius.circular(30),
      boxShadow: const [BoxShadow(color: Color(0x22315C9A), blurRadius: 10)]),
    child: Text(flag, style: const TextStyle(fontSize: 24)),
  );
}
