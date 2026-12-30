import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../services/sound_service.dart';
import 'color_utils.dart';

/// Nút tròn trắng có icon, dùng cho thanh tiêu đề.
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final button = DecoratedBox(
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        boxShadow: [
          BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 2)),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () {
            SoundService.instance.play(Sfx.click);
            onTap();
          },
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Icon(icon, size: 26, color: kInk),
          ),
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}

/// Viên "thuốc" trắng chứa nội dung nhỏ (ví dụ số sao).
class Pill extends StatelessWidget {
  const Pill({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 2)),
        ],
      ),
      child: child,
    );
  }
}

/// Viên hiển thị số sao: ★ 12/90.
class StarPill extends StatelessWidget {
  const StarPill({super.key, required this.stars, required this.max});

  final int stars;
  final int max;

  @override
  Widget build(BuildContext context) {
    return Pill(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_rounded, color: Color(0xFFFFB300), size: 24),
          const SizedBox(width: 4),
          Text(
            '$stars/$max',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: kInk,
            ),
          ),
        ],
      ),
    );
  }
}

/// Thanh tiêu đề: nút quay lại + tên màn hình + phần bên phải.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({super.key, required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        RoundIconButton(
          icon: Icons.arrow_back_rounded,
          tooltip: strings.back,
          onTap: () => Navigator.of(context).maybePop(),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: kInk,
            ),
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}
