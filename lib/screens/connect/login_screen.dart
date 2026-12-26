// The sign-in form of the Connect tab. It checks that the email looks like
// an email and that the password is long enough, then asks the ASL Coms
// server. The server address can be changed under the form, because the
// server runs on a laptop whose address depends on the Wi-Fi.

import 'package:flutter/material.dart';

import 'package:final_project/data/auth_store.dart';
import 'package:final_project/data/tap_feedback.dart';
import 'package:final_project/screens/connect/register_screen.dart';
import 'package:final_project/services/connect_service.dart';
import 'package:final_project/theme/app_colors.dart';
import 'package:final_project/widgets/app_card.dart';
import 'package:final_project/widgets/outlined_action_button.dart';
import 'package:final_project/widgets/primary_button.dart';
import 'package:final_project/widgets/section_label.dart';

/// The line above the form.
const String signInNote =
    'Sign in to chat and call other ASL Coms users. Your account lives on '
    'the ASL Coms server.';

/// The sign-in page shown when nobody is signed in.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.onSignedIn});

  /// Called after a successful sign-in, so the Connect page can show the
  /// chats instead of this form.
  final VoidCallback onSignedIn;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

/// Holds the two text fields of the sign-in form.
class _LoginScreenState extends State<LoginScreen> {
  /// Checks the two fields of the form together.
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  /// Holds the email the user typed.
  final TextEditingController _emailController = TextEditingController();

  /// Holds the password the user typed.
  final TextEditingController _passwordController = TextEditingController();

  /// Holds the server address.
  final TextEditingController _serverController = TextEditingController(
    text: AuthStore.instance.serverUrl,
  );

  /// True while the server is being asked, so the button cannot be tapped
  /// twice.
  bool _isBusy = false;

  /// What the server said when it refused, or ''.
  String _problem = '';

  @override
  void initState() {
    super.initState();
    _emailController.text = AuthStore.instance.email;
    // A token the server refused at start-up is explained here.
    _problem = ConnectService.instance.sessionProblem;
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _serverController.dispose();
    super.dispose();
  }

  /// Signs the user in when both fields are valid and the server agrees.
  Future<void> _signIn() async {
    FormState? form = _formKey.currentState;
    if (form == null || _isBusy) {
      return;
    }
    // The form exists here, so its fields can be validated.
    if (!form.validate()) {
      return;
    }
    setState(() {
      _isBusy = true;
      _problem = '';
    });
    String? problem = await ConnectService.instance.signIn(
      serverUrl: _serverController.text,
      email: _emailController.text,
      password: _passwordController.text,
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _isBusy = false;
      _problem = problem ?? '';
    });
    if (problem == null) {
      confirmFeedback();
      widget.onSignedIn();
    }
  }

  /// Opens the register page, and lets the Connect page know when the new
  /// account is signed in.
  Future<void> _openRegister() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (BuildContext routeContext) {
          return RegisterScreen(serverUrl: _serverController.text);
        },
      ),
    );
    if (!mounted) {
      return;
    }
    if (AuthStore.instance.isSignedIn) {
      widget.onSignedIn();
    }
  }

  /// Builds the note above the form.
  Widget _buildNote() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(12),
      child: const Text(
        signInNote,
        style: TextStyle(color: AppColors.primaryDark, fontSize: 13),
      ),
    );
  }

  /// Builds the line that says what went wrong.
  Widget _buildProblem() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.error_outline, color: AppColors.danger, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            _problem,
            style: const TextStyle(color: AppColors.danger, fontSize: 13),
          ),
        ),
      ],
    );
  }

  /// Builds the sign-in form card.
  Widget _buildFormCard() {
    return AppCard(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionLabel(text: 'Sign in'),
            const SizedBox(height: 12),
            TextFormField(
              controller: _emailController,
              validator: validateEmail,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email',
                hintText: 'you@example.com',
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _passwordController,
              validator: validatePassword,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Password'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _serverController,
              validator: validateServerAddress,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'Server address',
                hintText: 'ws://192.168.1.20:8080/ws',
                helperText: 'Shown when the server starts on the laptop',
              ),
            ),
            if (_problem.isNotEmpty) const SizedBox(height: 12),
            if (_problem.isNotEmpty) _buildProblem(),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: PrimaryButton(
                label: _isBusy ? 'Signing in…' : 'Sign in',
                onPressed: _isBusy ? null : _signIn,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedActionButton(
                label: 'Create account',
                onPressed: _openRegister,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [_buildNote(), const SizedBox(height: 12), _buildFormCard()],
      ),
    );
  }
}

/// Checks that the text looks like an email address. The pattern asks for
/// some text, an @, more text, a dot and at least two more letters.
String? validateEmail(String? value) {
  String email = '';
  if (value != null) {
    email = value.trim();
  }
  if (email.isEmpty) {
    return 'Enter your email';
  }
  RegExp emailPattern = RegExp(r'^[\w.+-]+@[\w-]+\.[a-zA-Z]{2,}$');
  if (!emailPattern.hasMatch(email)) {
    return 'Enter a valid email, for example you@example.com';
  }
  return null;
}

/// Checks that the password is at least six characters long.
String? validatePassword(String? value) {
  String password = '';
  if (value != null) {
    password = value;
  }
  if (password.length < 6) {
    return 'Use at least 6 characters';
  }
  return null;
}

/// Checks that a server address was typed.
String? validateServerAddress(String? value) {
  String address = (value ?? '').trim();
  if (address.isEmpty) {
    return 'Enter the server address';
  }
  if (address.contains(' ')) {
    return 'A server address has no spaces';
  }
  return null;
}

/// Returns a display name from an email, so 'sara@example.com' becomes
/// 'Sara'. It is only used until the user gives a real name.
String nameFromEmail(String email) {
  int atSign = email.indexOf('@');
  if (atSign <= 0) {
    return email;
  }
  String prefix = email.substring(0, atSign);
  return '${prefix[0].toUpperCase()}${prefix.substring(1)}';
}
