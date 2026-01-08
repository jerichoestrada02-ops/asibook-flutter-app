import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../services/auth_service.dart';

// ✅ NEW: Sign up screen import
import 'signup_screen.dart';

// ✅ Use aliases to avoid class name collisions
import 'admin_dashboard.dart' as admin;
import 'client_dashboard_screen.dart' as client;

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  late final Animation<double> _t;
  late final Animation<double> _blobA;
  late final Animation<double> _blobB;

  final _email = TextEditingController();
  final _password = TextEditingController();

  final _auth = AuthService();

  bool _obscure = true;
  bool _loading = false;

  static const _c1 = Color(0xFF7C3AED);
  static const _c2 = Color(0xFFA855F7);
  static const _c3 = Color(0xFF4F46E5);
  static const _c4 = Color(0xFFDB2777);
  static const _blackA = Color(0xFF06040B);
  static const _blackB = Color(0xFF0B0614);

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat(reverse: true);

    _t = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
    _blobA = Tween<double>(begin: 0, end: 2 * math.pi).animate(
      CurvedAnimation(
        parent: _ctrl,
        curve: const Interval(0, 1, curve: Curves.linear),
      ),
    );
    _blobB = Tween<double>(begin: 2 * math.pi, end: 0).animate(
      CurvedAnimation(
        parent: _ctrl,
        curve: const Interval(0, 1, curve: Curves.linear),
      ),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Color _lerp(Color a, Color b, double t) => Color.lerp(a, b, t)!;

  List<Color> _dynamicGradientColors(double t) {
    final p1 = _lerp(_c1, _c3, (math.sin(t * math.pi) + 1) / 2);
    final p2 = _lerp(_c2, _c4, (math.cos(t * math.pi) + 1) / 2);
    return [p1, p2];
  }

  Future<void> _handleLogin() async {
    final email = _email.text.trim();
    final password = _password.text;

    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter email and password.")),
      );
      return;
    }

    setState(() => _loading = true);

    try {
      final result = await _auth.login(email: email, password: password);

      final user = (result["user"] as Map<String, dynamic>);
      // ✅ Make role check robust
      final role = (user["role"] ?? "").toString().toLowerCase().trim();

      if (!mounted) return;

      // ✅ Navigate by role
      if (role == "admin") {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            // ✅ removed "const" (fixes Not a constant expression)
            builder: (_) => admin.AdminDashboard(),
          ),
        );
      } else if (role == "client") {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => client.ClientDashboardScreen(),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Unknown user role: $role")),
        );
      }
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString().replaceFirst("Exception: ", "");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg.isEmpty ? "Login failed." : msg)),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const panel = Color(0xFF120B1F);
    const stroke = Color(0xFF2A1B3D);

    return Scaffold(
      body: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) {
          final t = _t.value;
          final colors = _dynamicGradientColors(t);

          final begin = Alignment(
            -1 + 2 * math.sin(t * math.pi * 1.0),
            -1 + 2 * math.cos(t * math.pi * 0.9),
          );
          final end = Alignment(
            1 - 2 * math.cos(t * math.pi * 0.8),
            1 - 2 * math.sin(t * math.pi * 1.1),
          );

          return Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: begin,
                end: end,
                colors: [
                  _lerp(_blackA, _blackB, 0.6),
                  _lerp(colors[0], _blackB, 0.35),
                  _lerp(colors[1], _blackA, 0.25),
                ],
                stops: const [0.0, 0.55, 1.0],
              ),
            ),
            child: Stack(
              children: [
                CustomPaint(
                  painter: _GlowBlobPainter(
                    tA: _blobA.value,
                    tB: _blobB.value,
                    a: _lerp(colors[0], Colors.white, 0.05),
                    b: _lerp(colors[1], Colors.white, 0.05),
                  ),
                  size: Size.infinite,
                ),
                SafeArea(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 18,
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: Container(
                          decoration: BoxDecoration(
                            color: panel.withOpacity(0.82),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: stroke.withOpacity(0.8)),
                            boxShadow: [
                              BoxShadow(
                                blurRadius: 40,
                                offset: const Offset(0, 18),
                                color: Colors.black.withOpacity(0.45),
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _Header(accentA: colors[0], accentB: colors[1]),
                              const SizedBox(height: 14),
                              _GlassField(
                                label: "Email",
                                hint: "you@example.com",
                                controller: _email,
                                keyboardType: TextInputType.emailAddress,
                                prefix: Icons.alternate_email_rounded,
                                accent: colors[0],
                              ),
                              const SizedBox(height: 12),
                              _GlassField(
                                label: "Password",
                                hint: "••••••••",
                                controller: _password,
                                obscureText: _obscure,
                                prefix: Icons.lock_rounded,
                                accent: colors[1],
                                suffix: IconButton(
                                  onPressed: () =>
                                      setState(() => _obscure = !_obscure),
                                  icon: Icon(
                                    _obscure
                                        ? Icons.visibility_rounded
                                        : Icons.visibility_off_rounded,
                                    color: Colors.white.withOpacity(0.85),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  _TinyPill(text: "AsiBook", color: colors[0]),
                                  TextButton(
                                    onPressed: () {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            "We’ll add Forgot Password later ✅",
                                          ),
                                        ),
                                      );
                                    },
                                    child: const Text("Forgot password?"),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              _AnimatedGradientButton(
                                loading: _loading,
                                onPressed: _loading ? null : _handleLogin,
                                a: colors[0],
                                b: colors[1],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    "No account yet?",
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.75),
                                    ),
                                  ),
                                  TextButton(
                                    // ✅ UPDATED: open SignupScreen instead of snackbar
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => const SignupScreen(),
                                        ),
                                      );
                                    },
                                    child: const Text("Create one"),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final Color accentA;
  final Color accentB;

  const _Header({required this.accentA, required this.accentB});

  @override
  Widget build(BuildContext context) {
    final titleStyle = Theme.of(context).textTheme.headlineSmall?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.2,
        );

    return Row(
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              colors: [accentA.withOpacity(0.95), accentB.withOpacity(0.95)],
            ),
            boxShadow: [
              BoxShadow(
                blurRadius: 18,
                color: accentA.withOpacity(0.35),
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: const Icon(Icons.auto_awesome_rounded, color: Colors.white),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Welcome back", style: titleStyle),
              const SizedBox(height: 4),
              Text(
                "Login to continue to AsiBook",
                style: TextStyle(color: Colors.white.withOpacity(0.70)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GlassField extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final bool obscureText;
  final TextInputType? keyboardType;
  final IconData prefix;
  final Widget? suffix;
  final Color accent;

  const _GlassField({
    required this.label,
    required this.hint,
    required this.controller,
    required this.prefix,
    required this.accent,
    this.obscureText = false,
    this.keyboardType,
    this.suffix,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withOpacity(0.25)),
        gradient: LinearGradient(
          colors: [
            Colors.white.withOpacity(0.06),
            Colors.white.withOpacity(0.03),
          ],
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: TextField(
        controller: controller,
        obscureText: obscureText,
        keyboardType: keyboardType,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          border: InputBorder.none,
          labelText: label,
          labelStyle: TextStyle(color: Colors.white.withOpacity(0.72)),
          hintText: hint,
          hintStyle: TextStyle(color: Colors.white.withOpacity(0.35)),
          prefixIcon: Icon(prefix, color: accent.withOpacity(0.95)),
          suffixIcon: suffix,
        ),
      ),
    );
  }
}

class _AnimatedGradientButton extends StatelessWidget {
  final Color a;
  final Color b;
  final bool loading;
  final VoidCallback? onPressed;

  const _AnimatedGradientButton({
    required this.a,
    required this.b,
    required this.loading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: [a.withOpacity(0.95), b.withOpacity(0.95)],
          ),
          boxShadow: [
            BoxShadow(
              blurRadius: 22,
              offset: const Offset(0, 14),
              color: a.withOpacity(0.28),
            ),
          ],
        ),
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          child: loading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text(
                  "Login",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
        ),
      ),
    );
  }
}

class _TinyPill extends StatelessWidget {
  final String text;
  final Color color;

  const _TinyPill({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.35)),
        color: Colors.white.withOpacity(0.05),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: Colors.white.withOpacity(0.8),
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

class _GlowBlobPainter extends CustomPainter {
  final double tA;
  final double tB;
  final Color a;
  final Color b;

  _GlowBlobPainter({
    required this.tA,
    required this.tB,
    required this.a,
    required this.b,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..blendMode = BlendMode.screen;

    final c1 = Offset(
      size.width * (0.25 + 0.08 * math.cos(tA)),
      size.height * (0.22 + 0.08 * math.sin(tA)),
    );
    p.shader = RadialGradient(
      colors: [a.withOpacity(0.55), Colors.transparent],
    ).createShader(Rect.fromCircle(center: c1, radius: size.width * 0.45));
    canvas.drawCircle(c1, size.width * 0.45, p);

    final c2 = Offset(
      size.width * (0.80 + 0.06 * math.sin(tB)),
      size.height * (0.72 + 0.06 * math.cos(tB)),
    );
    p.shader = RadialGradient(
      colors: [b.withOpacity(0.45), Colors.transparent],
    ).createShader(Rect.fromCircle(center: c2, radius: size.width * 0.50));
    canvas.drawCircle(c2, size.width * 0.50, p);
  }

  @override
  bool shouldRepaint(covariant _GlowBlobPainter oldDelegate) {
    return oldDelegate.tA != tA ||
        oldDelegate.tB != tB ||
        oldDelegate.a != a ||
        oldDelegate.b != b;
  }
}
