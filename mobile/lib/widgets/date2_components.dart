import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/date2_theme.dart';

class Date2Logo extends StatelessWidget {
  final double size;
  final Color color;

  const Date2Logo({
    super.key,
    this.size = 24,
    this.color = Date2Colors.ink,
  });

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/date2_logo.png',
      height: size * 1.25,
      color: color,
      fit: BoxFit.contain,
    );
  }
}

class Date2TopBar extends StatelessWidget {
  final Widget? leading;
  final Widget? trailing;
  final bool showLogo;

  const Date2TopBar({
    super.key,
    this.leading,
    this.trailing,
    this.showLogo = true,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Date2Spacing.s16,
        vertical: Date2Spacing.s12,
      ),
      child: SizedBox(
        height: 40,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (showLogo) const Date2Logo(size: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                leading ?? const SizedBox(width: 40),
                trailing ?? const SizedBox(width: 40),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class Date2IconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final Color backgroundColor;
  final Color iconColor;
  final double size;

  const Date2IconButton({
    super.key,
    required this.icon,
    this.onTap,
    this.backgroundColor = Date2Colors.surface,
    this.iconColor = Date2Colors.ink,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(Date2Radius.pill),
      child: InkWell(
        borderRadius: BorderRadius.circular(Date2Radius.pill),
        onTap: onTap == null
            ? null
            : () {
                HapticFeedback.lightImpact();
                onTap!();
              },
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(icon, size: 20, color: iconColor),
        ),
      ),
    );
  }
}

enum Date2ButtonVariant { primary, secondary, disabled, destructive }

class Date2Button extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final Date2ButtonVariant variant;
  final bool loading;
  final IconData? trailingIcon;
  final IconData? leadingIcon;
  final double height;

  const Date2Button({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = Date2ButtonVariant.primary,
    this.loading = false,
    this.trailingIcon,
    this.leadingIcon,
    this.height = 50,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveVariant =
        onPressed == null && variant == Date2ButtonVariant.primary
            ? Date2ButtonVariant.disabled
            : variant;

    Color bg;
    Color fg;
    BorderSide? side;

    switch (effectiveVariant) {
      case Date2ButtonVariant.primary:
        bg = Date2Colors.action;
        fg = Date2Colors.ink;
        break;
      case Date2ButtonVariant.secondary:
        bg = Date2Colors.surface;
        fg = Date2Colors.ink;
        side = const BorderSide(color: Date2Colors.border, width: 1);
        break;
      case Date2ButtonVariant.disabled:
        bg = Date2Colors.surface;
        fg = Date2Colors.muted.withValues(alpha: 0.6);
        break;
      case Date2ButtonVariant.destructive:
        bg = Date2Colors.dangerSoft;
        fg = Date2Colors.danger;
        break;
    }

    return SizedBox(
      width: double.infinity,
      height: height,
      child: Material(
        color: bg,
        shape: StadiumBorder(side: side ?? BorderSide.none),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: (onPressed == null || loading)
              ? null
              : () {
                  HapticFeedback.lightImpact();
                  onPressed!();
                },
          child: Center(
            child: loading
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: fg,
                    ),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (leadingIcon != null) ...[
                        Icon(leadingIcon, size: 18, color: fg),
                        const SizedBox(width: 8),
                      ],
                      Text(label, style: Date2Type.label(fg)),
                      if (trailingIcon != null) ...[
                        const SizedBox(width: 8),
                        Icon(trailingIcon, size: 18, color: fg),
                      ],
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class Date2TextField extends StatefulWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final bool obscureText;
  final TextInputType keyboardType;
  final String? errorText;
  final String? helperText;
  final int maxLines;
  final int? maxLength;
  final ValueChanged<String>? onChanged;

  const Date2TextField({
    super.key,
    required this.label,
    required this.hint,
    required this.controller,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.errorText,
    this.helperText,
    this.maxLines = 1,
    this.maxLength,
    this.onChanged,
  });

  @override
  State<Date2TextField> createState() => _Date2TextFieldState();
}

class _Date2TextFieldState extends State<Date2TextField> {
  late bool _obscured;

  @override
  void initState() {
    super.initState();
    _obscured = widget.obscureText;
  }

  @override
  Widget build(BuildContext context) {
    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label, style: Date2Type.label()),
        const SizedBox(height: Date2Spacing.s8),
        TextField(
          controller: widget.controller,
          obscureText: _obscured,
          keyboardType: widget.keyboardType,
          maxLines: widget.obscureText ? 1 : widget.maxLines,
          maxLength: widget.maxLength,
          onChanged: widget.onChanged,
          style: Date2Type.body(),
          decoration: InputDecoration(
            hintText: widget.hint,
            hintStyle: Date2Type.body(Date2Colors.muted.withValues(alpha: 0.7)),
            filled: true,
            fillColor: hasError ? Date2Colors.dangerSoft.withValues(alpha: 0.4) : Date2Colors.canvas,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: Date2Spacing.s16,
              vertical: 14,
            ),
            counterStyle: Date2Type.small(),
            suffixIcon: widget.obscureText
                ? IconButton(
                    icon: Icon(
                      _obscured ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                      color: Date2Colors.muted,
                      size: 20,
                    ),
                    onPressed: () => setState(() => _obscured = !_obscured),
                  )
                : null,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(Date2Radius.r12),
              borderSide: BorderSide(
                color: hasError ? Date2Colors.danger : Date2Colors.border,
                width: 1,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(Date2Radius.r12),
              borderSide: BorderSide(
                color: hasError ? Date2Colors.danger : Date2Colors.ink,
                width: 1.5,
              ),
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 6),
          Text(widget.errorText!, style: Date2Type.small(Date2Colors.danger)),
        ] else if (widget.helperText != null) ...[
          const SizedBox(height: 6),
          Text(widget.helperText!, style: Date2Type.small(Date2Colors.muted)),
        ],
      ],
    );
  }
}

class Date2Chip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  const Date2Chip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? Date2Colors.action : Date2Colors.surface,
      borderRadius: BorderRadius.circular(Date2Radius.pill),
      child: InkWell(
        borderRadius: BorderRadius.circular(Date2Radius.pill),
        onTap: onTap == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                onTap!();
              },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Date2Radius.pill),
            border: Border.all(
              color: selected ? Date2Colors.ink.withValues(alpha: 0.15) : Date2Colors.border,
              width: 1,
            ),
          ),
          child: Text(
            label,
            style: Date2Type.small(Date2Colors.ink).copyWith(
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class Date2BottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final int unreadChats;

  const Date2BottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.unreadChats = 0,
  });

  @override
  Widget build(BuildContext context) {
    const items = [
      (Icons.home_outlined, Icons.home_rounded, 'Home'),
      (Icons.explore_outlined, Icons.explore_rounded, 'Explore'),
      (Icons.chat_bubble_outline_rounded, Icons.chat_bubble_rounded, 'Chat'),
      (Icons.person_outline_rounded, Icons.person_rounded, 'Profile'),
    ];

    return Container(
      decoration: const BoxDecoration(
        color: Date2Colors.canvas,
        border: Border(top: BorderSide(color: Date2Colors.border, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(items.length, (i) {
              final active = i == currentIndex;
              final item = items[i];
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onTap(i);
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                          decoration: BoxDecoration(
                            color: active ? Date2Colors.action : Colors.transparent,
                            borderRadius: BorderRadius.circular(Date2Radius.pill),
                          ),
                          child: Icon(
                            active ? item.$2 : item.$1,
                            size: 22,
                            color: active ? Date2Colors.ink : Date2Colors.muted,
                          ),
                        ),
                        if (i == 2 && unreadChats > 0)
                          Positioned(
                            right: 6,
                            top: 2,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                              decoration: BoxDecoration(
                                color: Date2Colors.ink,
                                borderRadius: BorderRadius.circular(Date2Radius.pill),
                              ),
                              child: Text(
                                '$unreadChats',
                                style: const TextStyle(
                                  color: Date2Colors.action,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.$3,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                        color: active ? Date2Colors.ink : Date2Colors.muted,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class Date2NetworkImage extends StatelessWidget {
  final String url;
  final String baseUrl;
  final BoxFit fit;
  final Alignment alignment;
  final BorderRadius? borderRadius;

  const Date2NetworkImage({
    super.key,
    required this.url,
    required this.baseUrl,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.topCenter,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final resolved = url.startsWith('/') ? '$baseUrl$url' : url;
    final img = Image.network(
      resolved,
      fit: fit,
      alignment: alignment,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return Container(
          color: Date2Colors.surface,
          child: const Center(
            child: CircularProgressIndicator(strokeWidth: 2, color: Date2Colors.ink),
          ),
        );
      },
      errorBuilder: (context, error, stack) => Container(
        color: Date2Colors.surface,
        child: const Center(
          child: Icon(Icons.person_outline_rounded, size: 36, color: Date2Colors.muted),
        ),
      ),
    );

    if (borderRadius != null) {
      return ClipRRect(borderRadius: borderRadius!, child: img);
    }
    return img;
  }
}

class Date2SkeletonBox extends StatelessWidget {
  final double height;
  final double? width;
  final double radius;

  const Date2SkeletonBox({
    super.key,
    required this.height,
    this.width,
    this.radius = Date2Radius.r16,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: width,
      decoration: BoxDecoration(
        color: Date2Colors.surface,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

class Date2EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const Date2EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Date2Spacing.s32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                color: Date2Colors.surface,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 28, color: Date2Colors.ink),
            ),
            const SizedBox(height: Date2Spacing.s16),
            Text(title, style: Date2Type.heading(), textAlign: TextAlign.center),
            const SizedBox(height: Date2Spacing.s8),
            Text(subtitle, style: Date2Type.body(Date2Colors.muted), textAlign: TextAlign.center),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: Date2Spacing.s24),
              SizedBox(
                width: 200,
                child: Date2Button(label: actionLabel!, onPressed: onAction),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
