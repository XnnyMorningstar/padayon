import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../theme.dart';

/// Circular profile photo, falling back to the user's initials (or an icon).
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.base64Image,
    required this.name,
    this.radius = 28,
  });

  final String? base64Image;
  final String name;
  final double radius;

  // Decoding base64 on every rebuild is wasteful; remember the last one.
  static String? _cachedSource;
  static Uint8List? _cachedBytes;

  static Uint8List? _decode(String? b64) {
    if (b64 == null || b64.isEmpty) return null;
    if (b64 == _cachedSource) return _cachedBytes;
    try {
      _cachedBytes = base64Decode(b64);
      _cachedSource = b64;
      return _cachedBytes;
    } catch (_) {
      return null;
    }
  }

  String get _initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '';
    final first = parts.first.characters.first;
    final last = parts.length > 1 ? parts.last.characters.first : '';
    return (first + last).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _decode(base64Image);
    final initials = _initials;
    return Container(
      padding: EdgeInsets.all(radius * .07),
      decoration: const BoxDecoration(color: Brand.honey, shape: BoxShape.circle),
      child: CircleAvatar(
        radius: radius,
        backgroundColor: Brand.forest,
        foregroundImage: bytes == null ? null : MemoryImage(bytes),
        child: initials.isEmpty
            ? Icon(Icons.person_rounded, color: Brand.honey, size: radius * 1.1)
            : Text(
                initials,
                style: TextStyle(
                  color: Brand.honey,
                  fontWeight: FontWeight.w900,
                  fontSize: radius * .7,
                ),
              ),
      ),
    );
  }
}
