import 'package:flutter/material.dart';

import '../services/sound_service.dart';
import 'color_utils.dart';

/// Nút to, kiểu "nổi khối", lún xuống khi bấm — dễ bấm cho trẻ nhỏ.
class BigButton extends StatefulWidget {
  const BigButton({
    super.key,
    required this.label,
    required this.color,
    required this.onPressed,
    this.icon,
    this.fontSize = 24,
    this.sidePadding = 28,
  });

  final String label;
  final IconData? icon;
  final Color color;
  final VoidCallback onPressed;
  final double fontSize;

  /// Lề trái phải; giảm bớt ở nút hẹp để chữ không bị thu quá nhỏ.
  final double sidePadding;

  @override
  State<BigButton> createState() => _BigButtonState();
}

class _BigButtonState extends State<BigButton> {
  static const _depth = 6.0;
  bool _down = false;

  void _set(bool v) => setState(() => _down = v);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _set(true),
      onTapCancel: () => _set(false),
      onTapUp: (_) {
        _set(false);
        SoundService.instance.play(Sfx.click);
        widget.onPressed();
      },
      child: AnimatedPadding(
        duration: const Duration(milliseconds: 70),
        padding: EdgeInsets.only(
          top: _down ? _depth : 0,
          bottom: _down ? 0 : _depth,
        ),
        child: Container(
          padding: EdgeInsets.symmetric(
              horizontal: widget.sidePadding, vertical: 14),
          decoration: BoxDecoration(
            color: widget.color,
            borderRadius: BorderRadius.circular(30),
            boxShadow: _down
                ? null
                : [
                    BoxShadow(
                      color: darken(widget.color, 0.18),
                      offset: const Offset(0, _depth),
                    ),
                  ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.icon != null) ...[
                Icon(widget.icon,
                    color: Colors.white, size: widget.fontSize + 6),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: widget.fontSize,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
