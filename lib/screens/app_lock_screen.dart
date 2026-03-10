import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
// Reverted: use SharedPreferences for PIN storage (no secure storage)

class AppLockScreen extends StatefulWidget {
  const AppLockScreen({super.key});

  @override
  State<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends State<AppLockScreen> {
  bool _enabled = false;
  String? _pin;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _enabled = prefs.getBool('app_lock_enabled') ?? false;
    });
    // Read PIN from SharedPreferences
    final storedPin = prefs.getString('app_lock_pin');
    if (!mounted) return;
    setState(() {
      _pin = storedPin;
    });
  }

  Future<void> _enableLock() async {
    final result = await showDialog<String?>(
      context: context,
      builder: (c) => const _PinDialog(title: 'Set a 4-digit PIN'),
    );
    if (result != null && result.length >= 4) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('app_lock_enabled', true);
      await prefs.setString('app_lock_pin', result);
      setState(() {
        _enabled = true;
        _pin = result;
      });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('App lock enabled')));
    }
  }

  Future<void> _disableLock() async {
    final confirmed = await showDialog<bool?>(
      context: context,
      builder: (c) => _PinConfirmDialog(title: 'Enter PIN to disable', expectedPin: _pin ?? ''),
    );
    if (confirmed == true) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('app_lock_enabled', false);
      await prefs.remove('app_lock_pin');
      setState(() {
        _enabled = false;
        _pin = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('App lock disabled')));
    }
  }

  Future<void> _changePin() async {
    // Require old pin confirmation
    final check = await showDialog<bool?>(
      context: context,
      builder: (c) => _PinConfirmDialog(title: 'Enter current PIN', expectedPin: _pin ?? ''),
    );
    if (check == true) {
      final result = await showDialog<String?>(
        context: context,
        builder: (c) => const _PinDialog(title: 'Set new 4-digit PIN'),
      );
      if (result != null && result.length >= 4) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('app_lock_pin', result);
        setState(() {
          _pin = result;
        });
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('PIN updated')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('App Lock & Security')),
      body: ListView(
        children: [
          SwitchListTile(
            value: _enabled,
            title: const Text('Enable App Lock (PIN)'),
            subtitle: const Text('Secure the app with a local PIN (mock).'),
            onChanged: (v) async {
              if (v) {
                await _enableLock();
              } else {
                await _disableLock();
              }
            },
          ),
          ListTile(
            leading: const Icon(Icons.lock_outline),
            title: const Text('Change PIN'),
            subtitle: _pin == null ? const Text('No PIN set') : const Text('Change your current PIN'),
            enabled: _enabled,
            onTap: _enabled ? _changePin : null,
          ),
          ListTile(
            leading: const Icon(Icons.fingerprint),
            title: const Text('Biometric (mock)'),
            subtitle: const Text('Biometric options would be here (not implemented)'),
            onTap: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Biometric is a placeholder'))),
          ),
        ],
      ),
    );
  }
}

class _PinDialog extends StatefulWidget {
  final String title;
  const _PinDialog({required this.title});

  @override
  State<_PinDialog> createState() => _PinDialogState();
}

class _PinDialogState extends State<_PinDialog> {
  final _pinController = TextEditingController();
  final _pinController2 = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _pinController.dispose();
    _pinController2.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _pinController,
              keyboardType: TextInputType.number,
              maxLength: 6,
              obscureText: true,
              decoration: const InputDecoration(hintText: 'PIN'),
              validator: (v) {
                if (v == null || v.length < 4) return 'PIN must be at least 4 digits';
                return null;
              },
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _pinController2,
              keyboardType: TextInputType.number,
              maxLength: 6,
              obscureText: true,
              decoration: const InputDecoration(hintText: 'Confirm PIN'),
              validator: (v) {
                if (v != _pinController.text) return 'PINs do not match';
                return null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        TextButton(
          onPressed: () {
            if (_formKey.currentState?.validate() ?? false) {
              Navigator.pop(context, _pinController.text);
            }
          },
          child: const Text('Set PIN'),
        ),
      ],
    );
  }
}

class _PinConfirmDialog extends StatefulWidget {
  final String title;
  final String expectedPin;
  const _PinConfirmDialog({required this.title, required this.expectedPin});

  @override
  State<_PinConfirmDialog> createState() => _PinConfirmDialogState();
}

class _PinConfirmDialogState extends State<_PinConfirmDialog> {
  final _pinController = TextEditingController();

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _pinController,
        keyboardType: TextInputType.number,
        obscureText: true,
        decoration: const InputDecoration(hintText: 'PIN'),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        TextButton(
          onPressed: () {
            Navigator.pop(context, _pinController.text == widget.expectedPin);
          },
          child: const Text('OK'),
        ),
      ],
    );
  }
}
