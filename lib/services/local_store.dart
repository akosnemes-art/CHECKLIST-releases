import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute;
import 'package:image/image.dart' as image;
import 'package:path_provider/path_provider.dart';

import '../app_version.dart';
import 'local_vault.dart';
import 'document_transfer.dart';
import 'reminder_service.dart';
import '../models/calendar_backup.dart';
import '../models/calendar_entry.dart';
import '../models/checklist_project.dart';
import '../models/finance.dart';
import '../models/note.dart';

class ChecklistBackup {
  const ChecklistBackup({
    required this.projects,
    required this.notes,
    required this.noteCategories,
    required this.selectedProjectId,
    required this.selectedNoteId,
    this.calendarEntries = const [],
    this.finance,
    this.covers = const {},
  });

  final List<ChecklistProject> projects;
  final List<NoteEntry> notes;
  final List<NoteCategory> noteCategories;
  final String? selectedProjectId;
  final String? selectedNoteId;
  final List<CalendarEntry> calendarEntries;
  final FinanceLedger? finance;
  final Map<String, Uint8List> covers;

  Map<String, Object?> toJson() => {
        'format': 'checklist-backup',
        'schemaVersion': 1,
        'projects': projects.map((p) => p.toJson()).toList(),
        'notes': notes.map((n) => n.toJson()).toList(),
        'noteCategories': noteCategories.map((c) => c.toJson()).toList(),
        'selectedProjectId': selectedProjectId,
        'selectedNoteId': selectedNoteId,
        if (finance case final ledger?) 'finance': ledger.toJson(),
        'calendarEntries':
            calendarEntries.map((entry) => entry.toJson()).toList(),
        if (covers.isNotEmpty)
          'covers':
              covers.map((id, bytes) => MapEntry(id, base64Encode(bytes))),
      };
}

class LocalStore {
  static const _pendingRestoreKey = 'checklist.pendingRestore.v1';
  static const _projectsKey = 'checklist.projects.v1';
  static const _darkModeKey = 'checklist.darkMode.v1';
  static const _themeKey = 'checklist.theme.v1';
  static const _themeColoursKey = 'checklist.themeColours.v1';
  static const _languageKey = 'checklist.language.v1';
  static const _sortKey = 'checklist.sort.v1';
  static const _noteSortKey = 'checklist.noteSort.v1';
  static const _selectedProjectKey = 'checklist.selectedProject.v1';
  static const _heartAnimationKey = 'checklist.heartAnimation.v1';
  static const _notesKey = 'checklist.notes.v1';
  static const _noteCategoriesKey = 'checklist.noteCategories.v1';
  static const _selectedNoteKey = 'checklist.selectedNote.v1';
  static const _welcomeShownKey = 'checklist.welcome.v1';
  static const _lastSeenVersionKey = 'checklist.lastSeenVersion.v1';

  static const _calendarViewKey = 'checklist.calendarView.v1';
  static const _calendarPositionKey = 'checklist.calendarPosition.v1';
  static const _calendarEntriesKey = 'checklist.calendarEntries.v1';
  static const _calendarPaletteKey = 'checklist.calendarPalette.v1';
  static const _calendarWeekNumbersKey = 'checklist.calendarWeekNumbers.v1';
  static const _financeKey = 'checklist.finance.v1';

  Future<bool> loadCalendarWeekNumbers() async {
    final prefs = await VaultPreferences.open();
    return prefs.getBool(_calendarWeekNumbersKey) ?? true;
  }

  Future<void> saveCalendarWeekNumbers(bool enabled) async {
    final prefs = await VaultPreferences.open();
    if (!await prefs.setBool(_calendarWeekNumbersKey, enabled)) {
      throw StateError('Could not save calendar settings.');
    }
  }

  Future<FinanceLedger?> loadFinance() async {
    final prefs = await VaultPreferences.open();
    final data = prefs.getString(_financeKey);
    return data == null ? null : FinanceLedger.fromJson(jsonDecode(data));
  }

  Future<void> saveFinance(FinanceLedger ledger) async {
    final prefs = await VaultPreferences.open();
    if (!await prefs.setString(_financeKey, jsonEncode(ledger.toJson()))) {
      throw StateError('Could not save finance data.');
    }
  }

  Future<List<int?>> loadCalendarPalette() async {
    final preferences = await VaultPreferences.open();
    final values = preferences.getStringList(_calendarPaletteKey) ?? const [];
    return List.generate(6, (index) {
      final value = index < values.length ? int.tryParse(values[index]) : null;
      return isCalendarColour(value) ? value : null;
    });
  }

  Future<void> saveCalendarPalette(List<int?> palette) async {
    final preferences = await VaultPreferences.open();
    final values = palette.map((colour) => colour?.toString() ?? '').toList();
    if (!await preferences.setStringList(_calendarPaletteKey, values)) {
      throw StateError('Could not save calendar colours.');
    }
  }

  Future<List<CalendarEntry>> loadCalendarEntries() async {
    final preferences = await VaultPreferences.open();
    final data = preferences.getString(_calendarEntriesKey);
    return data == null ? [] : decodeCalendarEntries(jsonDecode(data));
  }

  Future<void> saveCalendarEntries(List<CalendarEntry> entries) async {
    final preferences = await VaultPreferences.open();
    if (!await preferences.setString(_calendarEntriesKey,
        jsonEncode(entries.map((entry) => entry.toJson()).toList()))) {
      throw StateError('Could not save calendar entries.');
    }
  }

  Future<({DateTime? date, bool showsMonths})> loadCalendarPosition() async {
    final preferences = await VaultPreferences.open();
    final value = preferences.get(_calendarPositionKey);
    final parts = value is String ? value.split('/') : const <String>[];
    return (
      date: parts.isEmpty ? null : parseCalendarDate(parts.first),
      showsMonths: parts.length == 2 && parts.last == 'months',
    );
  }

  Future<void> saveCalendarPosition(DateTime date, bool showsMonths) async {
    final preferences = await VaultPreferences.open();
    final value =
        '${calendarDateText(date)}/${showsMonths ? 'months' : 'grid'}';
    if (!await preferences.setString(_calendarPositionKey, value)) {
      throw StateError('Could not save the calendar date.');
    }
  }

  Future<String?> loadCalendarView() async {
    final preferences = await VaultPreferences.open();
    final value = preferences.get(_calendarViewKey);
    return value is String ? value : null;
  }

  Future<void> saveCalendarView(String view) async {
    final preferences = await VaultPreferences.open();
    if (!await preferences.setString(_calendarViewKey, view)) {
      throw StateError('Could not save the calendar view.');
    }
  }

  Future<List<ChecklistProject>> loadProjects() async {
    final preferences = await VaultPreferences.open();
    final encoded = preferences.getString(_projectsKey);
    if (encoded == null) return [];

    final decoded = jsonDecode(encoded) as List<dynamic>;
    return decoded
        .map(
          (project) =>
              ChecklistProject.fromJson(project as Map<String, dynamic>),
        )
        .toList();
  }

  Future<void> saveProjects(List<ChecklistProject> projects) async {
    final preferences = await VaultPreferences.open();
    final saved = await preferences.setString(
      _projectsKey,
      jsonEncode(projects.map((project) => project.toJson()).toList()),
    );
    if (!saved) throw StateError('Could not save your projects.');
  }

  Future<List<NoteEntry>> loadNotes() async {
    final preferences = await VaultPreferences.open();
    final encoded = preferences.getString(_notesKey);
    if (encoded == null) return [];

    final decoded = jsonDecode(encoded) as List<dynamic>;
    return decoded
        .map((note) => NoteEntry.fromJson(note as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveNotes(List<NoteEntry> notes) async {
    final preferences = await VaultPreferences.open();
    final saved = await preferences.setString(
      _notesKey,
      jsonEncode(notes.map((note) => note.toJson()).toList()),
    );
    if (!saved) throw StateError('Could not save your notes.');
  }

  Future<List<NoteCategory>> loadNoteCategories() async {
    final preferences = await VaultPreferences.open();
    final encoded = preferences.getString(_noteCategoriesKey);
    if (encoded == null) return [];

    final decoded = jsonDecode(encoded) as List<dynamic>;
    return decoded
        .map(
          (category) => NoteCategory.fromJson(category as Map<String, dynamic>),
        )
        .toList();
  }

  Future<void> saveNoteCategories(List<NoteCategory> categories) async {
    final preferences = await VaultPreferences.open();
    final saved = await preferences.setString(
      _noteCategoriesKey,
      jsonEncode(categories.map((category) => category.toJson()).toList()),
    );
    if (!saved) throw StateError('Could not save your note categories.');
  }

  Future<bool> loadDarkMode() async {
    final preferences = await VaultPreferences.open();
    return preferences.getBool(_darkModeKey) ?? true;
  }

  Future<void> saveDarkMode(bool isDark) async {
    final preferences = await VaultPreferences.open();
    final saved = await preferences.setBool(_darkModeKey, isDark);
    if (!saved) throw StateError('Could not save the appearance setting.');
  }

  Future<String?> loadTheme() async {
    final preferences = await VaultPreferences.open();
    return preferences.getString(_themeKey);
  }

  Future<void> saveTheme(String theme) async {
    final preferences = await VaultPreferences.open();
    final saved = await preferences.setString(_themeKey, theme);
    if (!saved) throw StateError('Could not save the theme setting.');
  }

  Future<Map<String, Map<String, int>>> loadThemeColours() async {
    final preferences = await VaultPreferences.open();
    final encoded = preferences.getString(_themeColoursKey);
    if (encoded == null) return {};
    try {
      final decoded = jsonDecode(encoded);
      if (decoded is! Map<String, dynamic>) return {};
      return {
        for (final theme in decoded.entries)
          if (theme.value case final Map<String, dynamic> values)
            theme.key: {
              for (final colour in values.entries)
                if (colour.value case final int argb
                    when argb >= 0xff000000 && argb <= 0xffffffff)
                  colour.key: argb,
            },
      };
    } on FormatException {
      return {};
    }
  }

  Future<void> saveThemeColours(Map<String, Map<String, int>> colours) async {
    final preferences = await VaultPreferences.open();
    final saved =
        await preferences.setString(_themeColoursKey, jsonEncode(colours));
    if (!saved) throw StateError('Could not save the theme colours.');
  }

  Future<String?> loadLanguage() async {
    final preferences = await VaultPreferences.open();
    return preferences.getString(_languageKey);
  }

  Future<void> saveLanguage(String language) async {
    final preferences = await VaultPreferences.open();
    final saved = await preferences.setString(_languageKey, language);
    if (!saved) throw StateError('Could not save the language setting.');
    await ReminderService().setAlarmLanguage(language);
  }

  Future<Uint8List> createBackupBytes({bool includeCovers = false}) async {
    final results = await Future.wait<Object?>([
      loadProjects(),
      loadNotes(),
      loadNoteCategories(),
      loadSelectedProjectId(),
      loadSelectedNoteId(),
      loadCalendarEntries(),
      loadFinance(),
    ]);
    final projects = results[0]! as List<ChecklistProject>;
    final covers = <String, Uint8List>{};
    if (includeCovers) {
      for (final project in projects) {
        final path = project.coverImagePath;
        if (path != null) covers[project.id] = await readCoverBytes(path);
      }
    }
    final backup = ChecklistBackup(
      projects: projects,
      notes: results[1]! as List<NoteEntry>,
      noteCategories: results[2]! as List<NoteCategory>,
      selectedProjectId: results[3] as String?,
      selectedNoteId: results[4] as String?,
      calendarEntries: results[5]! as List<CalendarEntry>,
      finance: results[6] as FinanceLedger?,
      covers: covers,
    );
    final payload = {
      ...backup.toJson(),
      'appVersion': checklistVersion,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
    };
    return Uint8List.fromList(
      utf8.encode(jsonEncode(payload)),
    );
  }

  ChecklistBackup decodeBackup(Uint8List bytes, {bool allowCovers = false}) {
    if (bytes.isEmpty) throw const FormatException('The backup file is empty.');
    return _decodeBackupText(utf8.decode(bytes), allowCovers: allowCovers);
  }

  ChecklistBackup _decodeBackupText(String text, {bool allowCovers = false}) {
    final decoded = jsonDecode(text);
    if (decoded is! Map<String, dynamic> ||
        decoded['format'] != 'checklist-backup' ||
        decoded['schemaVersion'] != 1) {
      throw const FormatException('This is not a supported CHECKLIST backup.');
    }

    List<Map<String, dynamic>> mapsFor(String key) {
      final value = decoded[key];
      if (value is! List<dynamic>) {
        throw FormatException('The backup is missing $key.');
      }
      return value.map((item) {
        if (item is! Map<String, dynamic>) {
          throw FormatException('The backup contains invalid $key data.');
        }
        return item;
      }).toList();
    }

    final projects = mapsFor('projects').map((json) {
      // Cover files live in app-private storage and are deliberately not
      // restored as broken paths on another installation.
      return ChecklistProject.fromJson({...json, 'coverImagePath': null});
    }).toList();
    if (projects.isEmpty) {
      throw const FormatException('The backup does not contain a checklist.');
    }
    final notes = mapsFor('notes').map(NoteEntry.fromJson).toList();
    final categories =
        mapsFor('noteCategories').map(NoteCategory.fromJson).toList();
    void checkIds(Iterable<String> ids) {
      final seen = <String>{};
      for (final id in ids) {
        if (id.isEmpty || !seen.add(id)) {
          throw const FormatException(
              'The backup contains a missing or repeated ID.');
        }
      }
    }

    checkIds(projects.map((p) => p.id));
    checkIds(notes.map((n) => n.id));
    checkIds(categories.map((c) => c.id));
    for (final project in projects) {
      checkIds(project.tasks.map((t) => t.id));
    }
    final selectedProjectId = decoded['selectedProjectId'] as String?;
    final selectedNoteId = decoded['selectedNoteId'] as String?;
    final covers = <String, Uint8List>{};
    if (allowCovers && decoded['covers'] != null) {
      final images = decoded['covers'];
      final ids = projects.map((project) => project.id).toSet();
      if (images is! Map<String, dynamic>) {
        throw const FormatException('Invalid backup images.');
      }
      for (final entry in images.entries) {
        final encoded = entry.value;
        if (!ids.contains(entry.key) ||
            encoded is! String ||
            encoded.isEmpty ||
            encoded.length > 16 * 1024 * 1024) {
          throw const FormatException('Invalid backup image.');
        }
        final bytes = base64Decode(encoded);
        final decoder = image.findDecoderForData(bytes);
        final info = decoder?.startDecode(bytes);
        if (info == null ||
            info.width <= 0 ||
            info.height <= 0 ||
            info.width * info.height > 16000000) {
          throw const FormatException('Invalid backup image.');
        }
        covers[entry.key] = bytes;
      }
    }
    return ChecklistBackup(
      projects: projects,
      notes: notes,
      noteCategories: categories,
      calendarEntries: decoded.containsKey('calendarEntries')
          ? decodeCalendarEntries(decoded['calendarEntries'])
          : const [],
      finance: decoded.containsKey('finance')
          ? FinanceLedger.fromJson(decoded['finance'])
          : null,
      covers: covers,
      selectedProjectId: projects.any((item) => item.id == selectedProjectId)
          ? selectedProjectId
          : projects.first.id,
      selectedNoteId: notes.any((item) => item.id == selectedNoteId)
          ? selectedNoteId
          : (notes.isEmpty ? null : notes.first.id),
    );
  }

  Future<void> restoreBackup(ChecklistBackup backup) async {
    final prefs = await VaultPreferences.open();
    if (!await prefs.setString(
        _pendingRestoreKey, jsonEncode(backup.toJson()))) {
      throw StateError('Could not start the backup import.');
    }
    await _finishRestore(prefs, backup);
  }

  Future<void> recoverPendingRestore() async {
    final prefs = await VaultPreferences.open();
    final pending = prefs.getString(_pendingRestoreKey);
    if (pending != null) {
      await _finishRestore(
          prefs, _decodeBackupText(pending, allowCovers: true));
    }
  }

  Future<void> _finishRestore(
      VaultPreferences prefs, ChecklistBackup backup) async {
    // Replacing these keys is idempotent. On interruption the journal survives.
    for (final project in backup.projects) {
      final bytes = backup.covers[project.id];
      if (bytes != null) project.coverImagePath = await saveCoverBytes(bytes);
    }
    await Future.wait([
      saveProjects(backup.projects),
      saveNotes(backup.notes),
      saveCalendarEntries(backup.calendarEntries),
      if (backup.finance case final ledger?) saveFinance(ledger),
      saveNoteCategories(backup.noteCategories),
      saveSelectedProjectId(
        backup.selectedProjectId ?? backup.projects.first.id,
      ),
      saveSelectedNoteId(backup.selectedNoteId),
    ]);
    if (!await prefs.remove(_pendingRestoreKey)) {
      throw StateError('Could not finish the backup import.');
    }
  }

  Future<bool> loadHeartAnimationEnabled() async {
    final preferences = await VaultPreferences.open();
    return preferences.getBool(_heartAnimationKey) ?? false;
  }

  Future<void> saveHeartAnimationEnabled(bool enabled) async {
    final preferences = await VaultPreferences.open();
    final saved = await preferences.setBool(_heartAnimationKey, enabled);
    if (!saved) throw StateError('could not save the heart animation setting.');
  }

  Future<String?> loadSort() async {
    final preferences = await VaultPreferences.open();
    return preferences.getString(_sortKey);
  }

  Future<void> saveSort(String sort) async {
    final preferences = await VaultPreferences.open();
    final saved = await preferences.setString(_sortKey, sort);
    if (!saved) throw StateError('Could not save the project sort order.');
  }

  Future<String?> loadNoteSort() async {
    final preferences = await VaultPreferences.open();
    return preferences.getString(_noteSortKey);
  }

  Future<void> saveNoteSort(String sort) async {
    final preferences = await VaultPreferences.open();
    final saved = await preferences.setString(_noteSortKey, sort);
    if (!saved) throw StateError('Could not save the note sort order.');
  }

  Future<bool> loadWelcomeShown() async {
    final preferences = await VaultPreferences.open();
    return preferences.getBool(_welcomeShownKey) ?? false;
  }

  Future<void> saveWelcomeShown() async {
    final preferences = await VaultPreferences.open();
    final saved = await preferences.setBool(_welcomeShownKey, true);
    if (!saved) throw StateError('Could not save the welcome setting.');
  }

  Future<String?> loadLastSeenVersion() async {
    final preferences = await VaultPreferences.open();
    return preferences.getString(_lastSeenVersionKey);
  }

  Future<void> saveLastSeenVersion(String version) async {
    final preferences = await VaultPreferences.open();
    final saved = await preferences.setString(_lastSeenVersionKey, version);
    if (!saved) throw StateError('Could not save the last seen version.');
  }

  Future<String?> loadSelectedProjectId() async {
    final preferences = await VaultPreferences.open();
    return preferences.getString(_selectedProjectKey);
  }

  Future<void> saveSelectedProjectId(String projectId) async {
    final preferences = await VaultPreferences.open();
    final saved = await preferences.setString(_selectedProjectKey, projectId);
    if (!saved) throw StateError('Could not save the selected checklist.');
  }

  Future<String?> loadSelectedNoteId() async {
    final preferences = await VaultPreferences.open();
    return preferences.getString(_selectedNoteKey);
  }

  Future<void> saveSelectedNoteId(String? noteId) async {
    final preferences = await VaultPreferences.open();
    final saved = noteId == null
        ? await preferences.remove(_selectedNoteKey)
        : await preferences.setString(_selectedNoteKey, noteId);
    if (!saved) throw StateError('Could not save the selected note.');
  }

  Future<String> saveCoverBytes(
    Uint8List bytes, {
    String extension = '.png',
  }) async {
    if (bytes.isEmpty) throw StateError('The selected image is empty.');
    if (LocalVault.enabled) {
      final name = 'cover_${LocalVault.randomId()}.png';
      final root = await LocalVault.directory();
      await LocalVault.write(
          File('${root.path}/covers/$name.sealed'), 'cover:$name', bytes);
      return name;
    }
    final coversDirectory = await _coverDirectory();
    final safeExtension = extension == '.jpg' ? '.jpg' : '.png';
    final destination = File(
      '${coversDirectory.path}/cover_${DateTime.now().microsecondsSinceEpoch}$safeExtension',
    );
    await destination.writeAsBytes(bytes, flush: true);
    return destination.path;
  }

  Future<Uint8List> readCoverBytes(String path) async {
    if (!LocalVault.enabled) return File(path).readAsBytes();
    final name = _coverName(path);
    final root = await LocalVault.directory();
    return LocalVault.read(
        File('${root.path}/covers/$name.sealed'), 'cover:$name');
  }

  String _coverName(String path) {
    final name = File(path).uri.pathSegments.last;
    if (!VaultPreferences.isCoverName(name)) {
      throw const FormatException('Invalid cover image.');
    }
    return name;
  }

  Future<String> cropAndSaveCameraCover(
    Uint8List source, {
    required double aspectRatio,
  }) async {
    if (source.isEmpty || source.length > DocumentInput.cover.maxBytes) {
      throw const FormatException('Invalid camera image.');
    }
    final bytes = await compute(_cropCameraCover, (source, aspectRatio));
    return saveCoverBytes(bytes, extension: '.jpg');
  }

  static Uint8List _cropCameraCover((Uint8List, double) request) {
    final (bytes, aspectRatio) = request;
    final decoder = image.findDecoderForData(bytes);
    final info = decoder?.startDecode(bytes);
    if (info == null || info.width * info.height > 16000000) {
      throw const FormatException('Invalid camera image.');
    }
    final decoded = decoder!.decodeFrame(0);
    if (decoded == null) throw const FormatException('Invalid camera image.');
    final oriented = image.bakeOrientation(decoded);
    var cropWidth = oriented.width;
    var cropHeight = (cropWidth / aspectRatio).round();
    if (cropHeight > oriented.height) {
      cropHeight = oriented.height;
      cropWidth = (cropHeight * aspectRatio).round();
    }
    final cropped = image.copyCrop(
      oriented,
      x: ((oriented.width - cropWidth) / 2).round(),
      y: ((oriented.height - cropHeight) / 2).round(),
      width: cropWidth,
      height: cropHeight,
    );
    return image.encodeJpg(cropped, quality: 92);
  }

  Future<void> deleteCover(String? path) async {
    if (path == null || path.isEmpty) return;
    if (LocalVault.enabled) {
      final name = _coverName(path);
      final root = await LocalVault.directory();
      final encrypted = File('${root.path}/covers/$name.sealed');
      if (await FileSystemEntity.type(encrypted.path, followLinks: false) ==
          FileSystemEntityType.file) {
        await encrypted.delete();
      }
      return;
    }

    final supportDirectory = await getApplicationSupportDirectory();
    final coversDirectory = Directory('${supportDirectory.path}/covers');
    final cover = File(path).absolute;
    // Cover images are direct children. Ignore nested paths and symbolic links.
    if (cover.parent.path != coversDirectory.absolute.path ||
        await FileSystemEntity.type(coversDirectory.path, followLinks: false) !=
            FileSystemEntityType.directory ||
        await FileSystemEntity.type(cover.path, followLinks: false) !=
            FileSystemEntityType.file) {
      return;
    }
    await cover.delete();
  }

  Future<Directory> _coverDirectory() async {
    final supportDirectory = await getApplicationSupportDirectory();
    final coversDirectory = Directory('${supportDirectory.path}/covers');
    await coversDirectory.create(recursive: true);
    return coversDirectory;
  }
}
