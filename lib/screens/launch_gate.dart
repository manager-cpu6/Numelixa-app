import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../screens/app_shell.dart';
import '../widgets/service_brand_icon.dart';

/// One-time, premium three-step Numelixa introduction.
class LaunchGate extends StatefulWidget {
  const LaunchGate({super.key});
  @override
  State<LaunchGate> createState() => _LaunchGateState();
}

class _LaunchGateState extends State<LaunchGate> {
  static const _storage = FlutterSecureStorage();
  static const _completedKey = 'numelixa_onboarding_completed_v2';
  static const _blue = Color(0xFF087BFF);
  bool? _completed;
  int _page = 0;
  bool _busy = false;
  late final PageController _pages = PageController();

  static const _items = <_WelcomeContent>[
    _WelcomeContent(
      title: 'Your Number. Your World.',
      eyebrow: 'GLOBAL CONNECTION, MADE SIMPLE',
      description: 'Access virtual numbers across supported countries and manage every connection in one place.',
      number: '+1 (343) 482-1301',
      country: 'Canada',
      flag: '🇨🇦',
      examples: ['+1 Canada', '+44 United Kingdom', '+1 United States'],
      services: ['WhatsApp', 'Telegram'],
      art: 0,
    ),
    _WelcomeContent(
      title: 'Everything Connected.',
      eyebrow: 'YOUR SERVICES, ONE ACCOUNT',
      description: 'Choose a country, select a service and keep your number activity organised in Numelixa.',
      number: '+44 7911 123456',
      country: 'United Kingdom',
      flag: '🇬🇧',
      examples: ['+44 United Kingdom', '+1 United States', '+1 Canada'],
      services: ['WhatsApp', 'Telegram', 'TikTok', 'imo', 'Facebook'],
      art: 1,
    ),
    _WelcomeContent(
      title: 'Your Account, Protected.',
      eyebrow: 'SECURITY THAT MOVES WITH YOU',
      description: 'A secure account experience with modern sign-in options and Numelixa Face ID when enabled.',
      number: '100+ countries',
      country: 'Global coverage',
      flag: '🌐',
      examples: ['Secure account', 'Fast activation', 'Global coverage'],
      services: ['WhatsApp', 'Telegram', 'TikTok'],
      art: 2,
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
    } catch (_) {}
    if (!done) {
      try {
        await precacheImage(const AssetImage('assets/welcome_person.webp'), context);
      } catch (_) {}
    }
    if (mounted) setState(() => _completed = done);
  }

  Future<void> _advance() async {
    if (_busy || _page >= 2 || !_pages.hasClients) return;
    setState(() => _busy = true);
    await _pages.nextPage(duration: const Duration(milliseconds: 520), curve: Curves.easeInOutCubicEmphasized);
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _finish() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await _storage.write(key: _completedKey, value: 'true');
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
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
      return const Scaffold(
        backgroundColor: Color(0xFF050D1C),
        body: Center(child: CircularProgressIndicator(color: _blue)),
      );
    }
    if (_completed!) return const AppShell();

    return Scaffold(
      backgroundColor: const Color(0xFF040B1B),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset('assets/numelixa_app_icon.webp', width: 34, height: 34),
                const SizedBox(width: 9),
                const Text('Numelixa', style: TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.w900, letterSpacing: -.7)),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: PageView.builder(
                controller: _pages,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _items.length,
                onPageChanged: (value) => setState(() { _page = value; _busy = false; }),
                itemBuilder: (context, index) => _WelcomePage(content: _items[index]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 18),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(3, (index) => AnimatedContainer(
                      duration: const Duration(milliseconds: 360), curve: Curves.easeOutCubic,
                      margin: const EdgeInsets.symmetric(horizontal: 5),
                      width: index == _page ? 24 : 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: index == _page ? const Color(0xFF26D8F2) : const Color(0xFF425674),
                        borderRadius: BorderRadius.circular(20),
                      ),
                    )),
                  ),
                  const SizedBox(height: 15),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: FilledButton(
                      onPressed: _busy ? null : (_page == 2 ? _finish : _advance),
                      style: FilledButton.styleFrom(
                        backgroundColor: _blue,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: const Color(0xFF1455A7),
                        elevation: 7,
                        shadowColor: const Color(0x663B8DFF),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                      ),
                      child: _busy
                          ? const SizedBox(width: 21, height: 21, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(_page == 2 ? 'Get Started' : 'Next', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                                const SizedBox(width: 9),
                                const Icon(Icons.arrow_forward_rounded),
                              ],
                            ),
                    ),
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

class _WelcomeContent {
  const _WelcomeContent({
    required this.title,
    required this.eyebrow,
    required this.description,
    required this.number,
    required this.country,
    required this.flag,
    required this.examples,
    required this.services,
    required this.art,
  });
  final String title, eyebrow, description, number, country, flag;
  final List<String> examples, services;
  final int art;
}

class _WelcomePage extends StatelessWidget {
  const _WelcomePage({required this.content});
  final _WelcomeContent content;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
    final compact = constraints.maxHeight < 650;
    final heroHeight = (constraints.maxHeight * (compact ? .48 : .53)).clamp(285.0, 420.0).toDouble();
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Column(
        children: [
          Container(
            height: heroHeight,
            width: double.infinity,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: const Color(0xFF1769C9), width: 1.25),
              boxShadow: const [BoxShadow(color: Color(0x55226CDB), blurRadius: 25, offset: Offset(0, 10))],
            ),
            child: _HeroArtwork(content: content),
          ),
          const SizedBox(height: 20),
          Text(content.eyebrow, textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFF39D9F4), fontSize: 10, letterSpacing: 1.65, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          Text(content.title, textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 29, height: 1.08, fontWeight: FontWeight.w900, letterSpacing: -.8)),
          const SizedBox(height: 9),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: Text(content.description, textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFFB9CBE3), fontSize: 14, height: 1.45)),
          ),
          const SizedBox(height: 13),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: content.examples.map((item) => _InfoChip(text: item)).toList(),
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: content.services.map((name) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFF10284A),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: const Color(0xFF244D7A)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                ServiceBrandIcon(name: name, size: 18),
                const SizedBox(width: 7),
                Text(name, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
              ]),
            )).toList(),
          ),
        ],
      ),
    );
  });
}

class _HeroArtwork extends StatelessWidget {
  const _HeroArtwork({required this.content});
  final _WelcomeContent content;

  @override
  Widget build(BuildContext context) {
    if (content.art == 0) {
      return Stack(fit: StackFit.expand, children: [
        Image.asset('assets/welcome_person.webp', fit: BoxFit.cover, alignment: Alignment.topCenter,
          errorBuilder: (_, __, ___) => const _ArtBackground()),
        const DecoratedBox(decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [Color(0x22030B1D), Color(0x00030B1D), Color(0xE6030B1D)],
            stops: [0, .48, 1]))),
        Positioned(top: 18, left: 16, child: _GlassTag(icon: Icons.public_rounded, text: 'GLOBAL NUMBERS')),
        Positioned(top: 18, right: 16, child: _GlassTag(icon: Icons.verified_user_rounded, text: 'VERIFIED')),
        Positioned(left: 16, right: 16, bottom: 16, child: _NumberPreview(content: content)),
      ]);
    }

    return Stack(fit: StackFit.expand, children: [
      const _ArtBackground(),
      Positioned(
        top: -55, right: -45,
        child: Container(width: 250, height: 250,
          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: const Color(0x4439CFF8), width: 1.5),
            boxShadow: const [BoxShadow(color: Color(0x55218DFF), blurRadius: 50, spreadRadius: 8)])),
      ),
      if (content.art == 1) ...[
        Positioned(top: 32, left: 0, right: 0, child: Column(children: [
          const Icon(Icons.public_rounded, size: 118, color: Color(0xFF42D7F5)),
          const SizedBox(height: 5),
          const Text('GLOBAL COVERAGE', style: TextStyle(color: Colors.white, fontSize: 14, letterSpacing: 2.1, fontWeight: FontWeight.w900)),
          const SizedBox(height: 18),
          Wrap(alignment: WrapAlignment.center, spacing: 10, children: const [
            _FlagCard(flag: '🇺🇸', label: 'USA'),
            _FlagCard(flag: '🇬🇧', label: 'UK'),
            _FlagCard(flag: '🇨🇦', label: 'Canada'),
          ]),
        ])),
        Positioned(left: 16, right: 16, bottom: 18, child: _NumberPreview(content: content)),
        Positioned(top: 215, left: 22, child: _ServiceOrb(name: 'WhatsApp')),
        Positioned(top: 215, right: 22, child: _ServiceOrb(name: 'Telegram')),
      ] else ...[
        Positioned.fill(child: _FaceScanArtwork()),
        Positioned(left: 16, right: 16, bottom: 18, child: _NumberPreview(content: content)),
      ],
    ]);
  }
}


/// Lightweight vector Face ID animation based on the supplied reference video.
/// This is onboarding artwork, not an active identity verification flow.
class _FaceScanArtwork extends StatefulWidget {
  @override
  State<_FaceScanArtwork> createState() => _FaceScanArtworkState();
}
class _FaceScanArtworkState extends State<_FaceScanArtwork> with SingleTickerProviderStateMixin {
  late final AnimationController _scan = AnimationController(vsync: this, duration: const Duration(milliseconds: 2100))..repeat();
  @override
  void dispose() { _scan.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _scan,
    builder: (context, _) => Stack(alignment: Alignment.center, children: [
      const _ArtBackground(),
      Positioned(top: -55, right: -45, child: Container(width: 250, height: 250,
        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: const Color(0x3339CFF8)),
          boxShadow: const [BoxShadow(color: Color(0x44218DFF), blurRadius: 55, spreadRadius: 8)]))),
      Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 204, height: 224,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(38),
            border: Border.all(color: const Color(0xFF35D9F3), width: 1.8),
            boxShadow: const [BoxShadow(color: Color(0x33278EFF), blurRadius: 28, spreadRadius: 2)]),
          child: ClipRRect(borderRadius: BorderRadius.circular(36), child: Stack(children: [
            const Positioned.fill(child: CustomPaint(painter: _FaceOutlinePainter())),
            Positioned(left: 10, right: 10, top: 16 + (_scan.value * 188),
              child: Container(height: 2, decoration: const BoxDecoration(color: Color(0xFF65F1FF),
                boxShadow: [BoxShadow(color: Color(0xCC35D9F3), blurRadius: 13, spreadRadius: 3)]))),
            const Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
                colors: [Color(0x001D8FFF), Color(0x222B72FF), Color(0x001D8FFF)])))),
          ]))),
        const SizedBox(height: 22),
        const Text('NUMELIXA FACE ID', style: TextStyle(color: Colors.white, fontSize: 13, letterSpacing: 2.1, fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        const Text('SECURE IDENTITY EXPERIENCE', style: TextStyle(color: Color(0xFF6FEAFF), fontSize: 9, letterSpacing: 1.5, fontWeight: FontWeight.w800)),
        const SizedBox(height: 15),
        const Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.circle, color: Color(0xFF45E4C3), size: 7), SizedBox(width: 8),
          Text('Face scan preview', style: TextStyle(color: Color(0xFFB9CBE3), fontSize: 11, fontWeight: FontWeight.w600)),
        ]),
      ]),
    ]),
  );
}
class _FaceOutlinePainter extends CustomPainter {
  const _FaceOutlinePainter();
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final face = Paint()..color = const Color(0xFF48DFF5).withOpacity(.12)..style = PaintingStyle.fill;
    final outline = Paint()..color = const Color(0xFF65DDF7).withOpacity(.85)..style = PaintingStyle.stroke..strokeWidth = 1.7;
    canvas.drawOval(Rect.fromCenter(center: center, width: 116, height: 154), face);
    canvas.drawOval(Rect.fromCenter(center: center, width: 116, height: 154), outline);
    final eyes = Paint()..color = const Color(0xFF8BF4FF)..strokeWidth = 3..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(center.dx-31,center.dy-20),Offset(center.dx-15,center.dy-20),eyes);
    canvas.drawLine(Offset(center.dx+15,center.dy-20),Offset(center.dx+31,center.dy-20),eyes);
    final details = Paint()..color = const Color(0xFF4CCDEB)..style = PaintingStyle.stroke..strokeWidth = 1.5..strokeCap = StrokeCap.round;
    final nose = Path()..moveTo(center.dx,center.dy-9)..lineTo(center.dx-4,center.dy+15)..lineTo(center.dx+5,center.dy+15);
    canvas.drawPath(nose,details);
    final mouth = Path()..moveTo(center.dx-17,center.dy+39)..quadraticBezierTo(center.dx,center.dy+49,center.dx+17,center.dy+39);
    canvas.drawPath(mouth,details);
    final corners = Paint()..color = const Color(0xFF55E8FF)..strokeWidth = 3..strokeCap = StrokeCap.round;
    const inset=17.0; const len=20.0;
    for(final p in [Offset(inset,inset),Offset(size.width-inset,inset),Offset(inset,size.height-inset),Offset(size.width-inset,size.height-inset)]) {
      final sx=p.dx<size.width/2?1.0:-1.0; final sy=p.dy<size.height/2?1.0:-1.0;
      canvas.drawLine(p,p.translate(sx*len,0),corners); canvas.drawLine(p,p.translate(0,sy*len),corners);
    }
  }
  @override
  bool shouldRepaint(covariant _FaceOutlinePainter oldDelegate) => false;
}

class _ArtBackground extends StatelessWidget {
  const _ArtBackground();
  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [Color(0xFF063C88), Color(0xFF071A43), Color(0xFF030A1B)]),
    ),
    child: Stack(children: [
      Positioned(top: 45, left: -55, child: _GlowCircle(size: 180)),
      Positioned(bottom: 65, right: -65, child: _GlowCircle(size: 210)),
    ]),
  );
}

class _GlowCircle extends StatelessWidget {
  const _GlowCircle({required this.size});
  final double size;
  @override
  Widget build(BuildContext context) => Container(width: size, height: size,
    decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0x2226B9FF),
      boxShadow: const [BoxShadow(color: Color(0x5526B9FF), blurRadius: 65, spreadRadius: 15)]));
}

class _NumberPreview extends StatelessWidget {
  const _NumberPreview({required this.content});
  final _WelcomeContent content;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
    decoration: BoxDecoration(color: const Color(0xF8FFFFFF), borderRadius: BorderRadius.circular(19),
      border: Border.all(color: const Color(0xFFB9E7FF)), boxShadow: const [BoxShadow(color: Color(0x4421A8FF), blurRadius: 18)]),
    child: Row(children: [
      Container(width: 42, height: 42, alignment: Alignment.center,
        decoration: BoxDecoration(color: const Color(0xFFEAF5FF), borderRadius: BorderRadius.circular(13)),
        child: Text(content.flag, style: const TextStyle(fontSize: 25))),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(content.number, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Color(0xFF071B45), fontSize: 15, fontWeight: FontWeight.w900)),
        const SizedBox(height: 3),
        Text(content.country, style: const TextStyle(color: Color(0xFF5C6D83), fontSize: 11, fontWeight: FontWeight.w700)),
      ])),
      const Icon(Icons.verified_rounded, color: Color(0xFF087BFF), size: 25),
    ]),
  );
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
    decoration: BoxDecoration(color: const Color(0xFF10284A), borderRadius: BorderRadius.circular(22),
      border: Border.all(color: const Color(0xFF2C5B8D))),
    child: Text(text, style: const TextStyle(color: Color(0xFFBDEBFF), fontSize: 11, fontWeight: FontWeight.w800)),
  );
}

class _GlassTag extends StatelessWidget {
  const _GlassTag({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    decoration: BoxDecoration(color: const Color(0xB90A1A36), borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0x5539D9F4))),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, color: const Color(0xFF4ADBF4), size: 15),
      const SizedBox(width: 6),
      Text(text, style: const TextStyle(color: Colors.white, fontSize: 9, letterSpacing: 1, fontWeight: FontWeight.w900)),
    ]),
  );
}

class _FlagCard extends StatelessWidget {
  const _FlagCard({required this.flag, required this.label});
  final String flag, label;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(color: const Color(0xCC10284A), borderRadius: BorderRadius.circular(15),
      border: Border.all(color: const Color(0x5539D9F4))),
    child: Column(children: [
      Text(flag, style: const TextStyle(fontSize: 28)),
      const SizedBox(height: 4),
      Text(label, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800)),
    ]),
  );
}

class _ServiceOrb extends StatelessWidget {
  const _ServiceOrb({required this.name});
  final String name;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(9),
    decoration: BoxDecoration(color: const Color(0xDDFFFFFF), shape: BoxShape.circle,
      boxShadow: const [BoxShadow(color: Color(0x6633BFFF), blurRadius: 18)]),
    child: ServiceBrandIcon(name: name, size: 29),
  );
}

class _BenefitLine extends StatelessWidget {
  const _BenefitLine({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(icon, color: const Color(0xFF43DDF5), size: 18),
      const SizedBox(width: 9),
      Text(text, style: const TextStyle(color: Color(0xFFE2F2FF), fontSize: 12, fontWeight: FontWeight.w700)),
    ]),
  );
}
