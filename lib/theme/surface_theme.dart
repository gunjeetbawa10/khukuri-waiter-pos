import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:waiter_pos/theme/tokens.dart';

final surfaceThemeProvider = StateProvider<SurfaceTheme>((ref) {
  return SurfaceTheme.office;
});
