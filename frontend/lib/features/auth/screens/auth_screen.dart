import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/enums.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../providers/auth_provider.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    this.redirectTo,
    this.initialRegister = false,
    this.popOnSuccess = false,
  });

  final String? redirectTo;
  final bool initialRegister;
  final bool popOnSuccess;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _name = TextEditingController();
  final _password = TextEditingController();
  late bool _registration = widget.initialRegister;
  bool _obscurePassword = true;
  UserRole _role = UserRole.participant;

  @override
  void dispose() {
    _email.dispose();
    _name.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final auth = context.read<AuthProvider>();
    if (auth.isLoading || !_formKey.currentState!.validate()) return;

    final success = _registration
        ? await auth.register(
            name: _name.text,
            email: _email.text,
            password: _password.text,
            role: _role,
          )
        : await auth.login(email: _email.text, password: _password.text);

    if (!mounted || !success) return;
    if (widget.popOnSuccess && context.canPop()) {
      context.pop(true);
    } else if (widget.redirectTo != null) {
      context.go(widget.redirectTo!);
    } else {
      context.goNamed(AppRoutes.home);
    }
  }

  void _setMode(bool registration) {
    if (_registration == registration) return;
    context.read<AuthProvider>().clearError();
    setState(() => _registration = registration);
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = context.select<AuthProvider, bool>((a) => a.isLoading);
    final error = context.select<AuthProvider, String?>((a) => a.error);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        toolbarHeight: 56,
        leading: context.canPop()
            ? IconButton(
                tooltip: 'Retour',
                onPressed: isLoading ? null : () => context.pop(),
                icon: const Icon(LucideIcons.arrowLeft, size: 20),
              )
            : null,
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _AuthModeSwitch(
                            isRegistration: _registration,
                            enabled: !isLoading,
                            onChanged: _setMode,
                          ),
                          const SizedBox(height: 24),
                          Text(
                            _registration ? 'Créer un compte' : 'Bon retour !',
                            style: textTheme.headlineLarge?.copyWith(
                              fontSize: 26,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _registration
                                ? 'Rejoignez Quizora pour suivre vos progrès ou créer des quiz.'
                                : 'Connectez-vous pour retrouver vos quiz et vos résultats.',
                            style: textTheme.bodyMedium?.copyWith(
                              fontSize: 14.5,
                            ),
                          ),
                          const SizedBox(height: 24),
                          if (_registration) ...[
                            TextFormField(
                              controller: _name,
                              enabled: !isLoading,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              decoration: _fieldDecoration(
                                label: 'Nom affiché',
                                icon: LucideIcons.user,
                              ),
                              validator: (value) =>
                                  value!.trim().isEmpty ? 'Nom requis' : null,
                            ),
                            const SizedBox(height: 14),
                          ],
                          TextFormField(
                            controller: _email,
                            enabled: !isLoading,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.email],
                            decoration: _fieldDecoration(
                              label: 'Adresse e-mail',
                              icon: LucideIcons.mail,
                            ),
                            validator: (value) => value!.contains('@')
                                ? null
                                : 'Adresse e-mail requise',
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _password,
                            enabled: !isLoading,
                            obscureText: _obscurePassword,
                            textInputAction: TextInputAction.done,
                            autofillHints: _registration
                                ? const [AutofillHints.newPassword]
                                : const [AutofillHints.password],
                            decoration: _fieldDecoration(
                              label: 'Mot de passe',
                              icon: LucideIcons.lock,
                              helperText: _registration
                                  ? '10 caractères minimum'
                                  : null,
                              suffixIcon: IconButton(
                                tooltip: _obscurePassword
                                    ? 'Afficher le mot de passe'
                                    : 'Masquer le mot de passe',
                                onPressed: () => setState(
                                  () => _obscurePassword = !_obscurePassword,
                                ),
                                icon: Icon(
                                  _obscurePassword
                                      ? LucideIcons.eye
                                      : LucideIcons.eyeOff,
                                  size: 19,
                                  color: AppColors.slateMuted,
                                ),
                              ),
                            ),
                            validator: (value) =>
                                value!.length < (_registration ? 10 : 1)
                                ? (_registration
                                      ? '10 caractères minimum'
                                      : 'Mot de passe requis')
                                : null,
                            onFieldSubmitted: (_) => _submit(),
                          ),
                          if (_registration) ...[
                            const SizedBox(height: 18),
                            Text(
                              'Votre profil',
                              style: textTheme.titleMedium?.copyWith(
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: _RoleTile(
                                    role: UserRole.participant,
                                    icon: LucideIcons.graduationCap,
                                    caption: 'Jouer et réviser',
                                    selected: _role == UserRole.participant,
                                    enabled: !isLoading,
                                    onTap: () => setState(
                                      () => _role = UserRole.participant,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _RoleTile(
                                    role: UserRole.creator,
                                    icon: LucideIcons.squarePen,
                                    caption: 'Créer des quiz',
                                    selected: _role == UserRole.creator,
                                    enabled: !isLoading,
                                    onTap: () => setState(
                                      () => _role = UserRole.creator,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Le rôle Enseignant est attribué par un administrateur.',
                              style: textTheme.bodySmall,
                            ),
                          ],
                          if (error != null)
                            Container(
                              margin: const EdgeInsets.only(top: 16),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.dangerSoft,
                                border: Border.all(
                                  color: AppColors.danger.withValues(
                                    alpha: 0.3,
                                  ),
                                ),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.md,
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    LucideIcons.circleAlert,
                                    color: AppColors.danger,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      error,
                                      style: const TextStyle(
                                        color: AppColors.danger,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FilledButton(
                          onPressed: isLoading ? null : _submit,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(double.infinity, 52),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppRadius.lg),
                            ),
                            textStyle: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          child: isLoading
                              ? const SizedBox.square(
                                  dimension: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  _registration
                                      ? 'Créer mon compte'
                                      : 'Se connecter',
                                ),
                        ),
                        const SizedBox(height: 6),
                        TextButton(
                          onPressed: isLoading
                              ? null
                              : () => _setMode(!_registration),
                          style: TextButton.styleFrom(
                            minimumSize: const Size(double.infinity, 44),
                            foregroundColor: AppColors.tealDark,
                            textStyle: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          child: Text(
                            _registration
                                ? 'J’ai déjà un compte'
                                : 'Créer un compte',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _fieldDecoration({
    required String label,
    required IconData icon,
    String? helperText,
    Widget? suffixIcon,
  }) => InputDecoration(
    labelText: label,
    helperText: helperText,
    filled: true,
    fillColor: AppColors.canvas,
    prefixIcon: Icon(icon, size: 20, color: AppColors.slateMuted),
    suffixIcon: suffixIcon,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      borderSide: const BorderSide(color: AppColors.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      borderSide: const BorderSide(color: AppColors.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      borderSide: const BorderSide(color: AppColors.teal, width: 1.8),
    ),
  );
}

class _AuthModeSwitch extends StatelessWidget {
  const _AuthModeSwitch({
    required this.isRegistration,
    required this.enabled,
    required this.onChanged,
  });

  final bool isRegistration;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegmentButton(
              label: 'Connexion',
              selected: !isRegistration,
              onTap: enabled ? () => onChanged(false) : null,
            ),
          ),
          Expanded(
            child: _SegmentButton(
              label: 'Inscription',
              selected: isRegistration,
              onTap: enabled ? () => onChanged(true) : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.surface : Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected ? AppColors.navy : AppColors.slate,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              fontSize: 13.5,
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleTile extends StatelessWidget {
  const _RoleTile({
    required this.role,
    required this.icon,
    required this.caption,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final UserRole role;
  final IconData icon;
  final String caption;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      child: Material(
        color: selected ? AppColors.tealSoft : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(
            color: selected ? AppColors.teal : AppColors.border,
            width: selected ? 1.6 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      icon,
                      size: 20,
                      color: selected ? AppColors.tealDark : AppColors.slate,
                    ),
                    const Spacer(),
                    Icon(
                      selected ? LucideIcons.circleCheck : LucideIcons.circle,
                      size: 18,
                      color: selected ? AppColors.teal : AppColors.borderStrong,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  role.label,
                  style: const TextStyle(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  caption,
                  style: const TextStyle(color: AppColors.slate, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
