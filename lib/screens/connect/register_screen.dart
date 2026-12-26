// The create account form of the Connect tab. It asks for a name, an
// email, the hearing status and a password twice, then creates the account
// on the ASL Coms server, which also signs it in.

import 'package:flutter/material.dart';

import 'package:final_project/data/tap_feedback.dart';
import 'package:final_project/models/user_profile.dart';
import 'package:final_project/screens/connect/login_screen.dart';
import 'package:final_project/services/connect_service.dart';
import 'package:final_project/theme/app_colors.dart';
import 'package:final_project/widgets/app_card.dart';
import 'package:final_project/widgets/asl_header.dart';
import 'package:final_project/widgets/primary_button.dart';
import 'package:final_project/widgets/section_label.dart';

/// The create account page.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, required this.serverUrl});

  /// The server address typed on the sign-in page.
  final String serverUrl;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

/// Holds the fields and the hearing status of the register form.
class _RegisterScreenState extends State<RegisterScreen> {
  /// Checks every field of the form together.
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  /// Holds the name the user typed.
  final TextEditingController _nameController = TextEditingController();

  /// Holds the email the user typed.
  final TextEditingController _emailController = TextEditingController();

  /// Holds the password the user typed.
  final TextEditingController _passwordController = TextEditingController();

  /// Holds the second copy of the password.
  final TextEditingController _confirmController = TextEditingController();

  /// The hearing status the user picked.
  String _hearingStatus = hearingStatusOptions[0];

  /// True while the server is creating the account.
  bool _isBusy = false;

  /// What the server said when it refused, or ''.
  String _problem = '';

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  /// Switches the hearing status dropdown.
  void _onHearingStatusChanged(String? status) {
    if (status == null) {
      return;
    }
    setState(() {
      _hearingStatus = status;
    });
  }

  /// Checks that the name is at least two letters long.
  String? _validateName(String? value) {
    String name = '';
    if (value != null) {
      name = value.trim();
    }
    if (name.length < 2) {
      return 'Enter your name, at least 2 characters';
    }
    return null;
  }

  /// Checks that the second password is the same as the first one.
  String? _validateConfirmPassword(String? value) {
    String confirm = '';
    if (value != null) {
      confirm = value;
    }
    if (confirm != _passwordController.text) {
      return 'The two passwords are not the same';
    }
    return null;
  }

  /// Creates the account on the server, signs it in and goes back to the
  /// Connect page.
  Future<void> _createAccount() async {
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
    String? problem = await ConnectService.instance.register(
      serverUrl: widget.serverUrl,
      name: _nameController.text,
      email: _emailController.text,
      password: _passwordController.text,
      hearingStatus: _hearingStatus,
    );
    if (!mounted) {
      return;
    }
    if (problem != null) {
      setState(() {
        _isBusy = false;
        _problem = problem;
      });
      return;
    }
    confirmFeedback();
    Navigator.pop(context);
  }

  /// Builds the menu entries of the hearing status dropdown.
  List<DropdownMenuItem<String>> _buildHearingStatusItems() {
    List<DropdownMenuItem<String>> items = [];
    for (String status in hearingStatusOptions) {
      items.add(DropdownMenuItem<String>(value: status, child: Text(status)));
    }
    return items;
  }

  /// Builds the hearing status row.
  Widget _buildHearingStatusRow() {
    return Row(
      children: [
        // The label shrinks and the menu keeps two thirds of the row, so a
        // large system text size cannot squeeze the menu away.
        const Flexible(
          child: Text(
            'Hearing status',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 2,
          child: Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: DropdownButton<String>(
              value: _hearingStatus,
              onChanged: _onHearingStatusChanged,
              items: _buildHearingStatusItems(),
              isExpanded: true,
              underline: const SizedBox.shrink(),
            ),
          ),
        ),
      ],
    );
  }

  /// Builds the form card of the page.
  Widget _buildFormCard() {
    return AppCard(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionLabel(text: 'Create account'),
            const SizedBox(height: 12),
            TextFormField(
              controller: _nameController,
              validator: _validateName,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _emailController,
              validator: validateEmail,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            const SizedBox(height: 12),
            _buildHearingStatusRow(),
            const SizedBox(height: 12),
            TextFormField(
              controller: _passwordController,
              validator: validatePassword,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Password'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _confirmController,
              validator: _validateConfirmPassword,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Confirm password'),
            ),
            if (_problem.isNotEmpty) const SizedBox(height: 12),
            if (_problem.isNotEmpty)
              Text(
                _problem,
                style: const TextStyle(color: AppColors.danger, fontSize: 13),
              ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: PrimaryButton(
                label: _isBusy ? 'Creating account…' : 'Create account',
                onPressed: _isBusy ? null : _createAccount,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const AslHeader(
            title: 'Create Account',
            pageKey: 'connect',
            showBackButton: true,
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: _buildFormCard(),
            ),
          ),
        ],
      ),
    );
  }
}
