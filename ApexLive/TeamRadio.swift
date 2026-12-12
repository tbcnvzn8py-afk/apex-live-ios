import SwiftUI
import AVFoundation
import Speech

private struct TeamRadioTextEntry: Codable {
    let english: String
    let chinese: String?
}

@MainActor
final class TeamRadioViewModel: ObservableObject {
    @Published private(set) var playingID: String?
    @Published private(set) var transcripts: [String: String] = [:]
    @Published private(set) var translations: [String: String] = [:]
    @Published private(set) var translationErrors: [String: String] = [:]
    @Published private(set) var loading: Set<String> = []
    @Published private(set) var errors: [String: String] = [:]

    private var player: AVPlayer?
    private var endObserver: NSObjectProtocol?
    private var queue: [String: TeamRadioMessage] = [:]
    private var autoTask: Task<Void, Never>?
    private let storeURL: URL

    init(storeURL: URL? = nil) {
        self.storeURL = storeURL ?? FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("apex-team-radio-text-v1.json")
        if let data = try? Data(contentsOf: self.storeURL),
           let entries = try? JSONDecoder().decode([String: TeamRadioTextEntry].self, from: data) {
            transcripts = entries.mapValues(\.english)
            translations = entries.compactMapValues(\.chinese)
        }
    }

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

    func transcribeAutomatically(_ messages: [TeamRadioMessage]) {
        for item in messages {
            let source = transcripts[item.id]
            if source == nil || (translations[item.id] == nil && source?.isEmpty == false) {
                queue[item.id] = item
            }
        }
        processNext()
    }

    func cancelAutomatic() {
        autoTask?.cancel()
        autoTask = nil
        queue.removeAll()
    }

    private func processNext() {
        guard autoTask == nil, let item = queue.values.sorted(by: { $0.date > $1.date }).first else { return }
        autoTask = Task { [weak self] in
            guard let self else { return }
            if self.transcripts[item.id] == nil {
                await self.transcribe(item)
            } else {
                await self.translate(item)
            }
            self.queue.removeValue(forKey: item.id)
            self.autoTask = nil
            self.processNext()
        }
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
            transcripts[item.id] = text
            persist()
            if !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                await translate(item)
            }
        } catch {
            errors[item.id] = error.localizedDescription
        }
    }

    func translate(_ item: TeamRadioMessage) async {
        guard translations[item.id] == nil,
              let source = transcripts[item.id],
              !source.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        translationErrors[item.id] = nil
        do {
            translations[item.id] = try await TeamRadioTranslator.chinese(for: source)
            persist()
        } catch {
            translationErrors[item.id] = error.localizedDescription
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

    private func persist() {
        let ids = Set(transcripts.keys).union(translations.keys)
        var entries: [String: TeamRadioTextEntry] = [:]
        for id in ids {
            if let english = transcripts[id] {
                entries[id] = TeamRadioTextEntry(english: english, chinese: translations[id])
            }
        }
        guard let data = try? JSONEncoder().encode(entries) else { return }
        let directory = storeURL.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try? data.write(to: storeURL, options: .atomic)
    }

    private static func failure(_ message: String) -> NSError {
        NSError(domain: "ApexLive.TeamRadio", code: 1, userInfo: [NSLocalizedDescriptionKey: message])
    }
}

struct TeamRadioList: View {
    let messages: [TeamRadioMessage]
    let drivers: [OpenF1Driver]
    @StateObject private var model = TeamRadioViewModel()
    @AppStorage("teamRadio.autoTranscribe") private var autoTranscribe = true

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                Text("TR 车队无线电 · 公开录音")
                    .font(.caption.weight(.semibold)).foregroundStyle(Color.timingWhite)
                Text("英文为语音识别，中文为在线机器翻译；均非官方逐字稿")
                    .font(.caption2).foregroundStyle(Color.pitGrey)
                Toggle("自动转文字并显示中英对照", isOn: $autoTranscribe)
                    .font(.caption)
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
        .onAppear {
            if autoTranscribe { model.transcribeAutomatically(messages) }
        }
        .onChange(of: autoTranscribe) { enabled in
            if enabled {
                model.transcribeAutomatically(messages)
            } else {
                model.cancelAutomatic()
            }
        }
        .onChange(of: messages.map(\.id)) { _ in
            if autoTranscribe { model.transcribeAutomatically(messages) }
        }
        .onDisappear {
            model.stop()
            model.cancelAutomatic()
        }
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
                if transcript.isEmpty {
                    Text("未识别到清晰语音。").font(.caption).foregroundStyle(Color.pitGrey)
                } else {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("EN · 语音识别原文")
                            .font(.caption2.weight(.semibold)).foregroundStyle(Color.pitGrey)
                        Text(transcript)
                            .font(.subheadline).foregroundStyle(Color.timingWhite)
                            .textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
                        Divider().overlay(Color.white.opacity(0.08))
                        Text("中文 · 机器翻译")
                            .font(.caption2.weight(.semibold)).foregroundStyle(Color.redline)
                        if let translation = model.translations[item.id] {
                            Text(translation)
                                .font(.subheadline).foregroundStyle(Color.timingWhite)
                                .textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
                        } else if let error = model.translationErrors[item.id] {
                            Text(error).font(.caption).foregroundStyle(.yellow)
                            Button("重试中文翻译") { Task { await model.translate(item) } }
                                .font(.caption.weight(.semibold))
                        } else {
                            HStack(spacing: 7) {
                                if model.loading.contains(item.id) { ProgressView().scaleEffect(0.7) }
                                Text("正在等待或翻译中文…")
                            }
                            .font(.caption).foregroundStyle(Color.pitGrey)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10).background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 8))
                }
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
