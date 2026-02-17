import SwiftUI
import WatchKit

struct ContentView: View {
    @StateObject private var audioManager = AudioManager()

    var body: some View {
        VStack(spacing: 12) {

            // 상태 표시
            Circle()
                .fill(audioManager.isRunning ? Color.green : Color.gray.opacity(0.3))
                .frame(width: 20, height: 20)
                .scaleEffect(audioManager.isRunning ? 1.0 + CGFloat(audioManager.currentLevel * 0.5) : 1.0)
                .animation(.easeOut(duration: 0.1), value: audioManager.currentLevel)

            Text(audioManager.isRunning ? "감지 중" : "준비 완료")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(audioManager.isRunning ? .green : .white)

            // 음량 미터
            if audioManager.isRunning {
                HStack(spacing: 2) {
                    ForEach(0..<10, id: \.self) { i in
                        Rectangle()
                            .fill(barColor(index: i))
                            .frame(width: 10, height: 8)
                            .opacity(Float(i) * 0.1 < audioManager.currentLevel ? 1.0 : 0.2)
                    }
                }

                Text(String(format: "Level: %.2f", audioManager.currentLevel))
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(.yellow)
            }

            // 에러 메시지
            if let error = audioManager.errorMessage {
                Text(error)
                    .font(.caption2)
                    .foregroundColor(.red)
                    .multilineTextAlignment(.center)
            }

            // 메인 버튼
            Button(action: toggleRunning) {
                Text(audioManager.isRunning ? "중지" : "시작")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(audioManager.isRunning ? Color.red : Color.blue)
                    .cornerRadius(12)
            }
            .buttonStyle(.plain)
        }
        .padding()
    }

    private func toggleRunning() {
        if audioManager.isRunning {
            audioManager.stop()
        } else {
            audioManager.start()
        }
    }

    private func barColor(index: Int) -> Color {
        if index < 4 { return .green }
        if index < 7 { return .yellow }
        return .red
    }
}
