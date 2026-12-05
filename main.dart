import 'dart:async';
import 'dart:convert';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

const kBg = Color(0xFF0A0A0A);
const kCard = Color(0xFF161616);
const kAccent = Color(0xFF14B8A6);
const kRed = Color(0xFFEF4444);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations(DeviceOrientation.values);
  runApp(const PrompterApp());
}

TextTheme _boldTheme() {
  final t = ThemeData.dark().textTheme.apply(fontFamily: 'Poppins');
  TextStyle? b(TextStyle? s) => s?.copyWith(fontWeight: FontWeight.w700);
  return t.copyWith(
    displayLarge: b(t.displayLarge),
    displayMedium: b(t.displayMedium),
    displaySmall: b(t.displaySmall),
    headlineLarge: b(t.headlineLarge),
    headlineMedium: b(t.headlineMedium),
    headlineSmall: b(t.headlineSmall),
    titleLarge: b(t.titleLarge),
    titleMedium: b(t.titleMedium),
    titleSmall: b(t.titleSmall),
    bodyLarge: b(t.bodyLarge),
    bodyMedium: b(t.bodyMedium),
    bodySmall: b(t.bodySmall),
    labelLarge: b(t.labelLarge),
    labelMedium: b(t.labelMedium),
    labelSmall: b(t.labelSmall),
  );
}

class PrompterApp extends StatelessWidget {
  const PrompterApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Beleprompter',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,
        fontFamily: 'Poppins',
        scaffoldBackgroundColor: kBg,
        colorScheme: const ColorScheme.dark(primary: kAccent, surface: kBg),
        textTheme: _boldTheme(),
        appBarTheme: const AppBarTheme(
          backgroundColor: kBg,
          elevation: 0,
          titleTextStyle: TextStyle(
              fontFamily: 'Poppins',
              fontWeight: FontWeight.w700,
              fontSize: 28,
              color: Colors.white),
        ),
      ),
      home: const HomePage(),
    );
  }
}

// ---------------------------------------------------------------- model

class Script {
  String id;
  String title;
  String body;
  int updated;
  Script({required this.id, required this.title, required this.body, required this.updated});

  int get words => body.trim().isEmpty ? 0 : body.trim().split(RegExp(r'\s+')).length;

  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'body': body, 'updated': updated};
  factory Script.fromJson(Map<String, dynamic> j) => Script(
      id: j['id'], title: j['title'], body: j['body'], updated: j['updated']);
}

class Store {
  static const _key = 'scripts_v1';
  static Future<List<Script>> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_key);
    if (raw == null) return [];
    final list = (jsonDecode(raw) as List).map((e) => Script.fromJson(e)).toList();
    list.sort((a, b) => b.updated.compareTo(a.updated));
    return list;
  }

  static Future<void> save(List<Script> list) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_key, jsonEncode(list.map((e) => e.toJson()).toList()));
  }
}

// ---------------------------------------------------------------- home

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Script> _scripts = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final l = await Store.load();
    if (mounted) setState(() { _scripts = l; _loading = false; });
  }

  Future<void> _open(Script? s) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => EditorPage(script: s)));
    _reload();
  }

  Future<void> _delete(Script s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: kCard,
        title: const Text('Delete script?'),
        content: Text(s.title),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete', style: TextStyle(color: kRed))),
        ],
      ),
    );
    if (ok == true) {
      _scripts.removeWhere((e) => e.id == s.id);
      await Store.save(_scripts);
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Beleprompter')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: kAccent,
        foregroundColor: Colors.black,
        onPressed: () => _open(null),
        icon: const Icon(Icons.add_rounded, size: 28),
        label: const Text('New Script', style: TextStyle(fontSize: 18)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _scripts.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Text('No scripts yet.\nTap "New Script" to start.',
                        textAlign: TextAlign.center, style: TextStyle(fontSize: 20, color: Colors.white54)),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                  itemCount: _scripts.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) {
                    final s = _scripts[i];
                    return Material(
                      color: kCard,
                      borderRadius: BorderRadius.circular(20),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => _open(s),
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Row(children: [
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(s.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 20)),
                                const SizedBox(height: 4),
                                Text('${s.words} words', style: const TextStyle(fontSize: 14, color: Colors.white54)),
                              ]),
                            ),
                            IconButton(icon: const Icon(Icons.delete_outline_rounded, color: Colors.white54), onPressed: () => _delete(s)),
                            IconButton(
                              icon: const Icon(Icons.play_circle_fill_rounded, color: kAccent, size: 40),
                              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PrompterPage(script: s))),
                            ),
                          ]),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}

// ---------------------------------------------------------------- editor

class EditorPage extends StatefulWidget {
  final Script? script;
  const EditorPage({super.key, this.script});
  @override
  State<EditorPage> createState() => _EditorPageState();
}

class _EditorPageState extends State<EditorPage> {
  late final TextEditingController _title = TextEditingController(text: widget.script?.title ?? '');
  late final TextEditingController _body = TextEditingController(text: widget.script?.body ?? '');
  late String _id = widget.script?.id ?? DateTime.now().millisecondsSinceEpoch.toString();

  Future<Script> _save() async {
    final list = await Store.load();
    final s = Script(
      id: _id,
      title: _title.text.trim().isEmpty ? 'Untitled' : _title.text.trim(),
      body: _body.text,
      updated: DateTime.now().millisecondsSinceEpoch,
    );
    list.removeWhere((e) => e.id == s.id);
    list.insert(0, s);
    await Store.save(list);
    return s;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Script'),
        actions: [
          TextButton.icon(
            onPressed: () async {
              await _save();
              if (mounted) Navigator.pop(context);
            },
            icon: const Icon(Icons.check_rounded),
            label: const Text('Save', style: TextStyle(fontSize: 16)),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: Column(children: [
          TextField(
            controller: _title,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            decoration: const InputDecoration(hintText: 'Title', border: InputBorder.none),
          ),
          const Divider(color: Colors.white12),
          Expanded(
            child: TextField(
              controller: _body,
              maxLines: null,
              expands: true,
              textAlignVertical: TextAlignVertical.top,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, height: 1.5),
              decoration: const InputDecoration(hintText: 'Type or paste your script here...', border: InputBorder.none),
            ),
          ),
        ]),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            height: 58,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: kAccent, foregroundColor: Colors.black, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
              onPressed: () async {
                final s = await _save();
                if (!mounted) return;
                Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => PrompterPage(script: s)));
              },
              icon: const Icon(Icons.videocam_rounded, size: 28),
              label: const Text('Start Prompter', style: TextStyle(fontSize: 18)),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- prompter

class PrompterPage extends StatefulWidget {
  final Script script;
  const PrompterPage({super.key, required this.script});
  @override
  State<PrompterPage> createState() => _PrompterPageState();
}

class _PrompterPageState extends State<PrompterPage> {
  CameraController? _cam;
  List<CameraDescription> _cams = [];
  int _camIndex = 0;
  ResolutionPreset _res = ResolutionPreset.veryHigh; // 1080p
  String? _error;

  final ScrollController _scroll = ScrollController();
  Timer? _timer;
  Timer? _hideTimer;

  bool _playing = false;
  bool _controls = true;
  bool _mirror = false;
  bool _recording = false;
  bool _countdownOn = true;
  int? _count;

  double _speed = 80; // pixels per second
  double _size = 64;
  double _opacity = 0.45;
  int _colorIdx = 0;
  static const _colors = [Colors.white, Color(0xFFFFEB3B), Color(0xFF69F0AE)];

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable();
    _initCams();
  }

  @override
  void dispose() {
    WakelockPlus.disable();
    _timer?.cancel();
    _hideTimer?.cancel();
    _scroll.dispose();
    _cam?.dispose();
    super.dispose();
  }

  void _toast(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m), duration: const Duration(seconds: 2)));
  }

  // ---- camera
  Future<void> _initCams() async {
    try {
      _cams = await availableCameras();
      if (_cams.isEmpty) {
        setState(() => _error = 'No camera found');
        return;
      }
      final f = _cams.indexWhere((c) => c.lensDirection == CameraLensDirection.front);
      await _setCam(f < 0 ? 0 : f);
    } catch (e) {
      setState(() => _error = 'Camera error: $e');
    }
  }

  Future<void> _setCam(int i) async {
    final old = _cam;
    setState(() => _cam = null);
    await old?.dispose();
    final c = CameraController(_cams[i], _res, enableAudio: true);
    try {
      await c.initialize();
    } on CameraException catch (e) {
      setState(() => _error = e.code == 'CameraAccessDenied' || e.code == 'AudioAccessDenied'
          ? 'Please allow Camera and Microphone permission in phone Settings.'
          : 'Camera error: ${e.description ?? e.code}');
      return;
    }
    if (!mounted) return;
    setState(() { _cam = c; _camIndex = i; _error = null; });
  }

  Future<void> _flip() async {
    if (_recording || _cams.length < 2) return;
    final dir = _cams[_camIndex].lensDirection;
    final next = _cams.indexWhere((c) => c.lensDirection != dir);
    if (next >= 0) await _setCam(next);
  }

  Future<void> _setQuality(ResolutionPreset r) async {
    if (_recording) return;
    _res = r;
    await _setCam(_camIndex);
  }

  // ---- scrolling
  void _startScroll() {
    _timer?.cancel();
    var last = DateTime.now();
    _timer = Timer.periodic(const Duration(milliseconds: 16), (_) {
      final now = DateTime.now();
      final dt = now.difference(last).inMicroseconds / 1e6;
      last = now;
      if (!_scroll.hasClients) return;
      final max = _scroll.position.maxScrollExtent;
      final next = _scroll.offset + _speed * dt;
      if (next >= max) {
        _scroll.jumpTo(max);
        _pause();
      } else {
        _scroll.jumpTo(next);
      }
    });
  }

  void _pause() {
    _timer?.cancel();
    if (mounted) setState(() => _playing = false);
  }

  Future<bool> _runCountdown() async {
    if (!_countdownOn) return true;
    for (var i = 3; i > 0; i--) {
      if (!mounted) return false;
      setState(() => _count = i);
      await Future.delayed(const Duration(seconds: 1));
    }
    if (mounted) setState(() => _count = null);
    return mounted;
  }

  Future<void> _togglePlay() async {
    if (_playing) {
      _pause();
      return;
    }
    if (!await _runCountdown()) return;
    setState(() => _playing = true);
    _startScroll();
    _scheduleHide();
  }

  void _reset() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _scheduleHide() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 5), () {
      if (mounted && _playing) setState(() => _controls = false);
    });
  }

  // ---- recording
  Future<void> _toggleRec() async {
    final c = _cam;
    if (c == null || !c.value.isInitialized) return;
    try {
      if (_recording) {
        final f = await c.stopVideoRecording();
        setState(() => _recording = false);
        _pause();
        try {
          await Gal.putVideo(f.path);
          _toast('Video saved to gallery');
        } catch (_) {
          _toast('Could not save video');
        }
      } else {
        if (!await _runCountdown()) return;
        await c.startVideoRecording();
        setState(() { _recording = true; _playing = true; });
        _startScroll();
        _scheduleHide();
      }
    } catch (e) {
      _toast('Recording error');
    }
  }

  Future<void> _close() async {
    if (_recording) {
      try { await _cam?.stopVideoRecording(); } catch (_) {}
    }
    if (mounted) Navigator.pop(context);
  }

  // ---- UI
  Widget _preview(Size size) {
    final c = _cam;
    if (_error != null) {
      return Center(child: Padding(padding: const EdgeInsets.all(32), child: Text(_error!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18))));
    }
    if (c == null || !c.value.isInitialized) return const Center(child: CircularProgressIndicator());
    var scale = size.aspectRatio * c.value.aspectRatio;
    if (scale < 1) scale = 1 / scale;
    return ClipRect(child: Transform.scale(scale: scale, child: Center(child: CameraPreview(c))));
  }

  Widget _script(Size size) {
    final text = Text(
      widget.script.body.isEmpty ? '(empty script)' : widget.script.body,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontFamily: 'Poppins',
        fontWeight: FontWeight.w800,
        fontSize: _size,
        height: 1.4,
        color: _colors[_colorIdx],
      ),
    );
    Widget w = SingleChildScrollView(
      controller: _scroll,
      physics: const ClampingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(28, size.height * 0.42, 28, size.height * 0.8),
      child: SizedBox(width: double.infinity, child: text),
    );
    if (_mirror) w = Transform.scale(scaleX: -1, child: w);
    return w;
  }

  Widget _slider(String label, double v, double min, double max, ValueChanged<double> cb, String shown) {
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Text('$label  $shown', style: const TextStyle(fontSize: 13, color: Colors.white70)),
      SizedBox(
        height: 30,
        child: SliderTheme(
          data: SliderTheme.of(context).copyWith(activeTrackColor: kAccent, thumbColor: kAccent, inactiveTrackColor: Colors.white24, trackHeight: 4),
          child: Slider(value: v.clamp(min, max).toDouble(), min: min, max: max, onChanged: (x) { cb(x); _scheduleHide(); }),
        ),
      ),
    ]);
  }

  Widget _iconBtn(IconData i, VoidCallback onTap, {bool active = false, Color? color}) {
    return IconButton(
      onPressed: () { onTap(); if (_playing) _scheduleHide(); },
      icon: Icon(i, size: 28, color: color ?? (active ? kAccent : Colors.white)),
      style: IconButton.styleFrom(backgroundColor: Colors.white10),
    );
  }

  Widget _panel(bool land) {
    final sliders = [
      _slider('Speed', _speed, 10, 400, (v) => setState(() => _speed = v), '${_speed.round()}'),
      _slider('Size', _size, 40, 140, (v) => setState(() => _size = v), '${_size.round()}'),
      _slider('Dim', _opacity, 0, 0.9, (v) => setState(() => _opacity = v), '${(_opacity * 100).round()}%'),
    ];
    return Container(
      margin: EdgeInsets.fromLTRB(12, 0, land ? 110 : 12, 12),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.78), borderRadius: BorderRadius.circular(24)),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        land
            ? Row(children: [for (final s in sliders) Expanded(child: s)])
            : Column(children: sliders),
        const SizedBox(height: 4),
        Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          _iconBtn(_playing ? Icons.pause_rounded : Icons.play_arrow_rounded, _togglePlay, color: kAccent),
          _iconBtn(Icons.replay_rounded, _reset),
          _iconBtn(Icons.flip_rounded, () => setState(() => _mirror = !_mirror), active: _mirror),
          _iconBtn(Icons.timer_rounded, () => setState(() => _countdownOn = !_countdownOn), active: _countdownOn),
          _iconBtn(Icons.palette_rounded, () => setState(() => _colorIdx = (_colorIdx + 1) % _colors.length), color: _colors[_colorIdx]),
          PopupMenuButton<ResolutionPreset>(
            color: kCard,
            onSelected: _setQuality,
            icon: const Icon(Icons.high_quality_rounded, size: 28),
            itemBuilder: (_) => const [
              PopupMenuItem(value: ResolutionPreset.high, child: Text('720p')),
              PopupMenuItem(value: ResolutionPreset.veryHigh, child: Text('1080p')),
              PopupMenuItem(value: ResolutionPreset.ultraHigh, child: Text('4K (if supported)')),
            ],
          ),
        ]),
      ]),
    );
  }

  Widget _recButton() {
    return GestureDetector(
      onTap: _toggleRec,
      child: Container(
        width: 84,
        height: 84,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 5)),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(color: kRed, borderRadius: BorderRadius.circular(_recording ? 14 : 40)),
          margin: EdgeInsets.all(_recording ? 14 : 0),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final land = size.width > size.height;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) { if (!didPop) _close(); },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () { setState(() => _controls = !_controls); if (_controls && _playing) _scheduleHide(); },
          child: Stack(fit: StackFit.expand, children: [
            _preview(size),
            Container(color: Colors.black.withValues(alpha: _opacity)),
            _script(size),
            // reading guide
            Positioned(
              left: 0,
              right: 0,
              top: size.height * 0.42 - 4,
              child: IgnorePointer(child: Container(height: 4, color: kAccent.withValues(alpha: 0.7))),
            ),
            // top bar
            SafeArea(
              child: Align(
                alignment: Alignment.topCenter,
                child: AnimatedOpacity(
                  opacity: _controls ? 1 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: IgnorePointer(
                    ignoring: !_controls,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        _iconBtn(Icons.close_rounded, _close),
                        if (_recording)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                            decoration: BoxDecoration(color: kRed, borderRadius: BorderRadius.circular(20)),
                            child: const Text('REC', style: TextStyle(fontSize: 14)),
                          ),
                        _iconBtn(Icons.cameraswitch_rounded, _flip),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
            // control panel
            Align(
              alignment: Alignment.bottomCenter,
              child: SafeArea(
                child: AnimatedSlide(
                  offset: _controls ? Offset.zero : const Offset(0, 1.2),
                  duration: const Duration(milliseconds: 220),
                  child: IgnorePointer(
                    ignoring: !_controls,
                    child: Padding(
                      padding: EdgeInsets.only(bottom: land ? 0 : 100),
                      child: _panel(land),
                    ),
                  ),
                ),
              ),
            ),
            // record button
            Positioned(
              right: land ? 20 : null,
              top: land ? size.height / 2 - 42 : null,
              bottom: land ? null : 24,
              left: land ? null : size.width / 2 - 42,
              child: SafeArea(child: _recButton()),
            ),
            if (_count != null)
              Center(child: Text('$_count', style: const TextStyle(fontSize: 160, fontWeight: FontWeight.w800, color: Colors.white))),
          ]),
        ),
      ),
    );
  }
}
