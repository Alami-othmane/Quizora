import 'package:flutter/material.dart';

import 'api.dart';
import 'components.dart';
import 'ui.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key, required this.api});
  final QuizoraApi api;

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final form = GlobalKey<FormState>();
  final email = TextEditingController();
  final name = TextEditingController();
  final password = TextEditingController();
  bool registration = false;
  bool busy = false;
  String role = 'PARTICIPANT';
  String? error;

  @override
  void dispose() {
    email.dispose();
    name.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (busy || !form.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final response = await widget.api.post(
        registration ? '/auth/register' : '/auth/login',
        {
          'email': email.text.trim(),
          'password': password.text,
          if (registration) 'name': name.text.trim(),
          if (registration) 'role': role,
        },
      );
      if (mounted) Navigator.pop(context, response);
    } catch (failure) {
      if (mounted) setState(() => error = failure.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Quizora')),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(22),
          children: [
            Panel(
              child: Form(
                key: form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const QuizArtwork('Apprentissage', height: 78),
                    const SizedBox(height: 12),
                    Text(
                      registration ? 'Votre compte Quizora' : 'Connexion',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 16),
                    if (registration) ...[
                      TextFormField(
                        controller: name,
                        decoration: const InputDecoration(
                          labelText: 'Nom affiché',
                        ),
                        validator: (value) =>
                            value!.trim().isEmpty ? 'Nom requis' : null,
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: role,
                        decoration: const InputDecoration(labelText: 'Rôle'),
                        items: ['PARTICIPANT', 'CREATOR'].map(option).toList(),
                        onChanged: (value) => setState(() => role = value!),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Le rôle Enseignant est attribué par un administrateur.',
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextFormField(
                      controller: email,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      decoration: const InputDecoration(
                        labelText: 'Adresse e-mail',
                      ),
                      validator: (value) => value!.contains('@')
                          ? null
                          : 'Adresse e-mail requise',
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: password,
                      obscureText: true,
                      autofillHints: const [AutofillHints.password],
                      decoration: const InputDecoration(
                        labelText: 'Mot de passe',
                      ),
                      validator: (value) =>
                          value!.length < (registration ? 10 : 1)
                          ? (registration
                                ? '10 caractères minimum'
                                : 'Mot de passe requis')
                          : null,
                      onFieldSubmitted: (_) => submit(),
                    ),
                    if (error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 14),
                        child: Text(
                          error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    const SizedBox(height: 18),
                    FilledButton(
                      onPressed: busy ? null : submit,
                      child: Text(
                        busy
                            ? 'Veuillez patienter…'
                            : registration
                            ? 'Créer mon compte'
                            : 'Se connecter',
                      ),
                    ),
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => setState(() {
                              registration = !registration;
                              error = null;
                            }),
                      child: Text(
                        registration
                            ? 'J’ai déjà un compte'
                            : 'Créer un compte',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
