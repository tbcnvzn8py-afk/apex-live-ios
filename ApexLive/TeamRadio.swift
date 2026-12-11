import SwiftUI
import AVFoundation
import Speech

@MainActor
final class TeamRadioViewModel: ObservableObject {
    @Published private(set) var playingID: String?
    @Published private(set) var transcripts: [String: String] = [:]
    @Published private(set) var loading: Set<String> = []
    @Published private(set) var errors: [String: String] = [:]

    private var player: AVPlayer?
    private var endObserver: NSObjectProtocol?

    func toggle(_ item: TeamRadioMessage) {
        if playingID == item.id {
            stop()
            return
        }
        guard let url = item.url else {
            errors[item.id] = "录音地址无效。"
            return
        }
        stop()
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
        try? AVAudioSession.sharedInstance().setActive(true)
        let player = AVPlayer(url: url)
        self.player = player
        playingID = item.id
        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime, object: player.currentItem, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.stop() }
        }
        player.play()
    }

    func stop() {
        player?.pause()
        player = nil
        playingID = nil
        if let endObserver { NotificationCenter.default.removeObserver(endObserver) }
        endObserver = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    func transcribe(_ item: TeamRadioMessage) async {
        guard !loading.contains(item.id), transcripts[item.id] == nil else { return }
        guard let url = item.url else {
            errors[item.id] = "录音地址无效。"
            return
        }
        loading.insert(item.id)
        errors[item.id] = nil
        defer { loading.remove(item.id) }

        do {
            guard await Self.requestAuthorization() else {
                throw Self.failure("未获得语音识别权限，请在系统设置中允许。")
            }
            guard let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US")), recognizer.isAvailable else {
                throw Self.failure("英文语音识别当前不可用，请稍后重试。")
            }
            let (data, response) = try await URLSession.shared.data(from: url)
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
                throw Self.failure("录音下载失败，请稍后重试。")
            }
            let file = FileManager.default.temporaryDirectory
                .appendingPathComponent("apex-tr-\(UUID().uuidString).mp3")
            try data.write(to: file, options: .atomic)
            defer { try? FileManager.default.removeItem(at: file) }
            let text = try await Self.recognize(file: file, recognizer: recognizer)
            transcripts[item.id] = text.isEmpty ? "未识别到清晰语音。" : text
        } catch {
            errors[item.id] = error.localizedDescription
        }
    }

    private static func requestAuthorization() async -> Bool {
        await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status == .authorized)
            }
        }
    }

    private static func recognize(file: URL, recognizer: SFSpeechRecognizer) async throws -> String {
        try await withCheckedThrowingContinuation { continuation in
            let request = SFSpeechURLRecognitionRequest(url: file)
            request.shouldReportPartialResults = false
            var completed = false
            _ = recognizer.recognitionTask(with: request) { result, error in
                if let error, !completed {
                    completed = true
                    continuation.resume(throwing: error)
                } else if let result, result.isFinal, !completed {
                    completed = true
                    continuation.resume(returning: result.bestTranscription.formattedString)
                }
            }
        }
    }

    private static func failure(_ message: String) -> NSError {
        NSError(domain: "ApexLive.TeamRadio", code: 1, userInfo: [NSLocalizedDescriptionKey: message])
    }
}

struct TeamRadioList: View {
    let messages: [TeamRadioMessage]
    let drivers: [OpenF1Driver]
    @StateObject private var model = TeamRadioViewModel()

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                Text("TR 车队无线电 · 公开录音")
                    .font(.caption.weight(.semibold)).foregroundStyle(Color.timingWhite)
                Text("无官方逐字稿；可播放或转文字，英文识别结果仅供参考")
                    .font(.caption2).foregroundStyle(Color.pitGrey)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16).padding(.vertical, 10)

            if messages.isEmpty {
                EmptyState(title: "暂无公开 TR", message: "当前场次没有公开车队无线电，或上游尚未提供录音。")
            } else {
                LazyVStack(spacing: 0) {
                    ForEach(messages) { item in
                        TeamRadioRow(
                            item: item, model: model,
                            driver: drivers.first(where: { $0.driverNumber == item.driverNumber })
                        )
                        Divider().overlay(Color.white.opacity(0.07))
                    }
                }
            }
        }
        .background(Color.rubber.opacity(0.42))
        .onDisappear { model.stop() }
    }
}

private struct TeamRadioRow: View {
    let item: TeamRadioMessage
    @ObservedObject var model: TeamRadioViewModel
    let driver: OpenF1Driver?

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(alignment: .center, spacing: 10) {
                if let driver {
                    DriverAvatar(driver: driver, size: 40)
                } else {
                    Text("#\(item.driverNumber)")
                        .font(.caption.weight(.bold)).frame(width: 40, height: 40)
                        .background(Color.white.opacity(0.06), in: Circle())
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text(driver.map { "#\(item.driverNumber) \($0.nameAcronym) · \($0.chineseName)" } ?? "#\(item.driverNumber) 车队无线电")
                        .font(.subheadline.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.8)
                    Text("\(driver?.teamChineseName ?? "F1") · \(item.date.formatted(date: .omitted, time: .shortened))")
                        .font(.caption).foregroundStyle(Color.pitGrey).lineLimit(1)
                }
                Spacer(minLength: 4)
                Button { model.toggle(item) } label: {
                    Image(systemName: model.playingID == item.id ? "stop.fill" : "play.fill")
                        .font(.headline).frame(width: 36, height: 36)
                        .background(Color.redline.opacity(0.16), in: Circle())
                }
                .accessibilityLabel(model.playingID == item.id ? "停止播放" : "播放车队无线电")
            }

            if let transcript = model.transcripts[item.id] {
                Text(transcript)
                    .font(.subheadline).foregroundStyle(Color.timingWhite)
                    .textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10).background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 8))
            } else {
                Button {
                    Task { await model.transcribe(item) }
                } label: {
                    HStack(spacing: 6) {
                        if model.loading.contains(item.id) {
                            ProgressView().scaleEffect(0.7)
                        } else {
                            Image(systemName: "text.quote")
                        }
                        Text(model.loading.contains(item.id) ? "正在识别…" : "转文字")
                    }
                    .font(.caption.weight(.semibold))
                }
                .disabled(model.loading.contains(item.id))
            }
            if let error = model.errors[item.id] {
                Text(error).font(.caption).foregroundStyle(.yellow)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
    }
}
