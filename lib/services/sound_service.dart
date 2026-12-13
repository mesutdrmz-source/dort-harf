import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

import 'storage_service.dart';

/// Plays warm wooden sound effects and tactile haptic feedback across
/// dedicated channels so rapid ticks never clip word/joker feedback.
class SoundService {
  SoundService(this._storage, {this.enableAudioPlatform = true});

  /// Silent no-op instance for headless unit/widget tests.
  factory SoundService.silent(StorageService storage) =>
      SoundService(storage, enableAudioPlatform: false);

  final StorageService _storage;
  final bool enableAudioPlatform;

  AudioPlayer? _fxPlayer;
  AudioPlayer? _tickPlayer;
  AudioPlayer? _fanfarePlayer;

  int _tickPlayCount = 0;
  int _rankUpPlayCount = 0;

  /// Exposed for unit test verification.
  int get tickPlayCount => _tickPlayCount;
  int get rankUpPlayCount => _rankUpPlayCount;

  Future<void> _playOnChannel(
    String fileName, {
    required _SoundChannel channel,
    double volume = 1.0,
  }) async {
    if (!enableAudioPlatform || !_storage.soundEnabled) return;
    try {
      final AudioPlayer player;
      switch (channel) {
        case _SoundChannel.fx:
          player = _fxPlayer ??= AudioPlayer();
        case _SoundChannel.tick:
          player = _tickPlayer ??= AudioPlayer();
        case _SoundChannel.fanfare:
          player = _fanfarePlayer ??= AudioPlayer();
      }
      await player.stop();
      await player.setVolume(volume);
      await player.play(AssetSource('sounds/$fileName'));
    } catch (_) {
      // Gracefully ignore in environments without audio backend.
    }
  }

  Future<void> playTileTap() async {
    if (enableAudioPlatform && _storage.hapticsEnabled) {
      HapticFeedback.selectionClick();
    }
    await _playOnChannel('wood_tap.wav', channel: _SoundChannel.fx);
  }

  Future<void> playWordAccepted() async {
    if (enableAudioPlatform && _storage.hapticsEnabled) {
      HapticFeedback.lightImpact();
    }
    await _playOnChannel('word_ok.wav', channel: _SoundChannel.fx);
  }

  Future<void> playError() async {
    if (enableAudioPlatform && _storage.hapticsEnabled) {
      HapticFeedback.heavyImpact();
    }
    await _playOnChannel('error_buzz.wav', channel: _SoundChannel.fx);
  }

  Future<void> playJoker() async {
    if (enableAudioPlatform && _storage.hapticsEnabled) {
      HapticFeedback.mediumImpact();
    }
    await _playOnChannel('joker_chime.wav', channel: _SoundChannel.fx);
  }

  /// Pocket-stopwatch tick for the final 3 seconds of a turn/run.
  Future<void> playTimerTick({bool urgent = false}) async {
    _tickPlayCount++;
    if (enableAudioPlatform && _storage.hapticsEnabled) {
      if (urgent) {
        HapticFeedback.lightImpact();
      } else {
        HapticFeedback.selectionClick();
      }
    }
    await _playOnChannel(
      'timer_tick.wav',
      channel: _SoundChannel.tick,
      volume: urgent ? 1.0 : 0.78,
    );
  }

  /// Celebratory wooden/brass fanfare for match victory or new personal record.
  Future<void> playVictory() async {
    if (enableAudioPlatform && _storage.hapticsEnabled) {
      HapticFeedback.mediumImpact();
    }
    await _playOnChannel('rank_up.wav', channel: _SoundChannel.fanfare);
  }

  /// Celebratory fanfare + double-pulse haptic for rank tier promotion.
  Future<void> playRankUp() async {
    _rankUpPlayCount++;
    if (enableAudioPlatform && _storage.hapticsEnabled) {
      HapticFeedback.heavyImpact();
      await Future<void>.delayed(const Duration(milliseconds: 140));
      HapticFeedback.mediumImpact();
    }
    await _playOnChannel('rank_up.wav', channel: _SoundChannel.fanfare);
  }

  Future<void> playGameOver() async {
    if (enableAudioPlatform && _storage.hapticsEnabled) {
      HapticFeedback.mediumImpact();
    }
    await _playOnChannel('game_over.wav', channel: _SoundChannel.fanfare);
  }

  void dispose() {
    _fxPlayer?.dispose();
    _tickPlayer?.dispose();
    _fanfarePlayer?.dispose();
    _fxPlayer = null;
    _tickPlayer = null;
    _fanfarePlayer = null;
  }
}

enum _SoundChannel { fx, tick, fanfare }
