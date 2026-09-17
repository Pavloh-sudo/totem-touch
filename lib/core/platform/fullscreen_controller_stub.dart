enum FullscreenExitResult { exited, notActive, unavailable }

enum FullscreenEnterResult { entered, alreadyActive, unavailable }

Future<bool> isBrowserFullscreenActive() async => false;

Future<FullscreenEnterResult> enterBrowserFullscreen() async {
  return FullscreenEnterResult.unavailable;
}

Future<FullscreenExitResult> exitBrowserFullscreen() async {
  return FullscreenExitResult.unavailable;
}
