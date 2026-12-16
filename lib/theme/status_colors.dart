import 'package:flutter/material.dart';
import 'package:waiter_pos/models/status.dart';
import 'package:waiter_pos/theme/tokens.dart';

class StatusStyle {
  const StatusStyle({required this.background, required this.foreground});

  final Color background;
  final Color foreground;
}

StatusStyle tableStatusStyle(TableStatus status, SurfaceTheme surface) {
  final venue = surface == SurfaceTheme.venue;
  return switch (status) {
    TableStatus.empty => StatusStyle(
      background: venue ? WpTokens.darkBorder : WpTokens.lightSurfaceOverlay,
      foreground: venue ? WpTokens.darkTextPrimary : WpTokens.lightTextPrimary,
    ),
    TableStatus.occupied => StatusStyle(
      background: venue ? WpTokens.info : WpTokens.infoMuted,
      foreground: venue ? WpTokens.darkTextPrimary : WpTokens.infoForeground,
    ),
    TableStatus.billRequested => StatusStyle(
      background: venue ? WpTokens.warning : WpTokens.warningMuted,
      foreground: venue
          ? WpTokens.brandPrimaryForeground
          : WpTokens.warningForeground,
    ),
    TableStatus.needsCleaning => StatusStyle(
      background: venue ? WpTokens.danger : WpTokens.dangerMuted,
      foreground: venue ? WpTokens.darkTextPrimary : WpTokens.dangerForeground,
    ),
  };
}

StatusStyle orderStatusStyle(OrderStatus status, SurfaceTheme surface) {
  final venue = surface == SurfaceTheme.venue;
  return switch (status) {
    OrderStatus.pending => tableStatusStyle(TableStatus.empty, surface),
    OrderStatus.sentToBar => tableStatusStyle(TableStatus.occupied, surface),
    OrderStatus.billRequested => tableStatusStyle(
      TableStatus.billRequested,
      surface,
    ),
    OrderStatus.paid => StatusStyle(
      background: venue ? WpTokens.success : WpTokens.successMuted,
      foreground: venue ? WpTokens.darkTextPrimary : WpTokens.successForeground,
    ),
    OrderStatus.cancelled => StatusStyle(
      background: venue ? WpTokens.lightTextMuted : WpTokens.lightBorder,
      foreground: venue ? WpTokens.darkTextPrimary : WpTokens.lightTextPrimary,
    ),
  };
}
