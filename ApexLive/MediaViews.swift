import SwiftUI

struct DriverPhotoView: View {
    let urlString: String?
    let code: String
    let teamName: String
    var size: CGFloat = 40

    var body: some View {
        ZStack {
            Circle().fill(TeamColors.color(for: teamName).opacity(0.16))
            AsyncImage(url: URL(string: urlString ?? "")) { phase in
                switch phase {
                case .success(let image): image.resizable().scaledToFit()
                default:
                    Text(code.prefix(1)).font(.system(size: size * 0.38, weight: .heavy, design: .rounded))
                        .foregroundStyle(TeamColors.color(for: teamName))
                }
            }
            .clipShape(Circle())
        }
        .frame(width: size, height: size)
        .overlay(Circle().stroke(TeamColors.color(for: teamName).opacity(0.5), lineWidth: 1))
    }
}

struct DriverPortrait: View {
    let driver: OpenF1Driver

    var body: some View {
        ZStack(alignment: .bottom) {
            LinearGradient(
                colors: [TeamColors.color(for: driver.teamName).opacity(0.36), Color.rubber],
                startPoint: .top, endPoint: .bottom
            )
            AsyncImage(url: URL(string: driver.headshotURL ?? "")) { phase in
                switch phase {
                case .success(let image):
                    image.resizable().scaledToFit().padding(.top, 8)
                default:
                    Text(driver.nameAcronym).font(.system(size: 36, weight: .black, design: .rounded))
                        .foregroundStyle(Color.timingWhite)
                }
            }
        }
        .frame(width: 124, height: 142)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(alignment: .bottomTrailing) {
            TeamLogoView(teamName: driver.teamName, size: 42).padding(7)
        }
        .accessibilityLabel("\(driver.chineseName)照片")
    }
}

struct TeamLogoView: View {
    let teamName: String
    var size: CGFloat = 42

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.22).fill(Color.white)
            AsyncImage(url: MediaCatalog.teamLogoURL(teamName: teamName)) { phase in
                switch phase {
                case .success(let image): image.resizable().scaledToFit().padding(size * 0.14)
                default:
                    Text(String(teamName.prefix(3)).uppercased())
                        .font(.system(size: size * 0.22, weight: .black, design: .rounded))
                        .foregroundStyle(TeamColors.color(for: teamName))
                }
            }
        }
        .frame(width: size, height: size)
        .accessibilityLabel("\(F1Localization.team(teamName))车队标志")
    }
}

struct TrackMapView: View {
    let circuitName: String
    var remoteURL: String? = nil

    var body: some View {
        AsyncImage(url: MediaCatalog.trackImageURL(circuitName: circuitName, remoteURL: remoteURL)) { phase in
            switch phase {
            case .success(let image):
                image.resizable().scaledToFit()
            case .failure:
                Image(systemName: "map").resizable().scaledToFit().padding(20)
                    .foregroundStyle(Color.pitGrey)
            default:
                ProgressView().tint(.redline)
            }
        }
        .accessibilityLabel("\(F1Localization.circuit(circuitName))赛道图")
    }
}
