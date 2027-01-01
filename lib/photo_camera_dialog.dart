part of 'main.dart';

const _photoChannel = MethodChannel('checklist/photo');

Future<Uint8List?> _capturePhoto(BuildContext context,
    {required bool forCover}) async {
  final bytes = defaultTargetPlatform == TargetPlatform.iOS
      ? await _photoChannel.invokeMethod<Uint8List>('capture')
      : await showDialog<Uint8List>(
          context: context,
          barrierDismissible: false,
          builder: (_) => _PhotoCameraDialog(forCover: forCover));
  if (bytes != null &&
      (bytes.isEmpty || bytes.length > DocumentInput.receipt.maxBytes)) {
    throw const FormatException('Invalid camera image.');
  }
  return bytes;
}

class _PhotoCameraDialog extends StatefulWidget {
  const _PhotoCameraDialog({required this.forCover});
  final bool forCover;
  @override
  State<_PhotoCameraDialog> createState() => _PhotoCameraDialogState();
}

class _PhotoCameraDialogState extends State<_PhotoCameraDialog>
    with WidgetsBindingObserver {
  bool _front = false;
  bool _capturing = false;
  int _generation = 0;
  Map<String, dynamic>? _preview;
  String? _error;
  double get _aspectRatio => widget.forCover ? _coverAspectRatio : 3 / 4;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _open();
  }

  Future<void> _open() async {
    final token = ++_generation;
    setState(() {
      _preview = null;
      _error = null;
    });
    try {
      final result =
          await _photoChannel.invokeMapMethod<String, dynamic>('open', _front);
      if (mounted && token == _generation) setState(() => _preview = result!);
    } catch (e) {
      if (mounted && token == _generation) {
        setState(() => _error = e is PlatformException && e.code == 'permission'
            ? 'Camera permission is needed to take a photo.'
            : 'The camera could not be opened.');
      }
    }
  }

  Future<void> _close() async {
    ++_generation;
    try {
      await _photoChannel.invokeMethod<void>('close');
    } on MissingPluginException {
      return;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden &&
        ModalRoute.isCurrentOf(context) == true) {
      unawaited(_close());
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_close());
    super.dispose();
  }

  Future<void> _takePicture() async {
    setState(() => _capturing = true);
    final token = _generation;
    try {
      final bytes = await _photoChannel.invokeMethod<Uint8List>('capture');
      if (mounted && token == _generation) Navigator.pop(context, bytes);
    } catch (_) {
      if (mounted && token == _generation) {
        setState(() {
          _capturing = false;
          _error = 'The camera photo could not be opened.';
        });
      }
    }
  }

  Widget _cameraFrame(Widget child) {
    final theme = Theme.of(context);
    final pastel = theme.appearance == AppTheme.pastel;
    return _pastelLift(
      theme,
      AspectRatio(
        key: ValueKey(
            widget.forCover ? 'cover-camera-frame' : 'receipt-camera-frame'),
        aspectRatio: _aspectRatio,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: pastel
                ? null
                : _copperRim(
                    theme,
                    Border.all(
                      color: theme.metalPalette?.checklistAccent ??
                          _defaultNoteBlue,
                      width: 3,
                    )),
          ),
          child: Padding(
            padding: EdgeInsets.all(pastel ? 5 : 3),
            child: pastel
                ? ClipRRect(
                    borderRadius: _pastelRadius(theme, scale: .75),
                    child: child)
                : ClipRect(child: child),
          ),
        ),
      ),
      colour: theme.colorScheme.surfaceContainer,
      inset: true,
    );
  }

  Widget _previewTexture(Map<String, dynamic> camera) {
    // SurfaceTexture already rotates the pixels. Only swap the layout axes.
    final swap = (camera['turns'] as int).isOdd;
    return SizedBox(
      width: (camera[swap ? 'height' : 'width'] as int).toDouble(),
      height: (camera[swap ? 'width' : 'height'] as int).toDouble(),
      child: Texture(
          textureId: camera['texture'] as int,
          filterQuality: FilterQuality.low),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = _preview;
    final opening = controller == null;
    return _popupAlert(
      context,
      key: ValueKey(
          widget.forCover ? 'cover-camera-dialog' : 'receipt-camera-dialog'),
      title: const AppText('camera'),
      content: SizedBox(
        width: widget.forCover ? 560 : 320,
        child: _cameraFrame(
          _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: AppText(_error!, textAlign: TextAlign.center),
                  ),
                )
              : controller == null
                  ? const Center(child: CircularProgressIndicator())
                  : FittedBox(
                      fit: BoxFit.cover,
                      clipBehavior: Clip.hardEdge,
                      child: _previewTexture(controller)),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _capturing ? null : () => Navigator.pop(context),
          child: const AppText('cancel'),
        ),
        if (controller?['switch'] == true)
          IconButton(
            key: const ValueKey('switch-camera'),
            tooltip: localizeText(
              context,
              !_front ? 'switch to front camera' : 'switch to back camera',
            ),
            onPressed: _capturing || opening
                ? null
                : () {
                    _front = !_front;
                    _open();
                  },
            icon: const _AppIcon(Icons.cameraswitch_outlined),
          ),
        FilledButton.icon(
          key: ValueKey(
              widget.forCover ? 'take-cover-photo' : 'take-receipt-photo'),
          onPressed: controller == null || _error != null || _capturing
              ? null
              : _takePicture,
          icon: _capturing
              ? const SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const _AppIcon(Icons.camera_alt_outlined),
          style: _cyberpunkCutAction(context),
          label: const AppText('take photo'),
        ),
      ],
    );
  }
}
