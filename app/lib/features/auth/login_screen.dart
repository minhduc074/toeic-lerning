import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/firebase/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/blue_study_theme.dart';
import '../../core/theme/motion.dart';
import '../../core/ui/app_buttons.dart';
import '../../core/ui/app_icons.dart';
import '../../core/ui/brand_mark.dart';
import '../../core/ui/responsive.dart';
import '../../core/ui/share_app_qr.dart';

enum AuthMode { login, signup }

/// Blue Study authentication screen: email/password login + signup and Google.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.initialMode = AuthMode.login});

  final AuthMode initialMode;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  late AuthMode _mode = widget.initialMode;
  bool _busy = false;
  bool _showPassword = false;
  bool _showConfirm = false;
  bool _terms = false;

  String? _emailError;
  String? _passwordError;
  String? _confirmError;
  String? _termsError;
  String? _status;
  _StatusKind _statusKind = _StatusKind.info;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  bool get _signup => _mode == AuthMode.signup;

  static bool _validEmail(String value) =>
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value);

  void _setStatus(String message, _StatusKind kind) {
    setState(() {
      _status = message;
      _statusKind = kind;
    });
  }

  void _clearFeedback() {
    _emailError = null;
    _passwordError = null;
    _confirmError = null;
    _termsError = null;
    _status = null;
  }

  void _switchMode(AuthMode mode) {
    if (_mode == mode) return;
    setState(() {
      _mode = mode;
      _clearFeedback();
      _password.clear();
      _confirm.clear();
      _terms = false;
      _showPassword = false;
      _showConfirm = false;
    });
  }

  bool _validate({bool emailOnly = false}) {
    var valid = true;
    final email = _email.text.trim();
    if (email.isEmpty) {
      _emailError = 'Vui lòng nhập email.';
      valid = false;
    } else if (!_validEmail(email)) {
      _emailError = 'Email chưa đúng định dạng.';
      valid = false;
    }
    if (!emailOnly) {
      if (_password.text.length < 6) {
        _passwordError = 'Mật khẩu cần ít nhất 6 ký tự.';
        valid = false;
      }
      if (_signup && _confirm.text != _password.text) {
        _confirmError = 'Mật khẩu nhập lại chưa khớp.';
        valid = false;
      }
      if (_signup && !_terms) {
        _termsError = 'Vui lòng đồng ý với điều khoản để tiếp tục.';
        valid = false;
      }
    }
    return valid;
  }

  String _authErrorMessage(FirebaseAuthException e) => switch (e.code) {
    'invalid-email' => 'Email chưa đúng định dạng.',
    'user-disabled' => 'Tài khoản này đã bị vô hiệu hóa.',
    'user-not-found' ||
    'wrong-password' ||
    'invalid-credential' => 'Email hoặc mật khẩu chưa đúng.',
    'email-already-in-use' => 'Email này đã có tài khoản. Hãy đăng nhập.',
    'weak-password' => 'Mật khẩu cần ít nhất 6 ký tự.',
    'network-request-failed' => 'Không có kết nối mạng. Thử lại sau nhé.',
    'too-many-requests' => 'Thử quá nhiều lần. Vui lòng đợi một chút.',
    'popup-closed-by-user' || 'canceled' => 'Đã hủy đăng nhập Google.',
    _ => e.message ?? 'Không đăng nhập được. Thử lại sau nhé.',
  };

  Future<void> _submit() async {
    if (_busy) return;
    setState(_clearFeedback);
    if (!_validate()) {
      _setStatus(
        'Vui lòng kiểm tra lại các trường còn thiếu.',
        _StatusKind.error,
      );
      return;
    }
    setState(() => _busy = true);
    try {
      final repo = ref.read(authRepositoryProvider);
      await repo.signInWithEmail(
        _email.text.trim(),
        _password.text,
        createAccount: _signup,
      );
      if (_signup) {
        try {
          await repo.sendEmailVerification();
        } catch (_) {
          // Verification mail is helpful but must not block account creation.
        }
      }
      if (mounted) {
        _setStatus(
          _signup
              ? 'Tài khoản đã sẵn sàng — kiểm tra email để xác minh.'
              : 'Đăng nhập thành công — đang chuyển tới Home.',
          _StatusKind.success,
        );
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) _setStatus(_authErrorMessage(e), _StatusKind.error);
    } catch (e) {
      if (mounted) _setStatus('Không đăng nhập được: $e', _StatusKind.error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _forgotPassword() async {
    if (_busy) return;
    setState(_clearFeedback);
    if (!_validate(emailOnly: true)) {
      _setStatus(
        'Nhập email để nhận liên kết đặt lại mật khẩu.',
        _StatusKind.error,
      );
      return;
    }
    setState(() => _busy = true);
    try {
      await ref
          .read(authRepositoryProvider)
          .sendPasswordResetEmail(_email.text.trim());
      if (mounted) {
        _setStatus(
          'Đã gửi email đặt lại mật khẩu. Kiểm tra hộp thư nhé.',
          _StatusKind.success,
        );
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) _setStatus(_authErrorMessage(e), _StatusKind.error);
    } catch (_) {
      if (mounted)
        _setStatus(
          'Chưa gửi được email đặt lại. Thử lại sau nhé.',
          _StatusKind.error,
        );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _google() async {
    if (_busy) return;
    setState(() {
      _clearFeedback();
      _busy = true;
    });
    try {
      await ref.read(authRepositoryProvider).signInWithGoogle();
    } on FirebaseAuthException catch (e) {
      if (mounted) _setStatus(_authErrorMessage(e), _StatusKind.error);
    } catch (e) {
      if (mounted)
        _setStatus('Google sign-in chưa hoàn tất: $e', _StatusKind.error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = isWideLayout(context);
    final form = AuthCard(
      mode: _mode,
      email: _email,
      password: _password,
      confirm: _confirm,
      busy: _busy,
      showPassword: _showPassword,
      showConfirm: _showConfirm,
      terms: _terms,
      emailError: _emailError,
      passwordError: _passwordError,
      confirmError: _confirmError,
      termsError: _termsError,
      status: _status,
      statusKind: _statusKind,
      onEmailChanged: (_) => setState(() {
        _emailError = null;
        _status = null;
      }),
      onPasswordChanged: (_) => setState(() {
        _passwordError = null;
        _status = null;
      }),
      onConfirmChanged: (_) => setState(() {
        _confirmError = null;
        _status = null;
      }),
      onTogglePassword: () => setState(() => _showPassword = !_showPassword),
      onToggleConfirm: () => setState(() => _showConfirm = !_showConfirm),
      onTermsChanged: (value) => setState(() {
        _terms = value;
        _termsError = null;
        _status = null;
      }),
      onSubmit: _submit,
      onForgot: _forgotPassword,
      onGoogle: _google,
      onSwitchMode: _switchMode,
    );

    final formWithShare = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        form,
        const SizedBox(height: 10),
        TextButton.icon(
          onPressed: () => showShareAppDialog(context),
          icon: Icon(
            Icons.qr_code_2_rounded,
            size: 18,
            color: context.tokens.text3,
          ),
          label: Text(
            'Chia sẻ app cho bạn bè',
            style: TextStyle(color: context.tokens.text3, fontSize: 13),
          ),
        ),
      ],
    );

    return Scaffold(
      backgroundColor: context.tokens.bg,
      body: wide
          ? Row(
              children: [
                const Expanded(flex: 95, child: AuthBrandPanel()),
                Expanded(
                  flex: 105,
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(28),
                      child: formWithShare,
                    ),
                  ),
                ),
              ],
            )
          : SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 22,
                  ),
                  child: formWithShare,
                ),
              ),
            ),
    );
  }
}

enum _StatusKind { info, success, error }

class AuthBrandPanel extends StatelessWidget {
  const AuthBrandPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2F6BFF), Color(0xFF3B82F6), Color(0xFF38BDF8)],
          stops: [0, 0.55, 1],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -120,
            top: -150,
            child: Container(
              width: 420,
              height: 420,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.12),
              ),
            ),
          ),
          Positioned(
            left: -90,
            bottom: -120,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(44, 42, 44, 34),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      BrandMark(size: 38),
                      SizedBox(width: 10),
                      Text(
                        'TOEIC Practice',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    'BLUE STUDY',
                    style: tt.labelSmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.78),
                      letterSpacing: 1.4,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Luyện TOEIC mỗi ngày,\ntiến bộ mỗi ngày.',
                    style: tt.displaySmall?.copyWith(
                      color: Colors.white,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: Text(
                      'Nghe, đọc, làm đề và ôn câu sai trong một luồng học tập gọn gàng — trên web, điện thoại và cả khi offline.',
                      style: tt.bodyMedium?.copyWith(
                        color: Colors.white.withValues(alpha: 0.84),
                        height: 1.6,
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  const AuthFeature(
                    icon: AppIcons.audio,
                    title: 'Luyện đủ 7 Part',
                    subtitle:
                        'Nghe và đọc theo từng Part, có giải thích và transcript.',
                  ),
                  const SizedBox(height: 16),
                  const AuthFeature(
                    icon: AppIcons.target,
                    title: 'Thi thử full section',
                    subtitle: 'Đúng thứ tự câu, bảng câu hỏi và bảng xếp hạng.',
                  ),
                  const SizedBox(height: 16),
                  const AuthFeature(
                    icon: AppIcons.offline,
                    title: 'Học offline',
                    subtitle: 'Tải đề về máy để học khi không có mạng.',
                  ),
                  const Spacer(),
                  Text(
                    '© 2026 TOEIC Practice · Blue Study',
                    style: tt.labelSmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.72),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AuthFeature extends StatelessWidget {
  const AuthFeature({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
          ),
          alignment: Alignment.center,
          child: Icon(icon, color: Colors.white, size: 20),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(color: Colors.white),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.78),
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class AuthCard extends StatelessWidget {
  const AuthCard({
    super.key,
    required this.mode,
    required this.email,
    required this.password,
    required this.confirm,
    required this.busy,
    required this.showPassword,
    required this.showConfirm,
    required this.terms,
    required this.emailError,
    required this.passwordError,
    required this.confirmError,
    required this.termsError,
    required this.status,
    required this.statusKind,
    required this.onEmailChanged,
    required this.onPasswordChanged,
    required this.onConfirmChanged,
    required this.onTogglePassword,
    required this.onToggleConfirm,
    required this.onTermsChanged,
    required this.onSubmit,
    required this.onForgot,
    required this.onGoogle,
    required this.onSwitchMode,
  });

  final AuthMode mode;
  final TextEditingController email;
  final TextEditingController password;
  final TextEditingController confirm;
  final bool busy;
  final bool showPassword;
  final bool showConfirm;
  final bool terms;
  final String? emailError;
  final String? passwordError;
  final String? confirmError;
  final String? termsError;
  final String? status;
  final _StatusKind statusKind;
  final ValueChanged<String> onEmailChanged;
  final ValueChanged<String> onPasswordChanged;
  final ValueChanged<String> onConfirmChanged;
  final VoidCallback onTogglePassword;
  final VoidCallback onToggleConfirm;
  final ValueChanged<bool> onTermsChanged;
  final VoidCallback onSubmit;
  final VoidCallback onForgot;
  final VoidCallback onGoogle;
  final ValueChanged<AuthMode> onSwitchMode;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final tt = Theme.of(context).textTheme;
    final signup = mode == AuthMode.signup;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 410),
      child: AnimatedContainer(
        duration: AppMotion.base,
        curve: AppMotion.easeOut,
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
        decoration: BoxDecoration(
          color: tokens.surface,
          borderRadius: BorderRadius.circular(AppRadii.xl),
          border: Border.all(color: tokens.border),
          boxShadow: AppShadows.md(context),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!isWideLayout(context)) ...[
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  BrandMark(size: 30),
                  SizedBox(width: 8),
                  Text(
                    'TOEIC Practice',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              const SizedBox(height: 14),
            ],
            Center(
              child: Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: tokens.primarySoft,
                  shape: BoxShape.circle,
                  border: Border.all(color: tokens.primaryBorder),
                ),
                child: Icon(AppIcons.audio, size: 34, color: tokens.primary),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              signup ? 'Tạo tài khoản' : 'Đăng nhập',
              textAlign: TextAlign.center,
              style: tt.headlineSmall?.copyWith(color: tokens.primaryStrong),
            ),
            const SizedBox(height: 6),
            Text(
              signup
                  ? 'Bắt đầu hành trình TOEIC của bạn — chỉ mất chưa tới một phút.'
                  : 'Chào mừng trở lại! Tiếp tục luyện TOEIC mỗi ngày.',
              textAlign: TextAlign.center,
              style: tt.bodySmall?.copyWith(height: 1.5),
            ),
            const SizedBox(height: 20),
            AuthField(
              label: 'Email',
              controller: email,
              icon: AppIcons.mail,
              hint: 'ban@example.com',
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [
                AutofillHints.username,
                AutofillHints.email,
              ],
              error: emailError,
              onChanged: onEmailChanged,
              onSubmitted: (_) => onSubmit(),
            ),
            const SizedBox(height: 13),
            AuthField(
              label: 'Mật khẩu',
              controller: password,
              icon: AppIcons.lock,
              hint: 'Ít nhất 6 ký tự',
              obscureText: !showPassword,
              error: passwordError,
              autofillHints: signup
                  ? const [AutofillHints.newPassword]
                  : const [AutofillHints.password],
              onChanged: onPasswordChanged,
              onSubmitted: (_) => onSubmit(),
              trailing: IconButton(
                tooltip: showPassword ? 'Ẩn mật khẩu' : 'Hiện mật khẩu',
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  showPassword ? AppIcons.eyeOff : AppIcons.eye,
                  size: 19,
                ),
                onPressed: onTogglePassword,
              ),
              action: signup
                  ? null
                  : TextButton(
                      onPressed: busy ? null : onForgot,
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text('Quên mật khẩu?'),
                    ),
            ),
            if (signup) ...[
              const SizedBox(height: 13),
              AuthField(
                label: 'Nhập lại mật khẩu',
                controller: confirm,
                icon: AppIcons.lock,
                hint: 'Nhập lại mật khẩu',
                obscureText: !showConfirm,
                error: confirmError,
                autofillHints: const [AutofillHints.newPassword],
                onChanged: onConfirmChanged,
                onSubmitted: (_) => onSubmit(),
                trailing: IconButton(
                  tooltip: showConfirm ? 'Ẩn mật khẩu' : 'Hiện mật khẩu',
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    showConfirm ? AppIcons.eyeOff : AppIcons.eye,
                    size: 19,
                  ),
                  onPressed: onToggleConfirm,
                ),
              ),
              const SizedBox(height: 12),
              TermsCheck(
                value: terms,
                error: termsError,
                onChanged: onTermsChanged,
              ),
            ],
            if (status != null) ...[
              const SizedBox(height: 12),
              AuthStatus(message: status!, kind: statusKind),
            ],
            const SizedBox(height: 15),
            PrimaryButton(
              label: signup ? 'Tạo tài khoản' : 'Đăng nhập',
              loading: busy,
              onPressed: busy ? null : onSubmit,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: Divider(color: tokens.border)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text('hoặc', style: tt.labelSmall),
                ),
                Expanded(child: Divider(color: tokens.border)),
              ],
            ),
            const SizedBox(height: 16),
            GoogleButton(
              label: signup ? 'Đăng ký bằng Google' : 'Tiếp tục với Google',
              onPressed: busy ? null : onGoogle,
            ),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  signup ? 'Đã có tài khoản? ' : 'Chưa có tài khoản? ',
                  style: tt.bodySmall,
                ),
                TextButton(
                  onPressed: busy
                      ? null
                      : () => onSwitchMode(
                          signup ? AuthMode.login : AuthMode.signup,
                        ),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(signup ? 'Đăng nhập' : 'Đăng ký ngay'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            LegalLine(centered: true),
          ],
        ),
      ),
    );
  }
}

class AuthField extends StatelessWidget {
  const AuthField({
    super.key,
    required this.label,
    required this.controller,
    required this.icon,
    required this.hint,
    this.keyboardType,
    this.obscureText = false,
    this.error,
    this.trailing,
    this.action,
    this.autofillHints,
    this.onChanged,
    this.onSubmitted,
  });

  final String label;
  final TextEditingController controller;
  final IconData icon;
  final String hint;
  final TextInputType? keyboardType;
  final bool obscureText;
  final String? error;
  final Widget? trailing;
  final Widget? action;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final tt = Theme.of(context).textTheme;
    final invalid = error != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(label, style: tt.labelLarge)),
            if (action != null) action!,
          ],
        ),
        const SizedBox(height: 5),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscureText,
          autofillHints: autofillHints,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          style: tt.bodyLarge,
          decoration: InputDecoration(
            hintText: hint,
            errorText: null,
            filled: true,
            fillColor: invalid ? tokens.wrongSoft : tokens.bg,
            prefixIcon: Icon(
              icon,
              size: 19,
              color: invalid ? tokens.wrong : tokens.text3,
            ),
            suffixIcon: trailing,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: invalid ? tokens.wrong : tokens.border,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(
                color: invalid ? tokens.wrong : tokens.primary,
                width: 1.5,
              ),
            ),
          ),
        ),
        if (invalid) ...[
          const SizedBox(height: 4),
          Text(
            error!,
            style: tt.bodySmall?.copyWith(color: tokens.wrong, fontSize: 11.5),
          ),
        ],
      ],
    );
  }
}

class TermsCheck extends StatelessWidget {
  const TermsCheck({
    super.key,
    required this.value,
    required this.error,
    required this.onChanged,
  });

  final bool value;
  final String? error;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => onChanged(!value),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AnimatedContainer(
                duration: AppMotion.fast,
                width: 18,
                height: 18,
                margin: const EdgeInsets.only(top: 1),
                decoration: BoxDecoration(
                  color: value ? tokens.primary : tokens.surface,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: error != null
                        ? tokens.wrong
                        : value
                        ? tokens.primary
                        : tokens.borderStrong,
                    width: 1.5,
                  ),
                ),
                child: value
                    ? Icon(Icons.check, size: 13, color: tokens.onAccent)
                    : null,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    text: 'Tôi đồng ý với ',
                    style: tt.bodySmall?.copyWith(color: tokens.text2),
                    children: [
                      WidgetSpan(
                        alignment: PlaceholderAlignment.baseline,
                        baseline: TextBaseline.alphabetic,
                        child: InlineLegalLink(
                          label: 'Điều khoản sử dụng',
                          type: LegalType.terms,
                        ),
                      ),
                      const TextSpan(text: ' và '),
                      WidgetSpan(
                        alignment: PlaceholderAlignment.baseline,
                        baseline: TextBaseline.alphabetic,
                        child: InlineLegalLink(
                          label: 'Chính sách bảo mật',
                          type: LegalType.privacy,
                        ),
                      ),
                      const TextSpan(text: '.'),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        if (error != null) ...[
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 27),
            child: Text(
              error!,
              style: tt.bodySmall?.copyWith(
                color: tokens.wrong,
                fontSize: 11.5,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class AuthStatus extends StatelessWidget {
  const AuthStatus({super.key, required this.message, required this.kind});

  final String message;
  final _StatusKind kind;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final (bg, border, color) = switch (kind) {
      _StatusKind.success => (
        tokens.correctSoft,
        tokens.correctBorder,
        tokens.correct,
      ),
      _StatusKind.error => (tokens.wrongSoft, tokens.wrongBorder, tokens.wrong),
      _StatusKind.info => (
        tokens.primarySoft,
        tokens.primaryBorder,
        tokens.primaryStrong,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Text(
        message,
        style: Theme.of(
          context,
        ).textTheme.bodySmall?.copyWith(color: color, height: 1.45),
      ),
    );
  }
}

class GoogleButton extends StatelessWidget {
  const GoogleButton({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return AppPressable(
      onPressed: onPressed,
      borderRadius: 14,
      semanticLabel: label,
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: tokens.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: tokens.borderStrong),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const GoogleLogo(size: 19),
            const SizedBox(width: 9),
            Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.labelLarge?.copyWith(color: tokens.text),
            ),
          ],
        ),
      ),
    );
  }
}

enum LegalType { terms, privacy }

class InlineLegalLink extends StatelessWidget {
  const InlineLegalLink({super.key, required this.label, required this.type});

  final String label;
  final LegalType type;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => showLegalSheet(context, type),
      child: Text(
        label,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: context.tokens.primaryStrong,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class LegalLine extends StatelessWidget {
  const LegalLine({super.key, this.centered = false});

  final bool centered;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Wrap(
      alignment: centered ? WrapAlignment.center : WrapAlignment.start,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text('Bằng cách tiếp tục, bạn đồng ý với ', style: tt.labelSmall),
        const InlineLegalLink(
          label: 'Điều khoản sử dụng',
          type: LegalType.terms,
        ),
        Text(' và ', style: tt.labelSmall),
        const InlineLegalLink(
          label: 'Chính sách bảo mật',
          type: LegalType.privacy,
        ),
        Text('.', style: tt.labelSmall),
      ],
    );
  }
}

Future<void> showLegalSheet(BuildContext context, LegalType type) {
  final isTerms = type == LegalType.terms;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) {
      final tt = Theme.of(context).textTheme;
      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.78,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 4, 22, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isTerms ? 'Điều khoản sử dụng' : 'Chính sách bảo mật',
                  style: tt.titleLarge,
                ),
                const SizedBox(height: 12),
                Text(
                  isTerms
                      ? 'TOEIC Practice là ứng dụng tự học cá nhân. Khi sử dụng app, bạn đồng ý luyện tập hợp pháp, không chia sẻ tài khoản cho mục đích gian lận, và chịu trách nhiệm với thông tin đăng nhập của mình.\n\nNội dung đề luyện, audio, transcript và giải thích chỉ dùng cho mục đích học tập trong app. Không sao chép, phát tán hoặc thương mại hóa khi chưa có cho phép.\n\nApp có thể thay đổi tính năng theo thời gian để cải thiện trải nghiệm học tập.'
                      : 'App lưu tài khoản, tiến trình luyện tập, kết quả phiên và dữ liệu nhóm học trên Firebase để đồng bộ giữa các thiết bị.\n\nKhi tải đề offline, nội dung được mã hóa và chỉ nằm trên thiết bị của bạn. Kết quả làm bài offline được đồng bộ lại khi có mạng.\n\nBạn có thể ẩn tên khỏi bảng xếp hạng trong phần tài khoản. Không chia sẻ dữ liệu cá nhân cho bên thứ ba ngoài hạ tầng Firebase cần thiết để vận hành app.',
                  style: tt.bodyMedium?.copyWith(height: 1.65),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
