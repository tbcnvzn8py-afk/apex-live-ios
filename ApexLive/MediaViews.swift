import SwiftUI

struct BundledDriverImage: View {
    let code: String
    let urlString: String?
    let teamName: String

    var body: some View {
        if let image = UIImage(named: MediaCatalog.driverAssetName(code)) {
            Image(uiImage: image).resizable().scaledToFit()
        } else {
            AsyncImage(url: URL(string: urlString ?? "")) { phase in
                switch phase {
                case .success(let image): image.resizable().scaledToFit()
                default:
                    Text(code.prefix(1)).font(.title.weight(.black))
                        .foregroundStyle(TeamColors.color(for: teamName))
                }
            }
        }
    }
}

struct DriverPhotoView: View {
    let urlString: String?
    let code: String
    let teamName: String
    var size: CGFloat = 40
    var nationality: String? = nil

    var body: some View {
        ZStack {
            Circle().fill(TeamColors.color(for: teamName).opacity(0.16))
            BundledDriverImage(code: code, urlString: urlString, teamName: teamName).clipShape(Circle())
        }
        .frame(width: size, height: size)
        .overlay(Circle().stroke(TeamColors.color(for: teamName).opacity(0.5), lineWidth: 1))
        .overlay(alignment: .bottomTrailing) {
            if let flag = F1Localization.nationalityFlag(nationality) {
                Text(flag)
                    .font(.system(size: size * 0.30))
                    .padding(size * 0.025)
                    .background(Circle().fill(Color.carbon))
                    .overlay(Circle().stroke(Color.white.opacity(0.65), lineWidth: 0.7))
                    .offset(x: size * 0.035, y: size * 0.035)
                    .accessibilityHidden(true)
            }
        }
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
            BundledDriverImage(
                code: driver.nameAcronym, urlString: driver.headshotURL, teamName: driver.teamName
            )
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
            Circle().fill(TeamColors.color(for: teamName))
            if let asset = MediaCatalog.teamAssetName(teamName), let image = UIImage(named: asset) {
                Image(uiImage: image).resizable().scaledToFit()
            } else {
                AsyncImage(url: MediaCatalog.teamLogoURL(teamName: teamName)) { phase in
                    switch phase {
                    case .success(let image): image.resizable().scaledToFit().padding(size * 0.18)
                    default:
                        Text(String(teamName.prefix(3)).uppercased())
                            .font(.system(size: size * 0.22, weight: .black, design: .rounded))
                            .foregroundStyle(.white)
                    }
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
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
