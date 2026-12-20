import 'package:material_ui/material_ui.dart';

import '../constants/app_assets.dart';

class AppLogo extends StatelessWidget {
  final double width;
  final String assetPath;

  const AppLogo({
    super.key,
    this.width = 190,
    this.assetPath = AppAssets.logo,
  });

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      assetPath,
      width: width,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) {
        return Column(
          children: [
            Icon(Icons.travel_explore, size: width * 0.30, color: Colors.white),
            const SizedBox(height: 8),
            Text(
              'CHERAI TOURISM',
              style: TextStyle(
                color: Colors.white,
                fontSize: width * 0.095,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        );
      },
    );
  }
}
