import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum LiveSoundEffect {
  playerJoin('sounds/player_join.wav'),
  questionStart('sounds/question_start.wav'),
  choiceTap('sounds/choice_tap.wav'),
  answerSubmit('sounds/answer_submit.wav'),
  countdownTick('sounds/countdown_tick.wav'),
  revealCorrect('sounds/reveal_correct.wav'),
  revealWrong('sounds/reveal_wrong.wav'),
  podiumFanfare('sounds/podium_fanfare.wav');

  const LiveSoundEffect(this.assetPath);

  final String assetPath;
}

class LiveSoundService {
  LiveSoundService({bool initialMuted = false})
    : _silent = false,
      _onPlay = null,
      _muted = initialMuted;

  LiveSoundService.silent({
    bool initialMuted = false,
    void Function(LiveSoundEffect effect)? onPlay,
  }) : _silent = true,
       _onPlay = onPlay,
       _muted = initialMuted;

  static const _muteKey = 'quizora_live_sound_muted';

  final bool _silent;
  final void Function(LiveSoundEffect effect)? _onPlay;
  AudioPlayer? _player;
  bool _muted;
  bool _disposed = false;

  bool get isMuted => _muted;

  Future<SharedPreferences?> _prefs() async {
    if (_silent) return null;
    try {
      return await SharedPreferences.getInstance();
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<bool> loadMutePreference() async {
    final prefs = await _prefs();
    if (_disposed || prefs == null) return _muted;
    _muted = prefs.getBool(_muteKey) ?? _muted;
    return _muted;
  }

  Future<void> setMuted(bool muted) async {
    _muted = muted;
    if (_muted && _player != null) {
      try {
        await _player!.stop();
      } catch (_) {}
    }
    final prefs = await _prefs();
    if (prefs == null) return;
    try {
      await prefs.setBool(_muteKey, _muted);
    } on MissingPluginException {
      // Ignore in environments without SharedPreferences plugin.
    } on PlatformException {
      // Ignore storage write errors.
    }
  }

  Future<void> play(LiveSoundEffect effect) async {
    if (_disposed || _muted) return;
    if (_silent) {
      _onPlay?.call(effect);
      return;
    }
    try {
      final player = _player ??= AudioPlayer();
      await player.setReleaseMode(ReleaseMode.stop);
      await player.stop();
      await player.play(
        AssetSource(effect.assetPath),
        mode: kIsWeb ? PlayerMode.mediaPlayer : PlayerMode.lowLatency,
      );
    } on MissingPluginException {
      // Ignore in test environments without native audio plugin.
    } on PlatformException {
      // Ignore transient platform audio failures.
    } catch (_) {
      // Ignore Web autoplay restrictions or audio decoding errors.
    }
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    final player = _player;
    _player = null;
    if (player == null) return;
    try {
      await player.dispose();
    } catch (_) {}
  }
}
