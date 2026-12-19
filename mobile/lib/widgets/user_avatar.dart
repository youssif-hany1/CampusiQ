import 'package:flutter/material.dart';

import '../theme.dart';

/// Round user avatar: shows the Google account photo when the
/// user signed in with Google, otherwise the initials circle
/// (the original 'AD' look for the demo Administrator).
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    this.photoUrl,
    this.name = 'Administrator',
    this.radius = 19,
    this.backgroundColor = AppColors.emerald,
    this.fontSize = 13,
  });

  final String? photoUrl;
  final String name;
  final double radius;
  final Color backgroundColor;
  final double fontSize;

  String get _initials {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'AD';
    if (parts.length == 1) {
      return parts.first
          .substring(0, parts.first.length >= 2 ? 2 : 1)
          .toUpperCase();
    }
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final url = photoUrl;
    return CircleAvatar(
      radius: radius,
      backgroundColor: backgroundColor,
      backgroundImage:
          (url != null && url.isNotEmpty) ? NetworkImage(url) : null,
      onBackgroundImageError:
          (url != null && url.isNotEmpty) ? (_, __) {} : null,
      child: (url == null || url.isEmpty)
          ? Text(
              _initials,
              style: TextStyle(
                color: Colors.white,
                fontSize: fontSize,
                fontWeight: FontWeight.w700,
              ),
            )
          : null,
    );
  }
}
