/// Wave Player — A production-ready Flutter audio waveform visualization and
/// playback package with a reactive controller, real MP3, AAC/M4A and WAV
/// waveform extraction, composable widgets, and Material theming.
library;

// Core audio abstractions & reactive controller
export 'src/core/just_audio_engine.dart';
export 'src/core/wave_audio_coordinator.dart';
export 'src/core/wave_audio_engine.dart';
export 'src/core/wave_audio_source.dart';
export 'src/core/wave_player_state.dart';
export 'src/core/waveform_player_controller.dart';

// Theming
export 'src/theme/wave_player_theme.dart';

// Waveform extraction, resampling & caching pipeline
export 'src/waveform/compressed_audio_parser.dart';
export 'src/waveform/deterministic_extractor.dart';
export 'src/waveform/wav_pcm_parser.dart';
export 'src/waveform/waveform_cache.dart';
export 'src/waveform/waveform_extractor.dart';
export 'src/waveform/waveform_resampler.dart';

// Widgets
export 'src/widgets/wave_button_glow.dart';
export 'src/widgets/wave_duration_text.dart';
export 'src/widgets/wave_play_button.dart';
export 'src/widgets/wave_speed_button.dart';
export 'src/widgets/wave_vinyl_disc.dart';
export 'src/widgets/waveform_painter.dart';
export 'src/widgets/waveform_player.dart';
export 'src/widgets/waveform_slider.dart';
