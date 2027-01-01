part of 'main.dart';

const _policyKey = 'checklist.privacy.v1';
const _policyVersion = '1.1';

String _policyBody(String document) => document
    .substring(document.indexOf('\n') + 1)
    .replaceAll(RegExp(r'^## ', multiLine: true), '')
    .trim();

typedef _PrivacyLabels = ({
  String scroll,
  String acknowledge,
  String accept,
  String decline,
  String review,
  String retry,
  String failed,
});

const _languageNames = {
  AppLanguage.english: 'English',
  AppLanguage.hungarian: 'Magyar',
  AppLanguage.french: 'Français',
  AppLanguage.czech: 'Čeština',
  AppLanguage.german: 'Deutsch',
  AppLanguage.chinese: '简体中文',
};

const _privacyLabels = <AppLanguage, _PrivacyLabels>{
  AppLanguage.english: (
    scroll: 'Scroll to the end to continue.',
    acknowledge: 'I have read and acknowledge the privacy policy.',
    accept: 'accept & continue',
    decline: 'decline',
    review: 'review policy',
    retry: 'retry',
    failed: 'Unable to load or save the privacy policy.'
  ),
  AppLanguage.hungarian: (
    scroll: 'A folytatáshoz görgess a végére.',
    acknowledge: 'Elolvastam és tudomásul vettem az adatvédelmi tájékoztatót.',
    accept: 'elfogadom és folytatom',
    decline: 'elutasítom',
    review: 'tájékoztató megnyitása',
    retry: 'újra',
    failed: 'Nem sikerült betölteni vagy menteni a tájékoztatót.'
  ),
  AppLanguage.french: (
    scroll: 'Faites défiler le texte jusqu’à la fin.',
    acknowledge: 'Je confirme avoir lu la politique de confidentialité.',
    accept: 'accepter et continuer',
    decline: 'refuser',
    review: 'relire la politique',
    retry: 'réessayer',
    failed: 'Impossible de charger ou d’enregistrer la politique.'
  ),
  AppLanguage.czech: (
    scroll: 'Pokračujte posunutím na konec textu.',
    acknowledge:
        'Přečetl/a jsem si zásady ochrany osobních údajů a beru je na vědomí.',
    accept: 'přijmout a pokračovat',
    decline: 'odmítnout',
    review: 'zobrazit zásady',
    retry: 'zkusit znovu',
    failed: 'Zásady se nepodařilo načíst nebo uložit.'
  ),
  AppLanguage.german: (
    scroll: 'Zum Fortfahren bis zum Ende scrollen.',
    acknowledge:
        'Ich habe die Datenschutzerklärung gelesen und zur Kenntnis genommen.',
    accept: 'akzeptieren und weiter',
    decline: 'ablehnen',
    review: 'Erklärung ansehen',
    retry: 'erneut versuchen',
    failed:
        'Die Datenschutzerklärung konnte nicht geladen oder gespeichert werden.'
  ),
  AppLanguage.chinese: (
    scroll: '请滚动至末尾以继续。',
    acknowledge: '我已阅读并知悉隐私政策。',
    accept: '接受并继续',
    decline: '拒绝',
    review: '重新查看隐私政策',
    retry: '重试',
    failed: '无法加载或保存隐私政策。'
  ),
};

class _PrivacyGate extends StatefulWidget {
  const _PrivacyGate({required this.child});
  final Widget child;
  @override
  State<_PrivacyGate> createState() => _PrivacyGateState();
}

class _PrivacyGateState extends State<_PrivacyGate> {
  bool? _accepted;
  bool _failed = false;
  bool _declined = false;
  bool _saving = false;
  AppLanguage? _language;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    try {
      final prefs = await VaultPreferences.open();
      final record = prefs.getString(_policyKey)?.split('|');
      final valid = record != null &&
          record.length == 2 &&
          record.first == _policyVersion &&
          DateTime.tryParse(record.last) != null;
      if (mounted) setState(() => _accepted = valid);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _accept() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final prefs = await VaultPreferences.open();
      final saved = await prefs.setString(_policyKey,
          '$_policyVersion|${DateTime.now().toUtc().toIso8601String()}');
      if (!saved) throw StateError('Save failed');
      if (mounted) setState(() => _accepted = true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_accepted == true) return widget.child;
    final code = Localizations.localeOf(context).languageCode;
    final language = _language ??
        AppLanguage.values.firstWhere((l) => l.code == code,
            orElse: () => AppLanguage.english);
    final labels = _privacyLabels[language]!;
    return PopScope(
        canPop: false,
        child: Scaffold(
            key: const ValueKey('privacy-gate'),
            body: SafeArea(
                child: Center(
                    child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: _failed || _declined
                      ? Column(mainAxisSize: MainAxisSize.min, children: [
                          if (_failed) Text(labels.failed),
                          FilledButton(
                              onPressed: () {
                                setState(() {
                                  _failed = false;
                                  _declined = false;
                                });
                                if (_accepted == null) _check();
                              },
                              child:
                                  Text(_failed ? labels.retry : labels.review))
                        ])
                      : _accepted == null
                          ? const SizedBox.shrink()
                          : Column(children: [
                              Row(children: [
                                const Expanded(
                                    child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                        child: Text('CHECKLIST',
                                            style: TextStyle(
                                                fontSize: 21,
                                                fontWeight: FontWeight.bold)))),
                                const SizedBox(width: 12),
                                Flexible(
                                    child: DropdownButton<AppLanguage>(
                                  value: language,
                                  isExpanded: true,
                                  items: [
                                    for (final l in AppLanguage.values)
                                      DropdownMenuItem(
                                          value: l,
                                          child: Text(_languageNames[l]!,
                                              overflow: TextOverflow.ellipsis))
                                  ],
                                  onChanged: _saving
                                      ? null
                                      : (l) => setState(() => _language = l),
                                )),
                              ]),
                              Expanded(
                                  child: _PolicyReader(
                                      key: ValueKey(language),
                                      language: language,
                                      saving: _saving,
                                      onAccept: _accept,
                                      onDecline: () =>
                                          setState(() => _declined = true))),
                            ])),
            )))));
  }
}

class _PolicyReader extends StatefulWidget {
  const _PolicyReader(
      {super.key,
      required this.language,
      required this.saving,
      required this.onAccept,
      required this.onDecline});
  final AppLanguage language;
  final bool saving;
  final VoidCallback onAccept, onDecline;
  @override
  State<_PolicyReader> createState() => _PolicyReaderState();
}

class _PolicyReaderState extends State<_PolicyReader> {
  final _scroll = ScrollController(keepScrollOffset: false);
  bool _end = false;
  bool _checked = false;
  late Future<String> _document = _load();
  Future<String> _load() async {
    final text = await rootBundle
        .loadString('assets/privacy_policy/${widget.language.code}.md');
    if (!text.startsWith('# ') ||
        !text.contains(_policyVersion) ||
        text.trim().split('\n').length < 3) {
      throw const FormatException();
    }
    return text;
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final labels = _privacyLabels[widget.language]!;
    return FutureBuilder<String>(
        future: _document,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(labels.failed),
              TextButton(
                  onPressed: () => setState(() => _document = _load()),
                  child: Text(labels.retry))
            ]));
          }
          final text = snapshot.data;
          if (text == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return LayoutBuilder(
              builder: (context, bounds) => Column(children: [
                    Expanded(
                        child: NotificationListener<ScrollMetricsNotification>(
                            onNotification: (event) {
                              if (!_end && event.metrics.maxScrollExtent == 0) {
                                WidgetsBinding.instance
                                    .addPostFrameCallback((_) {
                                  if (mounted &&
                                      _scroll.hasClients &&
                                      _scroll.position.maxScrollExtent == 0) {
                                    setState(() => _end = true);
                                  }
                                });
                              }
                              return false;
                            },
                            child: NotificationListener<ScrollNotification>(
                                onNotification: (event) {
                                  if (!_end &&
                                      event.metrics.extentAfter <= 0.5 &&
                                      event.metrics.pixels > 0) {
                                    setState(() => _end = true);
                                  }
                                  return false;
                                },
                                child: Scrollbar(
                                    controller: _scroll,
                                    thumbVisibility: true,
                                    child: SingleChildScrollView(
                                        key: const ValueKey('policy-scroll'),
                                        controller: _scroll,
                                        primary: false,
                                        padding: const EdgeInsets.only(
                                            right: 12, bottom: 12),
                                        child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Semantics(
                                                  header: true,
                                                  child: Text(
                                                      text
                                                          .split('\n')
                                                          .first
                                                          .substring(2),
                                                      style: Theme.of(context)
                                                          .textTheme
                                                          .titleLarge)),
                                              const SizedBox(height: 12),
                                              for (final paragraph in text
                                                  .substring(
                                                      text.indexOf('\n') + 1)
                                                  .trim()
                                                  .split('\n\n'))
                                                Padding(
                                                    padding: const EdgeInsets.only(
                                                        bottom: 12),
                                                    child: paragraph
                                                            .startsWith('## ')
                                                        ? Semantics(
                                                            header: true,
                                                            child: Text(paragraph.substring(3),
                                                                style: Theme.of(context)
                                                                    .textTheme
                                                                    .titleMedium))
                                                        : Text(paragraph,
                                                            style: Theme.of(context)
                                                                .textTheme
                                                                .bodyLarge
                                                                ?.copyWith(
                                                                    height: 1.4))),
                                            ])))))),
                    const Divider(),
                    ConstrainedBox(
                        constraints:
                            BoxConstraints(maxHeight: bounds.maxHeight * .48),
                        child: SingleChildScrollView(
                            primary: false,
                            child: Column(children: [
                              if (!_end) Text(labels.scroll),
                              CheckboxListTile(
                                  key: const ValueKey('policy-check'),
                                  contentPadding: EdgeInsets.zero,
                                  controlAffinity:
                                      ListTileControlAffinity.leading,
                                  title: Text(labels.acknowledge),
                                  value: _checked,
                                  onChanged: !_end || widget.saving
                                      ? null
                                      : (value) => setState(
                                          () => _checked = value == true)),
                              Wrap(
                                  alignment: WrapAlignment.center,
                                  spacing: 10,
                                  children: [
                                    TextButton(
                                        key: const ValueKey('policy-decline'),
                                        onPressed: widget.saving
                                            ? null
                                            : widget.onDecline,
                                        child: Text(labels.decline)),
                                    FilledButton(
                                        key: const ValueKey('policy-accept'),
                                        onPressed:
                                            !_checked || !_end || widget.saving
                                                ? null
                                                : widget.onAccept,
                                        child: Text(labels.accept)),
                                  ]),
                            ]))),
                  ]));
        });
  }
}
