part of 'main.dart';

@pragma('vm:entry-point')
void alarmMain() {
  _initializeRuntime();
  runApp(const ChecklistApp(alarm: true));
}

// Read only the necessary records. A second engine must never migrate the
// workspace or write back a stale preference snapshot.
Future<Object?> _alarmRecord(String name) async {
  final bytes = await const MethodChannel('checklist/alarmRecords')
      .invokeMethod<Uint8List>(name);
  return bytes == null ? null : jsonDecode(utf8.decode(bytes));
}

class _AlarmScreen extends StatefulWidget {
  const _AlarmScreen();
  @override
  State<_AlarmScreen> createState() => _AlarmScreenState();
}

class _AlarmScreenState extends State<_AlarmScreen> {
  static const _channel = MethodChannel('checklist/ringing');
  final _wheel = FixedExtentScrollController(initialItem: 9);
  List<String> _titles = [];
  bool _locked = false;
  bool _busy = false;
  bool _failed = false;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _channel.setMethodCallHandler((_) => _refresh());
    unawaited(_refresh());
  }

  Future<void> _refresh() async {
    final generation = ++_generation;
    if (_titles.isNotEmpty) setState(() => _titles = []);
    try {
      final locked = await _channel.invokeMethod<bool>('locked');
      if (!mounted || generation != _generation) return;
      if (locked != false) {
        setState(() => _locked = true);
        return;
      }
      final policy = (await _alarmRecord('privacy') as String?)?.split('|');
      if (policy == null ||
          policy.length != 2 ||
          policy.first != _policyVersion ||
          DateTime.tryParse(policy.last) == null) {
        return;
      }
      final protection = await _alarmRecord('appProtection');
      if (protection != null) {
        final settings = jsonDecode(protection as String) as Map;
        if (settings.containsKey('pin') || settings['biometrics'] == true) {
          return;
        }
      }
      final ids = (await _channel.invokeListMethod<String>('active'))!.toSet();
      final titles = <String>[];
      for (final (prefix, record, field) in const [
        ('checklist:', 'projects', 'name'),
        ('calendar:', 'calendarEntries', 'title'),
      ]) {
        if (!ids.any((id) => id.startsWith(prefix))) continue;
        final raw = await _alarmRecord(record);
        if (raw is! String) continue;
        for (final item in jsonDecode(raw) as List) {
          if (ids.contains('$prefix${item['id']}')) {
            titles.add(item[field] as String);
          }
        }
      }
      if (mounted && generation == _generation) {
        setState(() => _titles = titles);
      }
    } catch (_) {
      // Fail closed. Stop and snooze are available without vault access.
    }
  }

  Future<void> _act(String action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final ok = await _channel.invokeMethod<bool>(
          action, action == 'snooze' ? _wheel.selectedItem + 1 : null);
      if (ok == true) return;
    } on PlatformException {
      // A denied alarm must keep ringing with Stop available.
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _failed = true;
      });
    }
  }

  @override
  void dispose() {
    _channel.setMethodCallHandler(null);
    _wheel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final milk = theme.appearance == AppTheme.pastel;
    final accent = milk ? _pastelLavender : theme.colorScheme.primary;
    final extent = math.max(48.0, MediaQuery.textScalerOf(context).scale(32));
    final band = switch (theme.appearance) {
      AppTheme.pastel => _PastelSoftBorder(
          borderRadius: BorderRadius.circular(18), recessed: true),
      AppTheme.sv => const _SvFrame(),
      AppTheme.cyberpunk => BeveledRectangleBorder(
          borderRadius:
              const BorderRadius.only(bottomRight: Radius.circular(14)),
          side: BorderSide(color: accent)),
      _ => RoundedRectangleBorder(side: BorderSide(color: accent, width: 2)),
    };
    return PopScope(
        canPop: false,
        child: Scaffold(
          body: _AppearanceBackdrop(
              child: SafeArea(
                  child: Center(
                      child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                        child: SingleChildScrollView(
                            child: Column(children: [
                      Icon(Icons.alarm_rounded, size: 44, color: ink),
                      const SizedBox(height: 12),
                      AppText('reminder', style: theme.textTheme.titleMedium),
                      for (final title in _titles)
                        Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Text(title,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.headlineMedium?.copyWith(
                                    fontWeight: FontWeight.bold, color: ink))),
                      if (_locked)
                        TextButton(
                            onPressed: () =>
                                _channel.invokeMethod<void>('unlock'),
                            child: const AppText('unlock')),
                      if (_failed)
                        const AppText(
                            'Could not snooze. Check exact alarm access.'),
                    ]))),
                    const SizedBox(height: 20),
                    Flexible(
                        child: SizedBox(
                            height: extent * 5,
                            width: 216,
                            child:
                                Stack(alignment: Alignment.center, children: [
                              Container(
                                  height: extent,
                                  decoration: ShapeDecoration(
                                      shape: band,
                                      color: Color.alphaBlend(
                                          accent.withValues(alpha: .17),
                                          theme.colorScheme.surface))),
                              ListWheelScrollView.useDelegate(
                                controller: _wheel,
                                itemExtent: extent,
                                physics: const FixedExtentScrollPhysics(),
                                overAndUnderCenterOpacity: .48,
                                useMagnifier: true,
                                magnification: 1.1,
                                diameterRatio: 1.65,
                                childDelegate: ListWheelChildBuilderDelegate(
                                    childCount: 60,
                                    builder: (context, index) => Center(
                                        child: Text(
                                            '${index + 1} ${localizeText(context, 'min')}',
                                            style: theme.textTheme.titleLarge
                                                ?.copyWith(
                                                    color: ink,
                                                    fontWeight:
                                                        FontWeight.bold)))),
                              ),
                            ]))),
                    const SizedBox(height: 24),
                    Row(children: [
                      Expanded(
                          child: SizedBox(
                              height: 56,
                              child: OutlinedButton(
                                  onPressed: _busy ? null : () => _act('stop'),
                                  child: const FittedBox(
                                      child: AppText('stop'))))),
                      const SizedBox(width: 14),
                      Expanded(
                          child: SizedBox(
                              height: 56,
                              child: _BrightActionButton(
                                  onPressed:
                                      _busy ? null : () => _act('snooze'),
                                  child: const FittedBox(
                                      child: AppText('snooze'))))),
                    ]),
                  ],
                )),
          )))),
        ));
  }
}
