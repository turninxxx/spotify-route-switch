import AppKit

#if MENU_TEST
  runMenuTests()
#else
  let args = CommandLine.arguments
  if args.contains("--toggle") || args.contains("--status") || args.contains("--login") {
    do {
      if args.contains("--login") { try setLogin(true) }
      print(try args.contains("--toggle") ? toggle() : state())
    } catch {
      print(error.localizedDescription)
      exit(1)
    }
  } else {
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    let delegate = SwitchDelegate()
    app.delegate = delegate
    withExtendedLifetime(delegate) { app.run() }
  }
#endif
