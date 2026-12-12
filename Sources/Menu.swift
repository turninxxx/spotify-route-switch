import AppKit

class SwitchDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
  var item: NSStatusItem!
  let menu = NSMenu(title: "Spotify")
  var header: NSMenuItem!
  var direct: NSMenuItem!
  var proxy: NSMenuItem!
  var loginItem: NSMenuItem!
  var refreshItem: NSMenuItem!
  var last = "", failure = ""
  var changing = false
  var reading = false
  var generation = 0
  let worker = DispatchQueue(label: "local.spotify.route-menu.serial", qos: .userInitiated)

  func recheck(_ target: String) {
    generation += 1
    let saved = generation
    for interval in [1.5, 5.0, 12.0, 25.0] {
      DispatchQueue.main.asyncAfter(deadline: .now() + interval) {
        guard saved == self.generation else { return }
        self.worker.async { try? drain(target) }
      }
    }
  }
  func icon(_ name: String, _ label: String, size: CGFloat = 14) -> NSImage? {
    let image = NSImage(systemSymbolName: name, accessibilityDescription: label)?
      .withSymbolConfiguration(.init(pointSize: size, weight: .medium))
    image?.isTemplate = true
    return image
  }
  @discardableResult func add(_ title: String, _ action: Selector? = nil) -> NSMenuItem {
    let entry = menu.addItem(withTitle: title, action: action, keyEquivalent: "")
    entry.target = self
    entry.isEnabled = action != nil
    return entry
  }
  func applicationDidFinishLaunching(_ n: Notification) {
    item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    guard let b = item.button else { return }
    b.title = ""
    b.imagePosition = .imageOnly
    menu.autoenablesItems = false
    menu.delegate = self
    header = add("Spotify")
    direct = add("直连", #selector(choose(_:)))
    direct.representedObject = "DIRECT"
    direct.image = icon("music.note", "直连", size: 13)
    proxy = add("代理", #selector(choose(_:)))
    proxy.representedObject = "GLOBAL"
    proxy.image = icon("globe", "代理", size: 13)
    menu.addItem(.separator())
    refreshItem = add("刷新状态", #selector(wake))
    add("线路说明", #selector(explain))
    loginItem = add("登录时启动开关", #selector(login))
    menu.addItem(.separator())
    add("退出开关", #selector(quit))
    // The status button only opens the native menu. Only a route row can request a change.
    item.menu = menu
    render()
    refresh()
    let timer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
      self?.refresh()
    }
    timer.tolerance = 5
    NSWorkspace.shared.notificationCenter.addObserver(
      self, selector: #selector(wake), name: NSWorkspace.didWakeNotification, object: nil)
  }
  func menuWillOpen(_ menu: NSMenu) {
    loginItem.state = loginEnabled() ? .on : .off
    refresh()
  }
  func render() {
    let symbol: String
    let title: String
    switch last {
    case "DIRECT":
      symbol = "music.note"
      title = "直连"
    case "GLOBAL":
      symbol = "globe"
      title = "代理"
    default:
      symbol = failure.isEmpty ? "ellipsis.circle" : "exclamationmark.triangle"
      title = failure.isEmpty ? "正在读取" : "未连接"
    }
    let label = "Spotify · " + (changing ? "正在切换" : title)
    item.button?.image = icon(symbol, label, size: symbol == "music.note" ? 15 : 14)
    item.button?.toolTip = failure.isEmpty ? label : failure
    item.button?.setAccessibilityLabel(label)
    header.title = changing || last.isEmpty ? label : "Spotify"
    direct.state = last == "DIRECT" ? .on : .off
    proxy.state = last == "GLOBAL" ? .on : .off
    direct.isEnabled = !changing && !last.isEmpty
    proxy.isEnabled = direct.isEnabled
    refreshItem.isEnabled = !changing
    loginItem.state = loginEnabled() ? .on : .off
  }
  @objc func wake() { refresh() }
  @objc func choose(_ entry: NSMenuItem) {
    guard entry === direct || entry === proxy, !changing, !last.isEmpty,
      let target = entry.representedObject as? String, target != last
    else { return }
    refresh(target)
  }
  func refresh(_ target: String? = nil) {
    guard !changing && (!reading || target != nil) else { return }
    if target != nil {
      changing = true
      generation += 1
      render()
    } else {
      reading = true
    }
    worker.async {
      let result = Result { try target.map { try selectRoute($0) } ?? state() }
      DispatchQueue.main.async {
        if target == nil {
          self.reading = false
          if self.changing { return }
        } else {
          self.changing = false
        }
        switch result {
        case .success(let current):
          if target != nil || self.last != current { self.recheck(current) }
          self.last = current
          self.failure = ""
        case .failure(let e):
          self.last = ""
          self.failure = e.localizedDescription
        }
        self.render()
        if target != nil && !self.failure.isEmpty {
          self.alert(self.failure)
          self.refresh()
        }
      }
    }
  }
  func alert(_ message: String) {
    let alert = NSAlert()
    alert.messageText = "Spotify 线路开关"
    alert.informativeText = message
    alert.addButton(withTitle: "知道了")
    NSApp.activate(ignoringOtherApps: true)
    alert.runModal()
  }
  @objc func explain() {
    alert(
      (failure.isEmpty ? "" : failure + "\n\n")
        + "音符表示直连，地球表示代理。点开菜单选择线路，勾号标示当前选择。\n\n直连使用本地网络，代理跟随 Clash 全局节点。请保持 Clash Verge 运行。部分后台请求可能仍走全局节点。退出开关会保留当前线路。"
    )
  }
  @objc func login() {
    do {
      try setLogin(!loginEnabled())
      render()
    } catch { alert(error.localizedDescription) }
  }
  @objc func quit() { NSApp.terminate(nil) }
}
