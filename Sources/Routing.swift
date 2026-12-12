import Foundation

typealias Obj = [String: Any]
struct Issue: LocalizedError {
  let why: String
  init(_ message: String) { why = message }
  var errorDescription: String? { why }
}
let routePath = "proxies/SpotifyRoute"
let home = FileManager.default.homeDirectoryForCurrentUser
let prefs = home.appendingPathComponent("Library/Application Support/Spotify/prefs")
let agent = home.appendingPathComponent("Library/LaunchAgents/local.spotify.route-menu.plist")
let fileManager = FileManager.default

#if !MENU_TEST
  func api(_ path: String, _ method: String = "GET", _ name: String? = nil) throws -> Obj {
    let p = Process()
    let output = Pipe()
    p.executableURL = URL(fileURLWithPath: "/usr/bin/curl")
    var args = [
      "-q", "-fsS", "--noproxy", "*", "--max-time", "3", "--unix-socket",
      "/var/tmp/verge/verge-mihomo.sock", "-X", method,
    ]
    if let name = name {
      args += ["-H", "Content-Type: application/json", "-d", "{\"name\":\"\(name)\"}"]
    }
    p.arguments = args + ["http://localhost/" + path]
    p.standardOutput = output
    p.standardError = FileHandle.nullDevice
    try p.run()
    let raw = output.fileHandleForReading.readDataToEndOfFile()
    p.waitUntilExit()
    guard p.terminationStatus == 0 else {
      throw Issue("无法连接 Spotify 专用线路，请确认 Clash Verge 已启动并载入配置。")
    }
    if raw.isEmpty { return [:] }
    guard let obj = try JSONSerialization.jsonObject(with: raw) as? Obj else {
      throw Issue("无法读取 Clash 状态。")
    }
    return obj
  }
#endif
func state() throws -> String {
  #if !MENU_TEST
    let s = (try? String(contentsOf: prefs, encoding: .utf8)) ?? ""
    let lines = Set(s.components(separatedBy: .newlines))
    guard lines.contains("network.proxy.mode=2"),
      lines.contains("network.proxy.addr=\"127.0.0.1:17896@http\"")
    else {
      throw Issue("Spotify 未设置为专用 HTTP 端口 127.0.0.1:17896，请检查 Spotify 设置。")
    }
  #endif
  let obj = try api(routePath)
  guard let selected = obj["now"] as? String, ["DIRECT", "GLOBAL"].contains(selected),
    (obj["all"] as? [String]) == ["DIRECT", "GLOBAL"]
  else {
    throw Issue("Spotify 专用线路配置已变化，未执行切换。")
  }
  return selected
}
func toggle() throws -> String {
  try selectRoute(state() == "DIRECT" ? "GLOBAL" : "DIRECT")
}
func selectRoute(_ target: String) throws -> String {
  guard ["DIRECT", "GLOBAL"].contains(target) else { throw Issue("未知线路。") }
  if try state() == target { return target }
  if target == "GLOBAL" {
    let global = try api("proxies/GLOBAL")["now"] as? String
    guard let g = global, !["DIRECT", "REJECT", "SpotifyRoute"].contains(g) else {
      throw Issue("请先在 Clash 全局模式中选择一个有效的代理节点。")
    }
  }
  _ = try api(routePath, "PUT", target)
  guard try state() == target else { throw Issue("没有切换成功，请重试。") }
  try drain(target)
  return try state()
}
func drain(_ target: String) throws {
  // Disconnect only old sessions from this listener. Never close the full connection list.
  for attempt in 0...2 {
    let connections = try api("connections")["connections"] as? [Obj] ?? []
    let old = connections.compactMap { conn -> String? in
      guard let m = conn["metadata"] as? Obj, m["inboundName"] as? String == "spotify-local",
        String(describing: m["inboundPort"] ?? "") == "17896",
        let chains = conn["chains"] as? [String], chains.last == "SpotifyRoute",
        chains.dropLast().last != target,
        let id = conn["id"] as? String, UUID(uuidString: id) != nil
      else { return nil }
      return id
    }
    if old.isEmpty { break }
    if attempt == 2 { throw Issue("线路已改变，仍有旧连接。请重启 Spotify 后再试。") }
    guard try state() == target else { return }
    DispatchQueue.concurrentPerform(iterations: min(4, old.count)) { i in
      for index in stride(from: i, to: old.count, by: 4) {
        _ = try? api("connections/" + old[index], "DELETE")
      }
    }
    Thread.sleep(forTimeInterval: 0.18)
  }
}
func loginEnabled() -> Bool { fileManager.fileExists(atPath: agent.path) }
func setLogin(_ enabled: Bool) throws {
  if !enabled {
    if loginEnabled() { try fileManager.removeItem(at: agent) }
    return
  }
  let config: Obj = [
    "Label": "local.spotify.route-menu",
    "ProgramArguments": ["/usr/bin/open", "-g", Bundle.main.bundlePath], "RunAtLoad": true,
    "LimitLoadToSessionType": "Aqua",
  ]
  try fileManager.createDirectory(
    at: agent.deletingLastPathComponent(), withIntermediateDirectories: true)
  try PropertyListSerialization.data(fromPropertyList: config, format: .xml, options: 0).write(
    to: agent, options: .atomic)
}
