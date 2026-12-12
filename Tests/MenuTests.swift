import AppKit

var selected = "DIRECT"
var writes = [String]()
func api(_ path: String, _ method: String = "GET", _ name: String? = nil) throws -> Obj {
  if path == "connections" { return ["connections": [Obj]()] }
  if path == "proxies/GLOBAL" { return ["now": "node"] }
  precondition(path == routePath)
  if method == "PUT" {
    writes.append(name!)
    selected = name!
  }
  return ["now": selected, "all": ["DIRECT", "GLOBAL"]]
}

func runMenuTests() {
  let app = NSApplication.shared
  app.setActivationPolicy(.accessory)
  let delegate = SwitchDelegate()
  app.delegate = delegate

  func check(_ route: String, _ expected: [String]) {
    let d = delegate
    precondition(d.item.menu === d.menu && d.item.button!.title.isEmpty)
    precondition(d.item.button!.imagePosition == .imageOnly && d.item.button!.image != nil)
    precondition(d.item.button!.image!.isTemplate && d.last == route)
    precondition(d.direct.state == (route == "DIRECT" ? .on : .off))
    precondition(d.proxy.state == (route == "GLOBAL" ? .on : .off))
    precondition(writes == expected)
    print(
      route, "button", d.item.button!.frame.width, "image", d.item.button!.image!.size, "writes",
      writes)
  }
  func after(_ task: @escaping () -> Void) {
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35, execute: task)
  }
  after {
    check("DIRECT", [])
    let initial = delegate.item.button!.image!.tiffRepresentation
    delegate.menuWillOpen(delegate.menu)
    delegate.menu.cancelTracking()
    delegate.menu.performActionForItem(at: delegate.menu.index(of: delegate.direct))
    after {
      check("DIRECT", [])
      delegate.menu.performActionForItem(at: delegate.menu.index(of: delegate.proxy))
      after {
        check("GLOBAL", ["GLOBAL"])
        precondition(initial != delegate.item.button!.image!.tiffRepresentation)
        delegate.menuWillOpen(delegate.menu)
        delegate.menu.performActionForItem(at: delegate.menu.index(of: delegate.proxy))
        after {
          check("GLOBAL", ["GLOBAL"])
          delegate.menu.performActionForItem(at: delegate.menu.index(of: delegate.direct))
          after {
            check("DIRECT", ["GLOBAL", "DIRECT"])
            print("passed")
            exit(0)
          }
        }
      }
    }
  }
  withExtendedLifetime(delegate) { app.run() }
}
