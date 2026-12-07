import 'package:flutter/material.dart';

class UserAvatar extends StatelessWidget {
  final String nim;
  final String name;
  final double radius;
  final bool isAdmin;
  final int? timestamp;
  final bool isUploading;
  final bool showEditButton;
  final VoidCallback? onTap;

  const UserAvatar({
    super.key,
    required this.nim,
    required this.name,
    this.radius = 28,
    this.isAdmin = false,
    this.timestamp,
    this.isUploading = false,
    this.showEditButton = false,
    this.onTap,
  });

  String get _avatarUrl {
    final base = 'https://ycqcqxosqrkaiczwaztm.supabase.co/storage/v1/object/public/avatars/$nim.jpg';
    if (timestamp != null && timestamp! > 0) {
      return '$base?v=$timestamp';
    }
    return base;
  }

  Widget _buildFallbackLetter() {
    final initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : 'M';
    final bgColor = isAdmin ? const Color(0xFF7C3AED) : const Color(0xFF4F46E5);
    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        color: bgColor,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
          color: Colors.white,
          fontSize: radius * 0.8,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget avatarContent = ClipOval(
      child: SizedBox(
        width: radius * 2,
        height: radius * 2,
        child: Image.network(
          _avatarUrl,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => _buildFallbackLetter(),
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return _buildFallbackLetter();
          },
        ),
      ),
    );

    if (isUploading) {
      avatarContent = Stack(
        alignment: Alignment.center,
        children: [
          avatarContent,
          Container(
            width: radius * 2,
            height: radius * 2,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.5),
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      );
    }

    Widget mainWidget;
    if (showEditButton) {
      mainWidget = Stack(
        clipBehavior: Clip.none,
        children: [
          avatarContent,
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: const Color(0xFF2563EB),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.25),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(
                Icons.camera_alt_rounded,
                size: 13,
                color: Colors.white,
              ),
            ),
          ),
        ],
      );
    } else {
      mainWidget = avatarContent;
    }

    if (onTap != null) {
      return GestureDetector(
        onTap: isUploading ? null : onTap,
        child: mainWidget,
      );
    }

    return mainWidget;
  }
}
