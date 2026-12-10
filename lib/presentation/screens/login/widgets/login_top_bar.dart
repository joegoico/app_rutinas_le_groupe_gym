import 'package:flutter/material.dart';

import '../../../widgets/brand_top_bar.dart';

/// Barra superior de `LoginScreen` respaldada por el componente compartido [BrandTopBar].
class LoginTopBar extends StatelessWidget implements PreferredSizeWidget {
  const LoginTopBar({super.key});

  @override
  Size get preferredSize => const BrandTopBar().preferredSize;

  /// Delega el renderizado plano de `64px` a [BrandTopBar].
  @override
  Widget build(BuildContext context) {
    return const BrandTopBar();
  }
}
