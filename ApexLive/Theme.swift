import SwiftUI

extension Color {
    static let carbon = Color(red: 0.031, green: 0.035, blue: 0.043)
    static let rubber = Color(red: 0.078, green: 0.090, blue: 0.106)
    static let redline = Color(red: 1.0, green: 0.188, blue: 0.290)
    static let timingWhite = Color(red: 0.960, green: 0.968, blue: 0.980)
    static let pitGrey = Color(red: 0.545, green: 0.572, blue: 0.619)

    init(hex: String, fallback: Color = .pitGrey) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        guard cleaned.count == 6, let value = UInt64(cleaned, radix: 16) else {
            self = fallback
            return
        }
        self.init(
            red: Double((value >> 16) & 0xFF) / 255,
            green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255
        )
    }
}

enum TeamColors {
    static func color(for team: String) -> Color {
        let key = team.lowercased()
        let colors: [(String, String)] = [
            ("mclaren", "F47600"), ("ferrari", "ED1131"),
            ("red bull", "4781D7"), ("mercedes", "00D7B6"),
            ("aston martin", "229971"), ("alpine", "00A1E8"),
            ("williams", "1868DB"), ("racing bulls", "6C98FF"),
            ("haas", "9C9FA2"), ("audi", "F2003C"), ("cadillac", "C7A56A")
        ]
        return Color(hex: colors.first(where: { key.contains($0.0) })?.1 ?? "8B929E")
    }
}

struct SectionTitle: View {
    let title: String
    var trailing: String? = nil

    var body: some View {
        HStack {
            Text(title).font(.headline).foregroundStyle(Color.timingWhite)
            Spacer()
            if let trailing {
                Text(trailing).font(.caption).foregroundStyle(Color.pitGrey)
            }
        }
        .padding(.horizontal, 16)
    }
}

struct StatusPill: View {
    let text: String
    let isLive: Bool

    var body: some View {
        HStack(spacing: 6) {
            Circle().fill(isLive ? Color.redline : Color.pitGrey).frame(width: 7, height: 7)
            Text(text).font(.caption.weight(.bold)).monospacedDigit()
        }
        .foregroundStyle(isLive ? Color.redline : Color.pitGrey)
        .padding(.horizontal, 10).padding(.vertical, 6)
        .background((isLive ? Color.redline : Color.pitGrey).opacity(0.10), in: Capsule())
    }
}

struct DriverAvatar: View {
    let driver: OpenF1Driver
    var size: CGFloat = 40

    var body: some View {
        ZStack {
            Circle().fill(TeamColors.color(for: driver.teamName).opacity(0.16))
            AsyncImage(url: URL(string: driver.headshotURL ?? "")) { phase in
                switch phase {
                case .success(let image):
                    image.resizable().scaledToFit()
                default:
                    Text(driver.nameAcronym.prefix(1))
                        .font(.system(size: size * 0.38, weight: .heavy, design: .rounded))
                        .foregroundStyle(TeamColors.color(for: driver.teamName))
                }
            }
            .clipShape(Circle())
        }
        .frame(width: size, height: size)
        .overlay(Circle().stroke(TeamColors.color(for: driver.teamName).opacity(0.45), lineWidth: 1))
    }
}

struct EmptyState: View {
    let title: String
    let message: String
    var action: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "antenna.radiowaves.left.and.right.slash")
                .font(.largeTitle).foregroundStyle(Color.pitGrey)
            Text(title).font(.headline)
            Text(message).font(.subheadline).foregroundStyle(Color.pitGrey)
                .multilineTextAlignment(.center)
            if let action {
                Button("重新加载", action: action).buttonStyle(.borderedProminent)
            }
        }
        .padding(28).frame(maxWidth: .infinity)
    }
}
