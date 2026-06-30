import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

class CustomAvatar extends StatelessWidget {
  final String? imageUrl;
  final String name;
  final double radius;
  final Color? backgroundColor;

  const CustomAvatar({
    super.key,
    required this.imageUrl,
    required this.name,
    this.radius = 20,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    // Strict check for valid image URL
    final bool hasImage = imageUrl != null && imageUrl!.trim().isNotEmpty && imageUrl!.startsWith('http');

    if (hasImage) {
      debugPrint('DEBUG: Rendering CustomAvatar with URL: $imageUrl');
    }

    return CircleAvatar(
      radius: radius,
      backgroundColor: backgroundColor ?? AppColors.primary.withOpacity(0.1),
      child: ClipOval(
        child: hasImage
            ? Image.network(
                imageUrl!,
                width: radius * 2,
                height: radius * 2,
                fit: BoxFit.cover,
                key: ValueKey(imageUrl), // Force reload if URL changes
                errorBuilder: (context, error, stackTrace) {
                  debugPrint('DEBUG ERROR: Image.network failed for URL: $imageUrl. Error: $error');
                  return _buildPlaceholder();
                },
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return Center(
                    child: SizedBox(
                      width: radius,
                      height: radius,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        value: loadingProgress.expectedTotalBytes != null
                            ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                            : null,
                      ),
                    ),
                  );
                },
              )
            : _buildPlaceholder(),
      ),
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      width: radius * 2,
      height: radius * 2,
      alignment: Alignment.center,
      color: backgroundColor ?? AppColors.primary.withOpacity(0.1),
      child: Icon(
        Icons.person,
        color: AppColors.primary,
        size: radius * 1.2,
      ),
    );
  }
}
