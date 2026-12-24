import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/repository.dart';
import '../theme.dart';
import '../widgets/ui.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _fullName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _isSignUp = true;
  String _role = 'freelancer';
  bool _busy = false;
  bool _hidePassword = true;
  String? _error;
  String? _info;

  @override
  void dispose() {
    _fullName.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _switchMode(bool signUp) {
    if (_busy || _isSignUp == signUp) return;
    setState(() {
      _isSignUp = signUp;
      _error = null;
      _info = null;
    });
  }

  Future<void> _submit() async {
    final email = _email.text.trim().toLowerCase();
    final password = _password.text;
    if (_isSignUp && _fullName.text.trim().length < 2) {
      setState(() => _error = 'Please enter your full name.');
      return;
    }
    if (!email.contains('@') || !email.contains('.')) {
      setState(() => _error = 'Please enter a valid email address.');
      return;
    }
    if (password.length < 6) {
      setState(() => _error = 'Password must be at least 6 characters.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });
    final auth = Supabase.instance.client.auth;
    try {
      if (_isSignUp) {
        final res = await auth.signUp(
          email: email,
          password: password,
          data: {'full_name': _fullName.text.trim(), 'role': _role},
        );
        if (!mounted) return;
        if (res.session == null) {
          setState(() {
            _info = 'Account created. We sent a confirmation link to $email. '
                'Open it, then sign in here.';
            _isSignUp = false;
          });
        }
      } else {
        await auth.signInWithPassword(email: email, password: password);
      }
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const _AuthBackdrop(),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 28),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Column(
                    children: [
                      const BrandWordmark(size: 34),
                      const SizedBox(height: 12),
                      const BalancedText(
                        'Work and talent, all across Zambia.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 16, color: AppColors.textSecondary, height: 1.4),
                      ),
                      const SizedBox(height: 26),
                      SquircleBox(
                        color: AppColors.surface1,
                        radius: Squircle.xl,
                        borderColor: AppColors.border,
                        padding: const EdgeInsets.all(22),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _ModeSwitch(isSignUp: _isSignUp, onChanged: _switchMode),
                            const SizedBox(height: 22),
                            if (_isSignUp) ...[
                              AppTextField(
                                controller: _fullName,
                                label: 'Full name',
                                hint: 'e.g. Chanda Mwale',
                                prefixIcon: Icons.person_outline_rounded,
                                textInputAction: TextInputAction.next,
                                autofillHints: const [AutofillHints.name],
                              ),
                              const SizedBox(height: 16),
                            ],
                            AppTextField(
                              controller: _email,
                              label: 'Email',
                              hint: 'you@example.com',
                              prefixIcon: Icons.mail_outline_rounded,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.email],
                            ),
                            const SizedBox(height: 16),
                            AppTextField(
                              controller: _password,
                              label: 'Password',
                              hint: _isSignUp ? 'At least 6 characters' : 'Your password',
                              prefixIcon: Icons.lock_outline_rounded,
                              obscure: _hidePassword,
                              textInputAction: TextInputAction.done,
                              onSubmitted: (_) => _submit(),
                              suffix: IconButton(
                                tooltip: _hidePassword ? 'Show password' : 'Hide password',
                                onPressed: () => setState(() => _hidePassword = !_hidePassword),
                                icon: Icon(
                                  _hidePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                                  size: 20,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                            if (_isSignUp) ...[
                              const SizedBox(height: 18),
                              const Padding(
                                padding: EdgeInsets.only(left: 4, bottom: 8),
                                child: Text('I AM JOINING AS', style: AppText.label),
                              ),
                              Row(
                                children: [
                                  Expanded(
                                    child: _RoleTile(
                                      title: 'Freelancer',
                                      subtitle: 'I want to find work',
                                      icon: Icons.handyman_outlined,
                                      accent: AppColors.violet,
                                      selected: _role == 'freelancer',
                                      onTap: () => setState(() => _role = 'freelancer'),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _RoleTile(
                                      title: 'Client',
                                      subtitle: 'I want to hire',
                                      icon: Icons.work_outline_rounded,
                                      accent: AppColors.teal,
                                      selected: _role == 'client',
                                      onTap: () => setState(() => _role = 'client'),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            if (_error != null) ...[
                              const SizedBox(height: 16),
                              _Notice(text: _error!, color: AppColors.error, icon: Icons.error_outline_rounded),
                            ],
                            if (_info != null) ...[
                              const SizedBox(height: 16),
                              _Notice(text: _info!, color: AppColors.teal, icon: Icons.mark_email_read_outlined),
                            ],
                            const SizedBox(height: 22),
                            AppButton(
                              label: _isSignUp ? 'Create my account' : 'Sign in',
                              icon: _isSignUp ? Icons.arrow_forward_rounded : Icons.login_rounded,
                              loading: _busy,
                              onPressed: _submit,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        _isSignUp
                            ? 'Already have an account? Tap "Sign in" above.'
                            : 'New to ZamGigs? Tap "Create account" above.',
                        textAlign: TextAlign.center,
                        style: AppText.small,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Soft colour glows behind the auth card. Red is main, blue/violet/teal support it.
class _AuthBackdrop extends StatelessWidget {
  const _AuthBackdrop();

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Stack(
        children: [
          Container(color: AppColors.bg),
          const _Glow(color: AppColors.red, alignment: Alignment(-1.1, -0.85), size: 420, opacity: 0.30),
          const _Glow(color: AppColors.violet, alignment: Alignment(1.15, -0.55), size: 360, opacity: 0.22),
          const _Glow(color: AppColors.blue, alignment: Alignment(0.9, 0.9), size: 380, opacity: 0.18),
          const _Glow(color: AppColors.teal, alignment: Alignment(-1.0, 0.95), size: 300, opacity: 0.14),
        ],
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.color, required this.alignment, required this.size, required this.opacity});

  final Color color;
  final Alignment alignment;
  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: IgnorePointer(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [color.withValues(alpha: opacity), color.withValues(alpha: 0)],
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeSwitch extends StatelessWidget {
  const _ModeSwitch({required this.isSignUp, required this.onChanged});

  final bool isSignUp;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SquircleBox(
      color: AppColors.surface2,
      radius: Squircle.md,
      borderWidth: 0,
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          Expanded(child: _segment('Create account', !isSignUp, () => onChanged(true))),
          Expanded(child: _segment('Sign in', isSignUp, () => onChanged(false))),
        ],
      ),
    );
  }

  Widget _segment(String label, bool active, VoidCallback onTap) {
    final shape = Squircle.of(Squircle.sm, borderWidth: 0);
    return Material(
      color: active ? AppColors.red : Colors.transparent,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: active ? AppColors.white : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleTile extends StatelessWidget {
  const _RoleTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? accent.withValues(alpha: 0.16) : AppColors.surface2,
      shape: Squircle.of(Squircle.md, borderColor: selected ? accent : AppColors.border, borderWidth: selected ? 1.5 : 1),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: ShapeDecoration(
                      color: accent.withValues(alpha: 0.22),
                      shape: Squircle.plain(10),
                    ),
                    child: Icon(icon, size: 19, color: accent),
                  ),
                  const Spacer(),
                  if (selected)
                    Icon(Icons.check_circle_rounded, size: 19, color: accent),
                ],
              ),
              const SizedBox(height: 10),
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.textPrimary)),
              const SizedBox(height: 2),
              Text(subtitle, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary, height: 1.25)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.text, required this.color, required this.icon});

  final String text;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: ShapeDecoration(
        color: color.withValues(alpha: 0.12),
        shape: Squircle.of(Squircle.sm, borderColor: color.withValues(alpha: 0.45), borderWidth: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13, color: AppColors.textPrimary, height: 1.4))),
        ],
      ),
    );
  }
}
