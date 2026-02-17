import Foundation
import Combine
import AVFoundation
import WatchKit

class AudioManager: ObservableObject {
    private var recorder: AVAudioRecorder?
    private var meterTimer: Timer?

    @Published var isRunning = false
    @Published var currentLevel: Float = 0.0
    @Published var errorMessage: String?

    // 감지 임계값 (-60dB ~ 0dB, 높을수록 덜 민감)
    var thresholdDB: Float = -30.0
    // 진동 간 최소 간격 (초)
    var hapticCooldown: TimeInterval = 0.3

    private var lastHapticTime: Date = .distantPast

    // MARK: - 시작
    func start() {
        guard !isRunning else { return }

        AVAudioApplication.requestRecordPermission { [weak self] granted in
            DispatchQueue.main.async {
                guard let self else { return }
                if granted {
                    self.startRecorder()
                } else {
                    self.errorMessage = "마이크 권한이 필요합니다."
                }
            }
        }
    }

    private func startRecorder() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.record, mode: .default)
            try session.setActive(true)
        } catch {
            errorMessage = "오디오 세션 오류: \(error.localizedDescription)"
            return
        }

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("sound_monitor.caf")

        let settings: [String: Any] = [
            AVFormatIDKey: kAudioFormatLinearPCM,
            AVSampleRateKey: 16000.0,
            AVNumberOfChannelsKey: 1,
            AVLinearPCMBitDepthKey: 16,
            AVLinearPCMIsFloatKey: false
        ]

        do {
            recorder = try AVAudioRecorder(url: url, settings: settings)
            recorder?.isMeteringEnabled = true
            recorder?.record()
        } catch {
            errorMessage = "녹음기 시작 실패: \(error.localizedDescription)"
            return
        }

        // 메인 스레드 타이머로 주기적으로 미터링 읽기
        meterTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            self?.checkAudioLevel()
        }

        isRunning = true
        errorMessage = nil
    }

    // 메인 스레드에서 0.1초마다 호출
    private func checkAudioLevel() {
        guard let recorder else { return }

        recorder.updateMeters()
        let db = recorder.averagePower(forChannel: 0)

        // dB를 0~1로 정규화 (-60dB ~ 0dB)
        let normalized = max(0, min(1, (db + 60) / 60))
        currentLevel = normalized

        // 햅틱 트리거
        let now = Date()
        guard db > thresholdDB,
              now.timeIntervalSince(lastHapticTime) > hapticCooldown else { return }

        lastHapticTime = now
        WKInterfaceDevice.current().play(.notification)
    }

    // MARK: - 중지
    func stop() {
        meterTimer?.invalidate()
        meterTimer = nil

        recorder?.stop()
        recorder = nil

        try? AVAudioSession.sharedInstance().setActive(false)

        isRunning = false
        currentLevel = 0
    }
}
