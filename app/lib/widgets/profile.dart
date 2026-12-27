import 'package:flutter/material.dart';

import '../app_state.dart';
import '../themes.dart';

/// Пресеты аватаров для локального профиля Raze.
const avatarOptions = <(IconData, Color)>[
  (Icons.bolt_rounded, Color(0xFFF0653F)),
  (Icons.pets_rounded, Color(0xFF52B8D9)),
  (Icons.rocket_launch_rounded, Color(0xFFA8C96A)),
  (Icons.auto_awesome_rounded, Color(0xFFD972FF)),
  (Icons.headphones_rounded, Color(0xFFF2B84B)),
  (Icons.code_rounded, Color(0xFF3F6B5C)),
  (Icons.sports_esports_rounded, Color(0xFFE5484D)),
  (Icons.face_rounded, Color(0xFF6E8EFB)),
];

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({super.key, required this.index, this.size = 30});

  final int index;
  final double size;

  @override
  Widget build(BuildContext context) {
    final safeIdx = index.clamp(0, avatarOptions.length - 1);
    final (icon, color) = avatarOptions[safeIdx];
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 1.5),
      ),
      child: Icon(icon, size: size * 0.56, color: color),
    );
  }
}

/// Кнопка профиля в верхней панели браузера рядом с адресной строкой.
class ProfileButton extends StatelessWidget {
  const ProfileButton({super.key, this.showName = false});

  final bool showName;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = app.palette;
    final user = app.profile;

    void open() {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const ProfileScreen()),
      );
    }

    if (user == null) {
      return IconButton(
        icon: const Icon(Icons.account_circle_outlined, size: 22),
        tooltip: 'Профиль / Войти',
        color: p.text,
        visualDensity: VisualDensity.compact,
        style: IconButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        onPressed: open,
      );
    }

    return Tooltip(
      message: '${user.name}\n${user.email}',
      child: InkWell(
        onTap: open,
        borderRadius: BorderRadius.circular(99),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: showName ? 8 : 4, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ProfileAvatar(index: user.avatarIndex, size: 28),
              if (showName) ...[
                const SizedBox(width: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 110),
                  child: Text(
                    user.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: p.text,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Экран входа, регистрации и управления локальным профилем.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isRegister = false;
  bool _obscure = true;
  int _selectedAvatar = 0;
  String? _error;

  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  void _submit(AppState app) {
    final err = _isRegister
        ? app.registerProfile(
            name: _nameCtrl.text,
            email: _emailCtrl.text,
            password: _passwordCtrl.text,
            avatarIndex: _selectedAvatar,
          )
        : app.loginProfile(
            email: _emailCtrl.text,
            password: _passwordCtrl.text,
          );
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    _passwordCtrl.clear();
    setState(() => _error = null);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(_isRegister ? 'Аккаунт создан' : 'Вы вошли в профиль')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = app.palette;
    final user = app.profile;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Профиль Raze', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: user != null
                ? _SignedInView(user: user, onSignOut: app.signOut)
                : _AuthForm(
                    palette: p,
                    isRegister: _isRegister,
                    obscure: _obscure,
                    selectedAvatar: _selectedAvatar,
                    error: _error,
                    nameCtrl: _nameCtrl,
                    emailCtrl: _emailCtrl,
                    passwordCtrl: _passwordCtrl,
                    onToggleMode: (reg) => setState(() {
                      _isRegister = reg;
                      _error = null;
                    }),
                    onToggleObscure: () => setState(() => _obscure = !_obscure),
                    onPickAvatar: (i) => setState(() => _selectedAvatar = i),
                    onSubmit: () => _submit(app),
                  ),
          ),
        ),
      ),
    );
  }
}

class _AuthForm extends StatelessWidget {
  const _AuthForm({
    required this.palette,
    required this.isRegister,
    required this.obscure,
    required this.selectedAvatar,
    required this.error,
    required this.nameCtrl,
    required this.emailCtrl,
    required this.passwordCtrl,
    required this.onToggleMode,
    required this.onToggleObscure,
    required this.onPickAvatar,
    required this.onSubmit,
  });

  final RazedPalette palette;
  final bool isRegister;
  final bool obscure;
  final int selectedAvatar;
  final String? error;
  final TextEditingController nameCtrl;
  final TextEditingController emailCtrl;
  final TextEditingController passwordCtrl;
  final ValueChanged<bool> onToggleMode;
  final VoidCallback onToggleObscure;
  final ValueChanged<int> onPickAvatar;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    InputDecoration deco(String label, {String? hintText, Widget? suffix}) => InputDecoration(
          labelText: label,
          hintText: hintText,
          hintStyle: TextStyle(color: p.muted.withValues(alpha: 0.65)),
          labelStyle: TextStyle(color: p.muted),
          filled: true,
          fillColor: p.surface,
          suffixIcon: suffix,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: p.muted.withValues(alpha: 0.18)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: p.accent, width: 1.4),
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment<bool>(value: false, label: Text('Вход')),
            ButtonSegment<bool>(value: true, label: Text('Регистрация')),
          ],
          selected: {isRegister},
          onSelectionChanged: (s) => onToggleMode(s.first),
        ),
        const SizedBox(height: 24),
        if (isRegister) ...[
          Text('Выберите аватар', style: TextStyle(color: p.muted, fontSize: 13)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: [
              for (var i = 0; i < avatarOptions.length; i++)
                GestureDetector(
                  onTap: () => onPickAvatar(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selectedAvatar == i ? p.accent : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: ProfileAvatar(index: i, size: 40),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          TextField(
            controller: nameCtrl,
            textCapitalization: TextCapitalization.words,
            style: TextStyle(color: p.text),
            decoration: deco('Имя'),
          ),
          const SizedBox(height: 14),
        ],
        TextField(
          controller: emailCtrl,
          keyboardType: TextInputType.emailAddress,
          style: TextStyle(color: p.text),
          decoration: deco('Электронная почта (Email)', hintText: 'name@example.com'),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: passwordCtrl,
          obscureText: obscure,
          style: TextStyle(color: p.text),
          decoration: deco(
            'Пароль',
            suffix: IconButton(
              icon: Icon(
                obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                color: p.muted,
                size: 20,
              ),
              onPressed: onToggleObscure,
            ),
          ),
          onSubmitted: (_) => onSubmit(),
        ),
        if (error != null) ...[
          const SizedBox(height: 12),
          Text(
            error!,
            style: const TextStyle(color: Color(0xFFE5484D), fontSize: 13),
          ),
        ],
        const SizedBox(height: 20),
        FilledButton(
          onPressed: onSubmit,
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 15),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          child: Text(
            isRegister ? 'Создать аккаунт' : 'Войти',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Данные хранятся локально на устройстве. Пароль защищён солёным хешем SHA-256.',
          textAlign: TextAlign.center,
          style: TextStyle(color: p.muted, fontSize: 12),
        ),
      ],
    );
  }
}

class _SignedInView extends StatelessWidget {
  const _SignedInView({required this.user, required this.onSignOut});

  final UserProfile user;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = app.palette;

    return Column(
      children: [
        ProfileAvatar(index: user.avatarIndex, size: 84),
        const SizedBox(height: 16),
        Text(
          user.name,
          style: TextStyle(color: p.text, fontSize: 24, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text(user.email, style: TextStyle(color: p.muted, fontSize: 14)),
        const SizedBox(height: 28),
        Align(
          alignment: Alignment.centerLeft,
          child: Text('Сменить аватар', style: TextStyle(color: p.muted, fontSize: 13)),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          alignment: WrapAlignment.center,
          children: [
            for (var i = 0; i < avatarOptions.length; i++)
              GestureDetector(
                onTap: () => app.updateProfile(avatarIndex: i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: user.avatarIndex == i ? p.accent : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: ProfileAvatar(index: i, size: 42),
                ),
              ),
          ],
        ),
        const SizedBox(height: 28),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () {
              onSignOut();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Вы вышли из аккаунта')),
              );
            },
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Выйти из аккаунта'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
      ],
    );
  }
}
