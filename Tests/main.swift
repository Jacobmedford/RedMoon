import CoreGraphics
import Foundation

var p = Profile(dim: 0, warmth: 0)
let base: Ramp = [[0, 0.43, 1], [0, 0.5, 0.98], [0, 0.42, 0.9]]
precondition(p.neutral && matches(scaled(base, p), base))
precondition(!matches(base, [[0], [0], [0]]))
p.warmth = 100
precondition(p.gains[0] == 1 && p.gains[1] < 0.04 && p.gains[2] == 0)
precondition(!matches(scaled(base, p), base))
for d in 0...100 {
  p.dim = Double(d)
  var previous: Float = 1
  for w in 0...100 {
    p.warmth = Double(w)
    let rgb = p.gains
    precondition(
      rgb[0] >= 0.279 && rgb[0] <= 1 && rgb[1] <= previous && rgb[1] >= rgb[2] && rgb[2] >= 0)
    precondition((0...0.86).contains(p.tintAlpha) && (0...0.56).contains(p.tintRed))
    previous = rgb[1]
  }
}
p.included = false
let copy = try JSONDecoder().decode(Profile.self, from: JSONEncoder().encode(p))
precondition(copy == p && copy.neutral)
print("Passed 10,201 setting combinations, calibration, readback and persistence checks")

func testSession() {
  var hardware = base
  var writes = 0
  var resets = 0
  var reject = false
  var ignore = false
  func session() -> GammaSession {
    GammaSession(
      read: { hardware },
      write: { table in
        writes += 1
        if reject { return false }
        if !ignore { hardware = table }
        return true
      }, reset: { resets += 1 })
  }
  let controller = session()
  controller.restore()
  precondition(writes == 0)
  var profile = Profile()
  precondition(controller.apply(profile))
  profile.warmth = 100
  precondition(controller.apply(profile) && hardware == scaled(base, profile))
  profile.overlay = true
  precondition(!controller.apply(profile) && hardware == base)
  profile.overlay = false
  ignore = true
  precondition(!controller.apply(profile) && resets == 0)
  ignore = false
  reject = true
  precondition(!session().apply(profile) && resets == 0)
  reject = false
  let interrupted = session()
  precondition(interrupted.apply(profile))
  reject = true
  interrupted.restore()
  precondition(resets == 1)
  print(
    "Passed simulated RGB writes, overlay handoff, ignored and rejected writes, and restore failure"
  )
}
testSession()

for area in [CGRect(x: 0, y: 51, width: 1728, height: 1033),
             CGRect(x: 888, y: 1117, width: 1920, height: 1050),
             CGRect(x: -800, y: -200, width: 800, height: 300)] {
  for x in [area.minX, area.midX, area.maxX] {
    let anchor = CGRect(x: x, y: area.maxY, width: 0, height: 24)
    let panel = dropdownFrame(size: CGSize(width: 348, height: 389), anchor: anchor, visible: area)
    precondition(area.insetBy(dx: 6, dy: 6).contains(panel))
    precondition(panel.maxY == area.maxY - 6 && panel.height == min(389, area.height - 12))
  }
}
print("Passed dropdown placement checks")
