import 'dart:async';

import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app/router.dart';
import '../core/config.dart';
import '../data/models.dart';
import '../state/providers.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

/// En-tête commun des écrans d'authentification.
class _AuthScaffold extends StatelessWidget {
  const _AuthScaffold({required this.title, required this.subtitle, required this.child, this.showBack = false});
  final String title;
  final String subtitle;
  final Widget child;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      body: Column(children: [
        NightCard(
          radius: 0,
          padding: EdgeInsets.fromLTRB(Gap.page, MediaQuery.paddingOf(context).top + Gap.sm, Gap.page, 34),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              height: 48,
              child: Row(children: [
                if (showBack)
                  IconButton(
                    onPressed: () => context.pop(),
                    style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: 0.1)),
                    icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                  )
                else
                  const BaaraLogo(size: 34, withWordmark: true, light: true),
              ]),
            ),
            const SizedBox(height: 28),
            Text(title, style: display(context, size: 32, color: Colors.white)),
            const SizedBox(height: 8),
            Text(subtitle, style: context.t.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.72))),
          ]),
        ),
        Expanded(
          child: Container(
            color: c.background,
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(Gap.page, Gap.lg, Gap.page, Gap.lg),
                child: child,
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

/// Champ téléphone avec préfixe +223 (Mali).
class PhoneField extends StatelessWidget {
  const PhoneField({super.key, required this.controller, this.onSubmitted});
  final TextEditingController controller;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.phone,
      textInputAction: TextInputAction.done,
      autofillHints: const [AutofillHints.telephoneNumber],
      onFieldSubmitted: onSubmitted,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(8)],
      style: context.t.titleMedium?.copyWith(letterSpacing: 1.2),
      validator: (v) => (v ?? '').length != 8 ? 'Entrez les 8 chiffres de votre numéro.' : null,
      decoration: InputDecoration(
        labelText: 'Numéro de téléphone',
        hintText: '70 00 00 00',
        prefixIcon: Padding(
          padding: const EdgeInsets.only(left: 14, right: 10),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const Text('🇲🇱', style: TextStyle(fontSize: 20)),
            const SizedBox(width: 8),
            Text(AppConfig.phonePrefix, style: context.t.titleMedium?.copyWith(color: c.muted)),
            const SizedBox(width: 10),
            Container(width: 1, height: 24, color: c.border),
          ]),
        ),
      ),
    );
  }
}

// ─── Connexion ───────────────────────────────────────────────────────────────

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _phone = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await ref.read(authProvider.notifier).requestOtp(OtpRequest(phone: _phone.text, isRegister: false));
      if (mounted) context.push(Routes.otp);
    } catch (e) {
      if (mounted) showToast(context, errorMessage(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return _AuthScaffold(
      title: 'Bon retour\nparmi nous',
      subtitle: 'Connectez-vous avec votre numéro. Nous vous envoyons un code par SMS.',
      child: Form(
        key: _form,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          PhoneField(controller: _phone, onSubmitted: (_) => _submit()),
          const SizedBox(height: Gap.lg),
          LoadingButton(label: 'Recevoir mon code', icon: Icons.sms_outlined, loading: _loading, onPressed: _submit),
          const SizedBox(height: Gap.xl),
          Row(children: [
            Expanded(child: Divider(color: c.border)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text('Nouveau sur BaaraLink ?', style: context.t.bodySmall),
            ),
            Expanded(child: Divider(color: c.border)),
          ]),
          const SizedBox(height: Gap.md),
          OutlinedButton(onPressed: () => context.push(Routes.signup), child: const Text('Créer un compte')),
          const SizedBox(height: Gap.lg),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.lock_outline_rounded, size: 14, color: c.muted),
            const SizedBox(width: 6),
            Text('Sans mot de passe · Sécurisé par SMS', style: context.t.bodySmall),
          ]),
        ]),
      ),
    );
  }
}

// ─── Inscription ─────────────────────────────────────────────────────────────

class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key});
  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  final _form = GlobalKey<FormState>();
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _phone = TextEditingController();
  UserRole _role = UserRole.client;
  bool _loading = false;

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await ref.read(authProvider.notifier).requestOtp(OtpRequest(
            phone: _phone.text,
            isRegister: true,
            firstName: _first.text,
            lastName: _last.text,
            role: _role,
          ));
      if (mounted) context.push(Routes.otp);
    } catch (e) {
      if (mounted) showToast(context, errorMessage(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    String? required(String? v) => (v ?? '').trim().isEmpty ? 'Champ requis.' : null;
    return _AuthScaffold(
      showBack: true,
      title: 'Rejoignez\nBaaraLink',
      subtitle: 'Quelques informations et vous êtes prêt.',
      child: Form(
        key: _form,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Je suis…', style: context.t.titleMedium),
          const SizedBox(height: Gap.sm + 4),
          Row(children: [
            Expanded(
              child: _RoleCard(
                icon: Icons.search_rounded,
                title: 'Client',
                subtitle: 'Je cherche un prestataire',
                selected: _role == UserRole.client,
                onTap: () => setState(() => _role = UserRole.client),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _RoleCard(
                icon: Icons.handyman_rounded,
                title: 'Prestataire',
                subtitle: 'Je propose mes services',
                selected: _role == UserRole.provider,
                onTap: () => setState(() => _role = UserRole.provider),
              ),
            ),
          ]),
          const SizedBox(height: Gap.lg),
          Row(children: [
            Expanded(
              child: TextFormField(
                controller: _first,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.givenName],
                decoration: const InputDecoration(labelText: 'Prénom'),
                validator: required,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextFormField(
                controller: _last,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.familyName],
                decoration: const InputDecoration(labelText: 'Nom'),
                validator: required,
              ),
            ),
          ]),
          const SizedBox(height: Gap.md),
          PhoneField(controller: _phone, onSubmitted: (_) => _submit()),
          const SizedBox(height: Gap.lg),
          LoadingButton(label: 'Continuer', loading: _loading, onPressed: _submit),
          const SizedBox(height: Gap.md),
          Text(
            "En continuant, vous acceptez les conditions d'utilisation de BaaraLink.",
            style: context.t.bodySmall,
            textAlign: TextAlign.center,
          ),
        ]),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({required this.icon, required this.title, required this.subtitle, required this.selected, required this.onTap});
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Semantics(
      selected: selected,
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: selected ? c.primarySoft : c.surface,
            borderRadius: BorderRadius.circular(R.md),
            border: Border.all(color: selected ? c.primary : c.border, width: selected ? 1.8 : 1),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              IconBubble(icon, size: 38, color: selected ? c.primary : c.muted),
              const Spacer(),
              AnimatedOpacity(
                opacity: selected ? 1 : 0,
                duration: const Duration(milliseconds: 200),
                child: Icon(Icons.check_circle_rounded, color: c.primary, size: 20),
              ),
            ]),
            const SizedBox(height: 12),
            Text(title, style: context.t.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(subtitle, style: context.t.bodySmall),
          ]),
        ),
      ),
    );
  }
}

// ─── Code OTP ────────────────────────────────────────────────────────────────

class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key});
  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  final _code = TextEditingController();
  final _focus = FocusNode();
  Timer? _timer;
  int _left = AppConfig.otpResendSeconds;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _startTimer();
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _left = AppConfig.otpResendSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_left <= 1) t.cancel();
      if (mounted) setState(() => _left--);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (_code.text.length != AppConfig.otpLength) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(authProvider.notifier).verify(_code.text);
      // La redirection vers l'accueil est gérée par le routeur.
    } catch (e) {
      if (mounted) {
        setState(() => _error = errorMessage(e));
        _code.clear();
        _focus.requestFocus();
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resend() async {
    final req = ref.read(pendingOtpProvider);
    if (req == null) return;
    try {
      await ref.read(authProvider.notifier).requestOtp(req);
      _startTimer();
      if (mounted) showToast(context, 'Nouveau code envoyé.');
    } catch (e) {
      if (mounted) showToast(context, errorMessage(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final req = ref.watch(pendingOtpProvider);
    final phone = req == null ? '' : '${AppConfig.phonePrefix} ${req.phone.replaceAllMapped(RegExp(r'(\d{2})(?=\d)'), (m) => '${m[1]} ')}';
    return _AuthScaffold(
      showBack: true,
      title: 'Vérifiez\nvotre numéro',
      subtitle: 'Saisissez le code à 6 chiffres envoyé au $phone.',
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _OtpBoxes(controller: _code, focus: _focus, hasError: _error != null, onCompleted: _verify),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          child: _error == null
              ? const SizedBox(height: Gap.md)
              : Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Row(children: [
                    Icon(Icons.error_outline_rounded, size: 16, color: c.danger),
                    const SizedBox(width: 6),
                    Expanded(child: Text(_error!, style: context.t.bodySmall?.copyWith(color: c.danger))),
                  ]),
                ),
        ),
        const SizedBox(height: Gap.md),
        LoadingButton(label: 'Valider', loading: _loading, onPressed: _verify),
        const SizedBox(height: Gap.md),
        Center(
          child: _left > 0
              ? Text('Renvoyer le code dans ${_left}s', style: context.t.bodySmall)
              : TextButton(onPressed: _resend, child: const Text('Renvoyer le code')),
        ),
        if (kDebugMode) ...[
          const SizedBox(height: Gap.lg),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: c.surfaceAlt, borderRadius: BorderRadius.circular(R.sm)),
            child: Row(children: [
              Icon(Icons.developer_mode_rounded, size: 18, color: c.muted),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Mode développement : avec DEBUG=True, le backend écrit le code dans ses logs ([DEV OTP]).',
                  style: context.t.bodySmall,
                ),
              ),
            ]),
          ),
        ],
      ]),
    );
  }
}

/// Six cases OTP au-dessus d'un champ texte invisible (gère le collage et l'autofill SMS).
class _OtpBoxes extends StatelessWidget {
  const _OtpBoxes({required this.controller, required this.focus, required this.hasError, required this.onCompleted});
  final TextEditingController controller;
  final FocusNode focus;
  final bool hasError;
  final VoidCallback onCompleted;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Stack(children: [
      // Champ réel au-dessus des cases (reçoit tap, collage et autofill SMS).
      // Texte et curseur transparents plutôt qu'Opacity(0) : Opacity(0) retire
      // le champ de l'arbre d'accessibilité (lecteurs d'écran).
      Positioned.fill(
        child: TextField(
          controller: controller,
          focusNode: focus,
          keyboardType: TextInputType.number,
          autofillHints: const [AutofillHints.oneTimeCode],
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(AppConfig.otpLength)],
          style: const TextStyle(color: Colors.transparent, fontSize: 1),
          cursorColor: Colors.transparent,
          showCursor: false,
          enableInteractiveSelection: false,
          decoration: const InputDecoration(
            hintText: 'Code de vérification',
            hintStyle: TextStyle(color: Colors.transparent),
            filled: false,
            isCollapsed: true,
            // Sans cela, les bordures du thème (focus orange) seraient dessinées.
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            errorBorder: InputBorder.none,
            disabledBorder: InputBorder.none,
            focusedErrorBorder: InputBorder.none,
          ),
          onChanged: (v) {
            if (v.length == AppConfig.otpLength) onCompleted();
          },
        ),
      ),
      IgnorePointer(
        child: ListenableBuilder(
          listenable: Listenable.merge([controller, focus]),
          builder: (context, _) {
            final text = controller.text;
            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(AppConfig.otpLength, (i) {
                final filled = i < text.length;
                final active = focus.hasFocus && i == text.length.clamp(0, AppConfig.otpLength - 1);
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: 48,
                  height: 60,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: filled ? c.primarySoft : c.surface,
                    borderRadius: BorderRadius.circular(R.sm + 2),
                    border: Border.all(
                      color: hasError ? c.danger : (active ? c.primary : (filled ? c.primary.withValues(alpha: 0.4) : c.border)),
                      width: active ? 2 : 1.2,
                    ),
                  ),
                  child: Text(filled ? text[i] : '', style: display(context, size: 26)),
                );
              }),
            );
          },
        ),
      ),
    ]);
  }
}
