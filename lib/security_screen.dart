part of 'main.dart';

Future<String?> _askBackupPassphrase(BuildContext context,
        {required bool creating}) =>
    _askSecret(context, creating: creating, pin: false);

Future<String?> _askSecret(BuildContext context,
        {required bool creating, required bool pin}) =>
    showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _SecretDialog(creating: creating, pin: pin),
    );

class _SecretDialog extends StatefulWidget {
  const _SecretDialog({required this.creating, required this.pin});

  final bool creating;
  final bool pin;

  @override
  State<_SecretDialog> createState() => _SecretDialogState();
}

class _SecretDialogState extends State<_SecretDialog> {
  final _secret = TextEditingController();
  final _confirmation = TextEditingController();
  String? _error;

  void _submit() {
    final value = _secret.text;
    final valid = widget.pin
        ? AppProtection.validPin(value)
        : value.isNotEmpty &&
            value.length <= 1024 &&
            (!widget.creating || value.runes.length >= 12);
    if (!valid || (widget.creating && _confirmation.text != value)) {
      setState(() {
        _error = !valid
            ? widget.pin
                ? 'Use a PIN of 6 to 12 digits.'
                : widget.creating
                    ? 'Use a passphrase with at least 12 characters.'
                    : 'Enter your backup passphrase.'
            : 'The entries do not match.';
      });
      return;
    }
    Navigator.pop(context, value);
  }

  @override
  void dispose() {
    _secret.clear();
    _confirmation.clear();
    _secret.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Widget _field(TextEditingController controller, String label,
      {bool first = false}) {
    return TextField(
      controller: controller,
      autofocus: first,
      obscureText: true,
      autocorrect: false,
      enableSuggestions: false,
      enableIMEPersonalizedLearning: false,
      enableInteractiveSelection: false,
      keyboardType:
          widget.pin ? TextInputType.number : TextInputType.visiblePassword,
      inputFormatters: widget.pin
          ? [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(12)
            ]
          : [LengthLimitingTextInputFormatter(1024)],
      onSubmitted: first && widget.creating ? null : (_) => _submit(),
      decoration: InputDecoration(labelText: localizeText(context, label)),
    );
  }

  @override
  Widget build(BuildContext context) => _popupAlert(
        context,
        key: const ValueKey('security-secret-dialog'),
        title: AppText(widget.pin ? 'set a PIN' : 'backup passphrase'),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _field(_secret, widget.pin ? 'PIN' : 'passphrase', first: true),
            if (widget.creating) ...[
              const SizedBox(height: 8),
              _field(_confirmation, 'confirm'),
              if (!widget.pin) ...[
                const SizedBox(height: 8),
                const AppText('Keep the passphrase to restore this backup.'),
              ],
            ],
            if (_error case final error?) AppText(error),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const AppText('cancel'),
          ),
          FilledButton(onPressed: _submit, child: const AppText('continue')),
        ],
      );
}

class _AppSecurityGate extends StatefulWidget {
  const _AppSecurityGate({required this.protection, required this.child});

  final AppProtection protection;
  final Widget child;

  @override
  State<_AppSecurityGate> createState() => _AppSecurityGateState();
}

class _AppSecurityGateState extends State<_AppSecurityGate>
    with WidgetsBindingObserver {
  final _pin = TextEditingController();
  bool _foreground = WidgetsBinding.instance.lifecycleState == null ||
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
  bool _hasOpened = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pin.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final active = state == AppLifecycleState.resumed;
    if (!active) _pin.clear();
    if (state == AppLifecycleState.detached) widget.protection.lock();
    if (active == _foreground) {
      if (state == AppLifecycleState.paused ||
          state == AppLifecycleState.hidden) {
        widget.protection.lock();
      }
      return;
    }
    setState(() => _foreground = active);
    if (!active && widget.protection.enabled) {
      FocusManager.instance.primaryFocus?.unfocus();
      if (state == AppLifecycleState.paused ||
          state == AppLifecycleState.hidden) {
        widget.protection.lock();
      }
    }
  }

  Future<void> _unlockPin() async {
    final entered = _pin.text;
    _pin.clear();
    final error = await widget.protection.unlockWithPin(entered);
    if (mounted) setState(() => _error = error);
  }

  Future<void> _unlockBiometrics() async {
    final opened = await widget.protection.unlockWithBiometrics();
    if (mounted) {
      setState(() =>
          _error = opened ? null : 'Biometric unlock could not be completed.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.protection,
      builder: (context, _) {
        final protection = widget.protection;
        final blocked = !protection.ready ||
            protection.storageUnavailable ||
            protection.locked ||
            (protection.enabled && !_foreground);
        // The entire Navigator (including previews, dialogs and deep routes)
        // is gated. Don't construct any workspace until the first unlock.
        if (!blocked) _hasOpened = true;
        return Stack(
          fit: StackFit.expand,
          children: [
            if (_hasOpened)
              Visibility(
                visible: !blocked,
                maintainState: true,
                child: ExcludeFocus(excluding: blocked, child: widget.child),
              ),
            if (blocked)
              Material(
                color: Theme.of(context).scaffoldBackgroundColor,
                child: SafeArea(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 360),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('CHECKLIST'),
                            const SizedBox(height: 16),
                            if (protection.storageUnavailable)
                              const AppText('Secure storage is unavailable.')
                            else if (!protection.ready)
                              const CircularProgressIndicator()
                            else if (protection.locked && _foreground) ...[
                              if (protection.pinEnabled) ...[
                                TextField(
                                  key: const ValueKey('unlock-pin'),
                                  controller: _pin,
                                  obscureText: true,
                                  autocorrect: false,
                                  enableSuggestions: false,
                                  enableIMEPersonalizedLearning: false,
                                  enableInteractiveSelection: false,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                    LengthLimitingTextInputFormatter(12),
                                  ],
                                  decoration:
                                      const InputDecoration(labelText: 'PIN'),
                                  onSubmitted: (_) => _unlockPin(),
                                ),
                                const SizedBox(height: 12),
                                FilledButton(
                                  onPressed:
                                      protection.busy ? null : _unlockPin,
                                  child: const AppText('unlock'),
                                ),
                              ],
                              if (protection.biometricsEnabled)
                                TextButton.icon(
                                  onPressed: protection.busy
                                      ? null
                                      : _unlockBiometrics,
                                  icon: const _AppIcon(Icons.fingerprint),
                                  label:
                                      const AppText('unlock with biometrics'),
                                ),
                              if (_error case final error?) AppText(error),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
