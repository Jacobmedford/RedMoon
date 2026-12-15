import CoreGraphics
import Foundation

func dropdownFrame(size: CGSize, anchor: CGRect, visible: CGRect) -> CGRect {
  let bounds = visible.insetBy(dx: 6, dy: 6)
  let top = max(bounds.minY, min(bounds.maxY, anchor.minY - 6))
  let width = min(size.width, bounds.width)
  let height = min(size.height, max(0, top - bounds.minY))
  let left = min(max(bounds.minX, round(anchor.midX - width / 2)), bounds.maxX - width)
  return CGRect(x: left, y: top - height, width: width, height: height)
}
