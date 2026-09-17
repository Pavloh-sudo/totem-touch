import 'dart:js_interop';

import 'package:web/web.dart' as web;

enum FullscreenExitResult { exited, notActive, unavailable }

enum FullscreenEnterResult { entered, alreadyActive, unavailable }

Future<bool> isBrowserFullscreenActive() async {
  return web.document.fullscreenElement != null;
}

Future<FullscreenEnterResult> enterBrowserFullscreen() async {
  if (web.document.fullscreenElement != null) {
    return FullscreenEnterResult.alreadyActive;
  }
  final element = web.document.documentElement;
  if (element == null) return FullscreenEnterResult.unavailable;
  try {
    await element.requestFullscreen().toDart;
    return FullscreenEnterResult.entered;
  } on Object {
    return FullscreenEnterResult.unavailable;
  }
}

Future<FullscreenExitResult> exitBrowserFullscreen() async {
  if (web.document.fullscreenElement == null) {
    return FullscreenExitResult.notActive;
  }
  try {
    await web.document.exitFullscreen().toDart;
    return FullscreenExitResult.exited;
  } on Object {
    return FullscreenExitResult.unavailable;
  }
}
