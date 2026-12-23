import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/bookmark_service.dart';

/// Smooth frame-driven auto-scroll controller shared across reader screens.
class ReaderAutoScrollDriver extends ChangeNotifier {
  static const double minSpeed = 10.0;
  static const double maxSpeed = 160.0;
  static const double defaultSpeed = 35.0;

  final ScrollController scrollController;
  final VoidCallback? onReachedEnd;

  late final Ticker _ticker;
  bool _isPlaying = false;
  bool _isUserTouching = false;
  double _speedPxPerSec;
  Duration _lastTick = Duration.zero;
  bool _disposed = false;

  ReaderAutoScrollDriver({
    required this.scrollController,
    required TickerProvider vsync,
    double initialSpeed = defaultSpeed,
    this.onReachedEnd,
  }) : _speedPxPerSec = initialSpeed.clamp(minSpeed, maxSpeed) {
    _ticker = vsync.createTicker(_handleTick);
  }

  bool get isPlaying => _isPlaying;
  double get speed => _speedPxPerSec;
  double get speedMultiplier => _speedPxPerSec / defaultSpeed;

  void updateSpeed(double value) {
    final clamped = value.clamp(minSpeed, maxSpeed);
    if ((clamped - _speedPxPerSec).abs() < 0.01) return;
    _speedPxPerSec = clamped;
    notifyListeners();
  }

  void setUserTouching(bool touching) {
    if (_isUserTouching == touching) return;
    _isUserTouching = touching;
    if (!touching) {
      _lastTick = Duration.zero;
    }
  }

  void play() {
    if (_disposed || _isPlaying) return;
    if (scrollController.hasClients) {
      final pos = scrollController.position;
      if (pos.maxScrollExtent <= 0) {
        return;
      }
      if (pos.pixels >= pos.maxScrollExtent - 1.0) {
        scrollController.jumpTo(pos.minScrollExtent);
      }
    }
    _isPlaying = true;
    _lastTick = Duration.zero;
    if (!_ticker.isActive) {
      _ticker.start();
    }
    notifyListeners();
  }

  void pause() {
    if (_disposed || !_isPlaying) return;
    _isPlaying = false;
    _lastTick = Duration.zero;
    if (_ticker.isActive) {
      _ticker.stop();
    }
    notifyListeners();
  }

  void togglePlayPause() {
    if (_isPlaying) {
      pause();
    } else {
      play();
    }
  }

  void _handleTick(Duration elapsed) {
    if (_disposed || !_isPlaying) return;
    if (_lastTick == Duration.zero) {
      _lastTick = elapsed;
      return;
    }
    final double dtSeconds =
        ((elapsed - _lastTick).inMicroseconds / 1000000.0).clamp(0.0, 0.08);
    _lastTick = elapsed;

    if (_isUserTouching || !scrollController.hasClients) return;

    final pos = scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 0.5) {
      pause();
      onReachedEnd?.call();
      return;
    }

    final next = (pos.pixels + _speedPxPerSec * dtSeconds)
        .clamp(pos.minScrollExtent, pos.maxScrollExtent);
    scrollController.jumpTo(next);
  }

  @override
  void dispose() {
    _disposed = true;
    _ticker.dispose();
    super.dispose();
  }
}

/// Shared speed and play/pause bar for auto-scrolling text.
class AutoScrollSpeedBar extends StatelessWidget {
  final ReaderAutoScrollDriver driver;
  final ValueChanged<double> onSpeedChanged;
  final VoidCallback onClose;
  final Color backgroundColor;
  final Color textColor;
  final Color mutedTextColor;
  final Color accentColor;
  final Color dividerColor;

  const AutoScrollSpeedBar({
    super.key,
    required this.driver,
    required this.onSpeedChanged,
    required this.onClose,
    required this.backgroundColor,
    required this.textColor,
    required this.mutedTextColor,
    required this.accentColor,
    required this.dividerColor,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: driver,
      builder: (context, _) {
        final mult = driver.speedMultiplier;
        final multText = '${mult.toStringAsFixed(1)}x';

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: backgroundColor,
            border: Border(
              top: BorderSide(color: dividerColor, width: 1),
              bottom: BorderSide(color: dividerColor, width: 1),
            ),
          ),
          child: Row(
            children: [
              InkWell(
                onTap: driver.togglePlayPause,
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: driver.isPlaying
                        ? accentColor
                        : accentColor.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: driver.isPlaying
                          ? accentColor
                          : accentColor.withOpacity(0.45),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        driver.isPlaying
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        size: 18,
                        color: driver.isPlaying ? Colors.white : accentColor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        driver.isPlaying ? 'ನಿಲ್ಲಿಸಿ' : 'ಪ್ರಾರಂಭ',
                        style: GoogleFonts.notoSansKannada(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: driver.isPlaying ? Colors.white : accentColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                icon: Icon(Icons.remove_circle_outline_rounded,
                    size: 19, color: textColor),
                tooltip: 'ನಿಧಾನ (Slower)',
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                onPressed: driver.speed > ReaderAutoScrollDriver.minSpeed
                    ? () {
                        final next = (driver.speed - 8.0).clamp(
                          ReaderAutoScrollDriver.minSpeed,
                          ReaderAutoScrollDriver.maxSpeed,
                        );
                        driver.updateSpeed(next);
                        onSpeedChanged(next);
                      }
                    : null,
              ),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 2.5,
                    thumbShape:
                        const RoundSliderThumbShape(enabledThumbRadius: 7),
                    activeTrackColor: accentColor,
                    thumbColor: accentColor,
                    inactiveTrackColor: dividerColor,
                  ),
                  child: Slider(
                    min: ReaderAutoScrollDriver.minSpeed,
                    max: ReaderAutoScrollDriver.maxSpeed,
                    value: driver.speed.clamp(
                      ReaderAutoScrollDriver.minSpeed,
                      ReaderAutoScrollDriver.maxSpeed,
                    ),
                    onChanged: (v) {
                      driver.updateSpeed(v);
                      onSpeedChanged(v);
                    },
                  ),
                ),
              ),
              IconButton(
                icon: Icon(Icons.add_circle_outline_rounded,
                    size: 19, color: textColor),
                tooltip: 'ವೇಗ ಹೆಚ್ಚು (Faster)',
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                onPressed: driver.speed < ReaderAutoScrollDriver.maxSpeed
                    ? () {
                        final next = (driver.speed + 8.0).clamp(
                          ReaderAutoScrollDriver.minSpeed,
                          ReaderAutoScrollDriver.maxSpeed,
                        );
                        driver.updateSpeed(next);
                        onSpeedChanged(next);
                      }
                    : null,
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: accentColor.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  multText,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: accentColor,
                  ),
                ),
              ),
              const SizedBox(width: 2),
              IconButton(
                icon: Icon(Icons.close, size: 17, color: mutedTextColor),
                tooltip: 'ಮುಚ್ಚಿ',
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 26, minHeight: 28),
                onPressed: onClose,
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Shared UI label helpers for ReadingViewMode.
String readingViewModeLabel(ReadingViewMode mode, {bool short = false}) {
  switch (mode) {
    case ReadingViewMode.full:
      return short ? 'ಸಂಪೂರ್ಣ' : 'ಸಂಪೂರ್ಣ (ಶಬ್ದಾರ್ಥ ಸಹಿತ)';
    case ReadingViewMode.bhavarthaVyakhyana:
      return short ? 'ಶಬ್ದಾರ್ಥ ರಹಿತ' : 'ಮೂಲ + ಭಾವಾರ್ಥ + ವ್ಯಾಖ್ಯಾನ (ಶಬ್ದಾರ್ಥ ರಹಿತ)';
    case ReadingViewMode.moolaOnly:
      return short ? 'ಕೇವಲ ಶ್ಲೋಕ' : 'ಕೇವಲ ಮೂಲ ಶ್ಲೋಕ';
  }
}
