import ServiceManagement
import SwiftUI

let coral = Color(red: 1, green: 0.35, blue: 0.29)
struct ControlStrip: View {
  let name: String
  let symbol: String
  let colors: [Color]
  @Binding var value: Double
  var body: some View {
    VStack(spacing: 9) {
      HStack {
        Image(systemName: symbol).foregroundStyle(colors.last!).frame(width: 18)
        Text(name).fontWeight(.medium)
        Spacer()
        Text("\(Int(value))%").monospacedDigit().foregroundStyle(.secondary)
      }
      GeometryReader { geo in
        let span = max(1, geo.size.width - 16)
        ZStack(alignment: .leading) {
          Capsule().fill(LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing))
            .frame(height: 6)
          Circle().fill(.white).shadow(color: .black.opacity(0.5), radius: 3, y: 1).frame(
            width: 16, height: 16
          ).offset(x: span * value / 100)
        }.frame(height: 20).contentShape(Rectangle())
          .gesture(
            DragGesture(minimumDistance: 0).onChanged {
              value = max(0, min(100, round(($0.location.x - 8) * 100 / span)))
            })
      }.frame(height: 20)
        .accessibilityElement().accessibilityLabel(name).accessibilityValue("\(Int(value)) percent")
        .accessibilityAdjustableAction {
          value = max(0, min(100, value + ($0 == .increment ? 1 : -1)))
        }
    }
  }
}

struct Dashboard: View {
  @ObservedObject var model: Model
  @Environment(\.accessibilityReduceMotion) var reduce
  @State var login = SMAppService.mainApp.status == .enabled
  @State var notice = ""
  var body: some View {
    VStack(spacing: 16) {
      HStack(spacing: 12) {
        ZStack {
          Circle().fill(
            LinearGradient(
              colors: [.orange, coral, .red.opacity(0.35)], startPoint: .topLeading,
              endPoint: .bottomTrailing))
          Circle().fill(Color(red: 0.16, green: 0.07, blue: 0.09)).offset(
            x: model.active ? 14 : 6, y: -5)
        }.frame(width: 36, height: 36).clipShape(Circle()).shadow(
          color: coral.opacity(model.active ? 0.8 : 0.16), radius: 12)
        VStack(alignment: .leading, spacing: 3) {
          Text("Redglass").font(.system(size: 19, weight: .semibold, design: .rounded))
          Text(model.active ? "Filter on" : "Filter off").font(.caption).foregroundStyle(.secondary)
        }
        Spacer()
        Toggle("Filter", isOn: $model.active).labelsHidden().toggleStyle(.switch)
      }
      VStack(spacing: 15) {
        HStack {
          Image(systemName: "display")
          Menu {
            ForEach(Array(model.monitors.enumerated()), id: \.element.id) { i, m in
              Button("\(i+1). \(m.screen.localizedName)") { model.selection = m.id }
            }
          } label: {
            Text(
              model.monitors.first(where: { $0.id == model.selection })?.screen.localizedName
                ?? "No display")
          }.menuStyle(.borderlessButton).lineLimit(1).frame(maxWidth: 200)
          Spacer()
          Toggle("Include display", isOn: $model.profile.included).labelsHidden().toggleStyle(
            .switch
          ).controlSize(.small).help("Include this display")
        }
        Divider()
        ControlStrip(
          name: "Dimming", symbol: "moon.fill",
          colors: [.white.opacity(0.2), Color(red: 0.77, green: 0.79, blue: 1)],
          value: $model.profile.dim)
        ControlStrip(
          name: "Warmth", symbol: "sun.max.fill", colors: [.white, .orange, coral, .red],
          value: $model.profile.warmth)
        HStack(spacing: 6) {
          ForEach([("Clear", 0), ("Amber", 45), ("Sunset", 75), ("Red", 100)], id: \.1) {
            title, n in
            Button {
              withAnimation(reduce ? nil : .easeOut(duration: 0.22)) {
                model.profile.warmth = Double(n)
              }
            } label: {
              Text(title).font(.system(size: 11, weight: .medium)).frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                .background(
                  model.profile.warmth == Double(n) ? coral.opacity(0.34) : .white.opacity(0.065),
                  in: Capsule())
            }.buttonStyle(.plain)
          }
        }
        HStack {
          Toggle("Force overlay", isOn: $model.profile.overlay).toggleStyle(.checkbox)
          Spacer()
          Text(model.modes[model.selection] ?? (model.profile.overlay ? "Overlay" : "Auto RGB"))
            .foregroundStyle(.secondary)
        }.font(.caption)
      }.padding(15).background(.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(.white.opacity(0.1)))
      HStack {
        Toggle(
          "Open at login",
          isOn: Binding(
            get: { login },
            set: { flag in
              do {
                if flag {
                  try SMAppService.mainApp.register()
                } else {
                  try SMAppService.mainApp.unregister()
                }
                notice =
                  SMAppService.mainApp.status == .requiresApproval
                  ? "Approve Redglass in System Settings > Login Items." : ""
              } catch { notice = "Check Login Items in System Settings." }
              login = SMAppService.mainApp.status == .enabled
            })
        ).toggleStyle(.checkbox)
        Spacer()
        Button {
          model.active = false
        } label: {
          Label("Restore", systemImage: "arrow.uturn.backward")
        }.disabled(!model.active).keyboardShortcut("r")
        Button {
          NSApp.terminate(nil)
        } label: {
          Image(systemName: "power")
        }.help("Quit Redglass").keyboardShortcut("q")
      }.controlSize(.small)
      if !notice.isEmpty { Text(notice).font(.caption) }
    }.padding(20).frame(width: 348)
      .background {
        ZStack(alignment: .topLeading) {
          Rectangle().fill(.ultraThinMaterial)
          Color.black.opacity(0.44)
          RadialGradient(
            colors: [coral.opacity(model.active ? 0.42 : 0.17), .clear], center: .topLeading,
            startRadius: 0, endRadius: 260)
        }
      }.tint(coral).preferredColorScheme(.dark)
      .animation(reduce ? nil : .spring(response: 0.38, dampingFraction: 0.8), value: model.active)
      .onAppear { login = SMAppService.mainApp.status == .enabled }
  }
}
