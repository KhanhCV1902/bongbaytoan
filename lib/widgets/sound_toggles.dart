import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../services/progress_store.dart';
import '../services/sound_service.dart';
import 'color_utils.dart';

/// Hai nút tròn bật/tắt nhạc nền và hiệu ứng âm thanh.
class SoundToggles extends StatelessWidget {
  const SoundToggles({super.key});

  @override
  Widget build(BuildContext context) {
    final store = ProgressStore.instance;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ToggleButton(
            on: store.musicOn,
            onIcon: Icons.music_note_rounded,
            offIcon: Icons.music_off_rounded,
            tooltip: store.musicOn ? strings.musicOff : strings.musicOn,
            onTap: () {
              store.musicOn = !store.musicOn;
              SoundService.instance.play(Sfx.click);
            },
          ),
          const SizedBox(width: 8),
          _ToggleButton(
            on: store.sfxOn,
            onIcon: Icons.volume_up_rounded,
            offIcon: Icons.volume_off_rounded,
            tooltip: store.sfxOn ? strings.soundOff : strings.soundOn,
            onTap: () {
              store.sfxOn = !store.sfxOn;
              SoundService.instance.play(Sfx.click);
            },
          ),
        ],
      ),
    );
  }
}

class _ToggleButton extends StatelessWidget {
  const _ToggleButton({
    required this.on,
    required this.onIcon,
    required this.offIcon,
    required this.tooltip,
    required this.onTap,
  });

  final bool on;
  final IconData onIcon;
  final IconData offIcon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: on ? Colors.white : Colors.white60,
          boxShadow: on
              ? const [
                  BoxShadow(
                      color: Colors.black12,
                      blurRadius: 6,
                      offset: Offset(0, 2)),
                ]
              : null,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Icon(
                on ? onIcon : offIcon,
                size: 24,
                color: on ? kInk : Colors.blueGrey,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
