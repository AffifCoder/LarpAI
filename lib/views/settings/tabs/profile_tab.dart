import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:chat_project/controllers/auth_controller.dart';
import 'package:chat_project/controllers/settings_controller.dart';
import 'package:chat_project/views/settings/setting_row.dart';

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {

  String _maskEmail(String? email) {
    if (email == null || !email.contains('@')) return email ?? '-';
    final parts = email.split('@');
    final local = parts[0];
    final masked = local.length <= 2
        ? '${local[0]}***'
        : '${local.substring(0, 2)}***';
    return '$masked@${parts[1]}';
  }

  Future<void> _editProfile() async {
    final user = context.read<AuthController>().currentUser;
    final nameCtrl = TextEditingController(text: user?.displayName ?? '');
    final emailCtrl = TextEditingController(text: user?.email ?? '');

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit profile'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Display name',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (saved != true || !mounted) {
      nameCtrl.dispose();
      emailCtrl.dispose();
      return;
    }
    final name = nameCtrl.text;
    final email = emailCtrl.text;
    nameCtrl.dispose();
    emailCtrl.dispose();

    final settings = context.read<SettingsController>();
    final ok = await settings.updateProfile(
      displayName: name,
      email: email,
    );
    // ignore: use_build_context_synchronously
    if (!mounted) return;
    if (ok) {
      await context.read<AuthController>().refreshUser();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated')),
        );
      }
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(settings.errorMessage ?? 'Update failed')),
      );
    }
  }

  Future<void> _changePassword() async {
    final passwordCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Change password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: passwordCtrl,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'New password',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: confirmCtrl,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Confirm password',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Update'),
          ),
        ],
      ),
    );

    final password = passwordCtrl.text;
    passwordCtrl.dispose();
    confirmCtrl.dispose();

    if (confirmed != true || !mounted) return;
    if (password.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password must be at least 6 characters')),
      );
      return;
    }
    if (password != confirmCtrl.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Passwords do not match')),
      );
      return;
    }

    final settings = context.read<SettingsController>();
    final ok = await settings.updatePassword(password);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok
            ? 'Password updated'
            : settings.errorMessage ?? 'Update failed'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthController>().currentUser;

    return ListView(
      children: [
        SettingRow.display(
          icon: Icons.person_outline,
          label: 'Name',
          value: (user?.displayName?.isNotEmpty == true
              ? user!.displayName!
              : '-'),
        ),
        SettingRow.display(
          icon: Icons.email_outlined,
          label: 'Email address',
          value: _maskEmail(user?.email),
        ),
        SettingRow.action(
          icon: Icons.edit_outlined,
          label: 'Edit profile',
          actionLabel: 'Edit',
          onPressed: _editProfile,
        ),
        SettingRow.action(
          icon: Icons.lock_outline,
          label: 'Password',
          actionLabel: 'Change',
          onPressed: _changePassword,
        ),
      ],
    );
  }
}
