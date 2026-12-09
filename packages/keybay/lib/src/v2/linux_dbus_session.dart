/// Local Unix-socket session D-Bus client resolution for Linux providers.
library;

import 'dart:ffi';
import 'dart:io';

import 'package:dbus/dbus.dart';

import 'platform_protector.dart';

/// Resolves the Linux session bus address, requiring a local `unix:` transport.
///
/// Refuses non-local transports (such as `tcp:`) and compound address lists.
/// When `DBUS_SESSION_BUS_ADDRESS` is unset, falls back to
/// `$XDG_RUNTIME_DIR/bus` (or `/run/user/<euid>/bus`), avoiding `dbus 0.7.15`'s
/// `XDG_USER_DIR` lookup typo.
DBusAddress resolveUnixSessionDbusAddress({
  Map<String, String>? environment,
  int Function()? effectiveUid,
}) {
  final env = environment ?? Platform.environment;
  final declared = env['DBUS_SESSION_BUS_ADDRESS'];
  if (declared != null && declared.isNotEmpty) {
    if (declared.contains(';') || declared.contains('\u0000')) {
      throw const PlatformProtectorFailure(
        PlatformProtectorFailureCode.unavailable,
      );
    }
    final DBusAddress parsed;
    try {
      parsed = DBusAddress(declared);
    } on FormatException {
      throw const PlatformProtectorFailure(
        PlatformProtectorFailureCode.unavailable,
      );
    }
    if (parsed.transport != 'unix') {
      throw const PlatformProtectorFailure(
        PlatformProtectorFailureCode.unavailable,
      );
    }
    final socketPath = parsed.properties['path'];
    final abstractSocket = parsed.properties['abstract'];
    if ((socketPath == null || socketPath.isEmpty) &&
        (abstractSocket == null || abstractSocket.isEmpty)) {
      throw const PlatformProtectorFailure(
        PlatformProtectorFailureCode.unavailable,
      );
    }
    if (socketPath != null &&
        (!socketPath.startsWith('/') || socketPath.contains('\u0000'))) {
      throw const PlatformProtectorFailure(
        PlatformProtectorFailureCode.unavailable,
      );
    }
    return parsed;
  }

  final runtimeDir = _validRuntimeDir(env['XDG_RUNTIME_DIR']);
  if (runtimeDir != null) {
    return DBusAddress.unix(path: '$runtimeDir/bus');
  }
  final uid = (effectiveUid ?? _effectiveUid)();
  return DBusAddress.unix(path: '/run/user/$uid/bus');
}

/// Opens a non-introspectable [DBusClient] over the validated local Unix
/// session bus.
DBusClient openUnixSessionDbusClient({
  Map<String, String>? environment,
  int Function()? effectiveUid,
}) => DBusClient(
  resolveUnixSessionDbusAddress(
    environment: environment,
    effectiveUid: effectiveUid,
  ),
  introspectable: false,
);

String? _validRuntimeDir(String? value) {
  if (value == null || !value.startsWith('/') || value.contains('\u0000')) {
    return null;
  }
  if (value.split('/').contains('..')) return null;
  var end = value.length;
  while (end > 1 && value.codeUnitAt(end - 1) == 0x2f) {
    end -= 1;
  }
  final normalized = value.substring(0, end);
  return normalized == '/' ? null : normalized;
}

int _effectiveUid() {
  if (!Platform.isLinux && !Platform.isMacOS) {
    throw const PlatformProtectorFailure(
      PlatformProtectorFailureCode.unavailable,
    );
  }
  return DynamicLibrary.process()
      .lookupFunction<Uint32 Function(), int Function()>('geteuid')();
}
