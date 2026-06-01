import 'dart:developer';

import 'package:audioplayers/audioplayers.dart';
import 'package:driver/utils/preferences.dart';

class AudioPlayerService {
  static AudioPlayer? _audioPlayer;

  static Future<void> initAudio() async {
    try {
      _audioPlayer = AudioPlayer(playerId: "playerId");
      print("AudioPlayerService initialized successfully");
    } catch (e) {
      print("Error initializing AudioPlayerService: $e");
      _audioPlayer = AudioPlayer(); // Fallback
    }
  }

  static Future<void> playSound(bool isPlay) async {
    try {
      // 🔧 CRITICAL FIX: Ensure audio player is initialized
      if (_audioPlayer == null) {
        await initAudio();
      }
      
      if (_audioPlayer == null) {
        print("AudioPlayer still null after initialization");
        return;
      }

      String ringtoneUrl = Preferences.getString(Preferences.orderRingtone);
      print("PlaySound :: isPlay: $isPlay :: ringtone: $ringtoneUrl");
      
      if (isPlay) {
        // 🔧 CRITICAL FIX: Check if already playing and handle properly
        if (_audioPlayer!.state != PlayerState.playing) {
          if (ringtoneUrl.isNotEmpty) {
            await _audioPlayer!.setSource(UrlSource(ringtoneUrl));
            await _audioPlayer!.setReleaseMode(ReleaseMode.loop);
            await _audioPlayer!.resume();
            print("🔊 Audio playing for new order");
          } else {
            print("⚠️ No ringtone URL set");
          }
        } else {
          print("🔊 Audio already playing");
        }
      } else {
        // 🔧 CRITICAL FIX: Stop audio properly
        if (_audioPlayer!.state != PlayerState.stopped) {
          await _audioPlayer!.stop();
          print("🔇 Audio stopped");
        }
      }
    } catch (e) {
      print("❌ Error in playSound: $e");
      // 🔧 CRITICAL FIX: Try to reinitialize on error
      try {
        _audioPlayer = AudioPlayer();
        print("🔄 AudioPlayer reinitialized after error");
      } catch (reinitError) {
        print("❌ Failed to reinitialize AudioPlayer: $reinitError");
      }
    }
  }
  
  // 🔧 CRITICAL FIX: Add method to check audio state
  static bool get isPlaying {
    try {
      return _audioPlayer?.state == PlayerState.playing;
    } catch (e) {
      print("Error checking audio state: $e");
      return false;
    }
  }
  
  // 🔧 CRITICAL FIX: Add cleanup method
  static Future<void> dispose() async {
    try {
      if (_audioPlayer != null) {
        await _audioPlayer!.dispose();
        _audioPlayer = null;
      }
    } catch (e) {
      print("Error disposing AudioPlayer: $e");
    }
  }
}
