import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_state.dart';
import '../themes.dart';

/// Пресеты аватаров для профиля Raze.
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
  const ProfileAvatar({
    super.key,
    required this.index,
    this.customAvatarBase64,
    this.size = 30,
  });

  final int index;
  final String? customAvatarBase64;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (customAvatarBase64 != null && customAvatarBase64!.isNotEmpty) {
      try {
        final bytes = base64Decode(customAvatarBase64!);
        return ClipOval(
          child: Image.memory(
            bytes,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _preset(),
          ),
        );
      } catch (_) {
        return _preset();
      }
    }
    return _preset();
  }

  Widget _preset() {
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

Future<String?> _pickCustomAvatarBase64(BuildContext context) async {
  try {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return null;
    final file = result.files.first;
    final bytes = file.bytes;
    if (bytes == null || bytes.isEmpty) return null;
    if (bytes.length > 2 * 1024 * 1024) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Файл слишком большой (максимум 2 МБ).')),
        );
      }
      return null;
    }
    return base64Encode(bytes);
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось открыть изображение с устройства.')),
      );
    }
    return null;
  }
}

/// Кнопка профиля в правом верхнем углу: после входа отображает только круглую аватарку без имени.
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
          padding: const EdgeInsets.all(4),
          child: ProfileAvatar(
            index: user.avatarIndex,
            customAvatarBase64: user.customAvatarBase64,
            size: 28,
          ),
        ),
      ),
    );
  }
}

/// Экран входа, регистрации с 6-значным кодом, OAuth (Google / Mail.ru) и управления профилем.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isRegister = false;
  bool _awaitingCode = false;
  bool _busy = false;
  bool _obscure = true;
  int _selectedAvatar = 0;
  String? _customAvatarBase64;
  String? _pendingEmail;
  String? _error;
  String? _info;

  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit(AppState app) async {
    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });

    if (_awaitingCode && _pendingEmail != null) {
      final err = await app.verifyEmailCode(email: _pendingEmail!, code: _codeCtrl.text);
      if (!mounted) return;
      setState(() {
        _busy = false;
        if (err != null) {
          _error = err;
        } else {
          _awaitingCode = false;
          _codeCtrl.clear();
          _passwordCtrl.clear();
        }
      });
      if (err == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Email подтверждён. Вы вошли в профиль!')),
        );
      }
      return;
    }

    if (_isRegister) {
      final err = await app.registerProfile(
        name: _nameCtrl.text,
        email: _emailCtrl.text,
        password: _passwordCtrl.text,
        avatarIndex: _selectedAvatar,
        customAvatarBase64: _customAvatarBase64,
      );
      if (!mounted) return;
      setState(() {
        _busy = false;
        if (err != null) {
          _error = err;
        } else {
          _pendingEmail = _emailCtrl.text.trim().toLowerCase();
          _awaitingCode = true;
          _info = '6-значный код отправлен на $_pendingEmail.';
        }
      });
      return;
    }

    final err = app.loginProfile(
      email: _emailCtrl.text,
      password: _passwordCtrl.text,
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (err != null) {
        _error = err;
        if (err.contains('не подтверждён')) {
          _pendingEmail = _emailCtrl.text.trim().toLowerCase();
          _awaitingCode = true;
        }
      }
    });
    if (err == null) {
      _passwordCtrl.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Вы вошли в профиль')),
      );
    }
  }

  Future<void> _oauthSignIn(AppState app, String provider) async {
    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });
    final uri = await app.fetchOAuthUrl(provider);
    if (!mounted) return;
    setState(() => _busy = false);
    if (uri == null) {
      final label = provider == 'google' ? 'Google' : 'Mail.ru';
      setState(() {
        _error = 'OAuth $label не настроен. Задайте --dart-define=AUTH_API_URL=https://... и ключи провайдера на сервере.';
      });
      return;
    }
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _resendCode(AppState app) async {
    final targetEmail = _pendingEmail ?? _emailCtrl.text.trim();
    final err = await app.resendVerificationCode(targetEmail);
    if (!mounted) return;
    setState(() {
      _error = err;
      _info = err == null ? 'Новый 6-значный код отправлен.' : null;
    });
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
                    awaitingCode: _awaitingCode,
                    busy: _busy,
                    obscure: _obscure,
                    selectedAvatar: _selectedAvatar,
                    customAvatarBase64: _customAvatarBase64,
                    pendingEmail: _pendingEmail,
                    error: _error,
                    info: _info,
                    nameCtrl: _nameCtrl,
                    emailCtrl: _emailCtrl,
                    passwordCtrl: _passwordCtrl,
                    codeCtrl: _codeCtrl,
                    onToggleMode: (reg) => setState(() {
                      _isRegister = reg;
                      _awaitingCode = false;
                      _error = null;
                      _info = null;
                    }),
                    onToggleObscure: () => setState(() => _obscure = !_obscure),
                    onPickAvatar: (i) => setState(() {
                      _selectedAvatar = i;
                      _customAvatarBase64 = null;
                    }),
                    onUploadAvatar: () async {
                      final b64 = await _pickCustomAvatarBase64(context);
                      if (b64 != null && mounted) {
                        setState(() => _customAvatarBase64 = b64);
                      }
                    },
                    onOAuthGoogle: () => _oauthSignIn(app, 'google'),
                    onOAuthMailRu: () => _oauthSignIn(app, 'mailru'),
                    onResendCode: () => _resendCode(app),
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
    required this.awaitingCode,
    required this.busy,
    required this.obscure,
    required this.selectedAvatar,
    required this.customAvatarBase64,
    required this.pendingEmail,
    required this.error,
    required this.info,
    required this.nameCtrl,
    required this.emailCtrl,
    required this.passwordCtrl,
    required this.codeCtrl,
    required this.onToggleMode,
    required this.onToggleObscure,
    required this.onPickAvatar,
    required this.onUploadAvatar,
    required this.onOAuthGoogle,
    required this.onOAuthMailRu,
    required this.onResendCode,
    required this.onSubmit,
  });

  final RazedPalette palette;
  final bool isRegister;
  final bool awaitingCode;
  final bool busy;
  final bool obscure;
  final int selectedAvatar;
  final String? customAvatarBase64;
  final String? pendingEmail;
  final String? error;
  final String? info;
  final TextEditingController nameCtrl;
  final TextEditingController emailCtrl;
  final TextEditingController passwordCtrl;
  final TextEditingController codeCtrl;
  final ValueChanged<bool> onToggleMode;
  final VoidCallback onToggleObscure;
  final ValueChanged<int> onPickAvatar;
  final VoidCallback onUploadAvatar;
  final VoidCallback onOAuthGoogle;
  final VoidCallback onOAuthMailRu;
  final VoidCallback onResendCode;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    InputDecoration deco(String label, {Widget? suffix}) => InputDecoration(
          labelText: label,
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
        // Кнопки OAuth: Google и Mail.ru
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: busy ? null : onOAuthGoogle,
                icon: const Icon(Icons.login_rounded, size: 18),
                label: const Text('Google', overflow: TextOverflow.ellipsis),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: busy ? null : onOAuthMailRu,
                icon: const Icon(Icons.mail_outline_rounded, size: 18),
                label: const Text('Mail.ru', overflow: TextOverflow.ellipsis),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          'или по email с подтверждением 6-значного кода',
          textAlign: TextAlign.center,
          style: TextStyle(color: p.muted, fontSize: 12),
        ),
        const SizedBox(height: 14),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment<bool>(value: false, label: Text('Вход')),
            ButtonSegment<bool>(value: true, label: Text('Регистрация')),
          ],
          selected: {isRegister || awaitingCode},
          onSelectionChanged: (s) => onToggleMode(s.first),
        ),
        const SizedBox(height: 20),
        if (awaitingCode) ...[
          Text(
            'Введите 6-значный код, отправленный на ${pendingEmail ?? emailCtrl.text}. Без подтверждения вход заблокирован.',
            style: TextStyle(color: p.muted, fontSize: 13),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: codeCtrl,
            keyboardType: TextInputType.number,
            maxLength: 6,
            textAlign: TextAlign.center,
            style: TextStyle(color: p.text, fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: 8),
            decoration: deco('6-значный код'),
            onSubmitted: (_) => onSubmit(),
          ),
          TextButton(
            onPressed: busy ? null : onResendCode,
            child: const Text('Отправить код повторно'),
          ),
        ] else ...[
          if (isRegister) ...[
            Text('Выберите аватар или загрузите фото', style: TextStyle(color: p.muted, fontSize: 13)),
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
                          color: customAvatarBase64 == null && selectedAvatar == i
                              ? p.accent
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: ProfileAvatar(index: i, size: 40),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: onUploadAvatar,
              icon: const Icon(Icons.upload_rounded, size: 18),
              label: Text(customAvatarBase64 == null ? 'Загрузить фото с устройства' : 'Фото выбрано (заменить)'),
            ),
            const SizedBox(height: 14),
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
            decoration: deco('Email'),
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
        ],
        if (info != null) ...[
          const SizedBox(height: 12),
          Text(info!, style: TextStyle(color: p.accent, fontSize: 13)),
        ],
        if (error != null) ...[
          const SizedBox(height: 12),
          Text(error!, style: const TextStyle(color: Color(0xFFE5484D), fontSize: 13)),
        ],
        const SizedBox(height: 20),
        FilledButton(
          onPressed: busy ? null : onSubmit,
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 15),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          child: Text(
            awaitingCode
                ? 'Подтвердить код'
                : (isRegister ? 'Отправить код на email' : 'Войти'),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Вход без подтверждения почты заблокирован. Пароль защищён солёным хешем SHA-256.',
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
    final providerName = switch (user.authProvider) {
      'google' => 'Google',
      'mailru' => 'Mail.ru',
      _ => 'Email',
    };

    return Column(
      children: [
        ProfileAvatar(
          index: user.avatarIndex,
          customAvatarBase64: user.customAvatarBase64,
          size: 88,
        ),
        const SizedBox(height: 16),
        Text(
          user.name,
          style: TextStyle(color: p.text, fontSize: 24, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text(user.email, style: TextStyle(color: p.muted, fontSize: 14)),
        const SizedBox(height: 8),
        Chip(
          avatar: Icon(Icons.verified_rounded, size: 16, color: p.accent),
          label: Text('Подтверждён · $providerName', style: TextStyle(color: p.text, fontSize: 12)),
          backgroundColor: p.surfaceHigh,
          side: BorderSide.none,
        ),
        const SizedBox(height: 24),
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
                onTap: () => app.updateProfile(avatarIndex: i, clearCustomAvatar: true),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: user.customAvatarBase64 == null && user.avatarIndex == i
                          ? p.accent
                          : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: ProfileAvatar(index: i, size: 42),
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: FilledButton.tonalIcon(
                onPressed: () async {
                  final b64 = await _pickCustomAvatarBase64(context);
                  if (b64 != null) {
                    app.updateProfile(customAvatarBase64: b64);
                  }
                },
                icon: const Icon(Icons.upload_rounded, size: 18),
                label: const Text('Загрузить фото'),
              ),
            ),
            if (user.customAvatarBase64 != null) ...[
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: () => app.updateProfile(clearCustomAvatar: true),
                child: const Text('Сбросить'),
              ),
            ],
          ],
        ),
        const SizedBox(height: 24),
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
