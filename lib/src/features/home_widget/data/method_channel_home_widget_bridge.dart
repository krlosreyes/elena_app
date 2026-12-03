// SPEC-326: puente con iOS por un canal propio (decisión del plan técnico:
// evita la dependencia `home_widget`, que arrastra código de Android y no
// ahorra más que unas 50 líneas de Swift).
//
// Fuera de iOS (Android, pruebas en el equipo de desarrollo) todo es un
// no-op y `supportsWidgets` es falso.

import 'dart:io' show Platform;

import 'package:flutter/services.dart';

import 'package:elena_app/src/features/home_widget/domain/home_widget_bridge.dart';
import 'package:elena_app/src/features/home_widget/domain/widget_kind.dart';

class MethodChannelHomeWidgetBridge implements HomeWidgetBridge {
  MethodChannelHomeWidgetBridge({
    MethodChannel? channel,
    bool? isIOS,
    this.queryTimeout = const Duration(seconds: 3),
  })  : _channel = channel ?? const MethodChannel(channelName),
        _isIOS = isIOS ?? Platform.isIOS;

  /// Mismo nombre en `ios/Runner/HomeWidgetChannel.swift`.
  static const String channelName = 'com.metamorfosis.elena/home_widget';

  final MethodChannel _channel;
  final bool _isIOS;

  /// Tiempo máximo para que iOS responda a "¿qué widgets hay puestos?".
  final Duration queryTimeout;

  @override
  Future<bool> supportsWidgets() async {
    if (!_isIOS) return false;
    try {
      return await _channel.invokeMethod<bool>('supportsWidgets') ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> write(String json) async {
    if (!_isIOS) return;
    await _channel.invokeMethod<void>('write', {'json': json});
  }

  @override
  Future<void> clear() async {
    if (!_isIOS) return;
    await _channel.invokeMethod<void>('clear');
  }

  @override
  Future<void> reload() async {
    if (!_isIOS) return;
    await _channel.invokeMethod<void>('reload');
  }

  @override
  Future<InstalledWidgets> installedWidgets() async {
    if (!_isIOS) return InstalledWidgets.unsupported;
    if (!await supportsWidgets()) return InstalledWidgets.unsupported;
    try {
      final families = await _channel
          .invokeListMethod<String>('installedFamilies')
          .timeout(queryTimeout);
      return InstalledWidgets(
        supported: true,
        kinds: {
          for (final f in families ?? const <String>[])
            if (WidgetKind.fromFamily(f) case final k?) k,
        },
      );
    } catch (_) {
      // iOS no respondió o dio error: la fila se muestra (CA-20).
      return const InstalledWidgets(supported: true, queryFailed: true);
    }
  }

  @override
  Future<bool> getHideOnLock() async {
    if (!_isIOS) return false;
    try {
      return await _channel.invokeMethod<bool>('getHideOnLock') ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> setHideOnLock(bool value) async {
    if (!_isIOS) return;
    await _channel.invokeMethod<void>('setHideOnLock', {'value': value});
  }
}
