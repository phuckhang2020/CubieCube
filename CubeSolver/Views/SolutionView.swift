// Màn hình lời giải: khối 3D + điều khiển từng bước.

import SwiftUI

final class SolutionPlayer: ObservableObject {
    let startFacelets: [Int]
    let moves: [Int]
    let scene = CubeSceneController()

    @Published private(set) var step = 0      // số nước đã thực hiện
    @Published var playing = false
    @Published var speed: Double = 1.0        // 0.5x ... 2x

    init(startFacelets: [Int], moves: [Int]) {
        self.startFacelets = startFacelets
        self.moves = moves
        scene.load(facelets: startFacelets)
    }

    private var duration: TimeInterval { 0.4 / speed }

    var isFinished: Bool { step >= moves.count }

    func next() {
        guard step < moves.count, !scene.isAnimating else { return }
        let m = moves[step]
        step += 1
        scene.perform(m, animated: true, duration: duration) { [weak self] in
            self?.continuePlayingIfNeeded()
        }
    }

    func previous() {
        playing = false
        guard step > 0, !scene.isAnimating else { return }
        step -= 1
        scene.perform(MoveNotation.inverse(moves[step]), animated: true, duration: duration)
    }

    func togglePlay() {
        if playing {
            playing = false
            return
        }
        if isFinished { jump(to: 0) }
        playing = true
        if !scene.isAnimating { next() }
    }

    private func continuePlayingIfNeeded() {
        guard playing else { return }
        if isFinished {
            playing = false
            return
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15 / speed) { [weak self] in
            guard let self = self, self.playing else { return }
            self.next()
        }
    }

    /// Nhảy ngay tới sau nước thứ `target` (không hoạt ảnh)
    func jump(to target: Int) {
        playing = false
        let t = min(max(0, target), moves.count)
        scene.load(facelets: startFacelets)
        for i in 0..<t {
            scene.perform(moves[i], animated: false)
        }
        step = t
    }
}

struct SolutionView: View {
    @StateObject private var player: SolutionPlayer
    @Environment(\.dismiss) private var dismiss

    init(startFacelets: [Int], moves: [Int]) {
        _player = StateObject(wrappedValue: SolutionPlayer(startFacelets: startFacelets, moves: moves))
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 12) {
                CubeSceneView(controller: player.scene)
                    .frame(maxWidth: .infinity)
                    .frame(height: 320)

                currentMoveInfo
                moveStrip
                controls
                speedControl
                Spacer(minLength: 0)
            }
            .padding(.vertical)
            .navigationTitle("Lời giải: \(player.moves.count) nước")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Đóng") { dismiss() }
                }
            }
        }
    }

    private var currentMoveInfo: some View {
        VStack(spacing: 4) {
            if player.isFinished {
                Text("Hoàn thành! 🎉")
                    .font(.title2.bold())
                Text("Khối đã được giải.")
                    .foregroundColor(.secondary)
            } else {
                let m = player.moves[player.step]
                Text("Bước \(player.step + 1)/\(player.moves.count):  \(MoveNotation.name(m))")
                    .font(.title2.bold().monospacedDigit())
                Text(MoveNotation.describe(m))
                    .foregroundColor(.secondary)
            }
        }
        .font(.subheadline)
        .multilineTextAlignment(.center)
        .frame(minHeight: 56)
        .padding(.horizontal)
    }

    private var moveStrip: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(Array(player.moves.enumerated()), id: \.offset) { i, m in
                        Button {
                            player.jump(to: i)
                        } label: {
                            Text(MoveNotation.name(m))
                                .font(.system(.body, design: .monospaced).weight(.semibold))
                                .frame(minWidth: 40, minHeight: 36)
                                .background(
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(i == player.step ? Color.accentColor :
                                                (i < player.step ? Color.secondary.opacity(0.15) : Color.secondary.opacity(0.3)))
                                )
                                .foregroundColor(i == player.step ? Color.white : (i < player.step ? Color.secondary : Color.primary))
                        }
                        .buttonStyle(.plain)
                        .id(i)
                    }
                }
                .padding(.horizontal)
            }
            .onChange(of: player.step) { s in
                withAnimation { proxy.scrollTo(min(s, max(player.moves.count - 1, 0)), anchor: .center) }
            }
        }
    }

    private var controls: some View {
        HStack(spacing: 28) {
            Button { player.jump(to: 0) } label: {
                Image(systemName: "backward.end.fill")
            }
            .disabled(player.step == 0)

            Button { player.previous() } label: {
                Image(systemName: "backward.fill")
            }
            .disabled(player.step == 0)

            Button { player.togglePlay() } label: {
                Image(systemName: player.playing ? "pause.circle.fill" : "play.circle.fill")
                    .font(.system(size: 54))
            }

            Button { player.next() } label: {
                Image(systemName: "forward.fill")
            }
            .disabled(player.isFinished)

            Button { player.jump(to: player.moves.count) } label: {
                Image(systemName: "forward.end.fill")
            }
            .disabled(player.isFinished)
        }
        .font(.title2)
    }

    private var speedControl: some View {
        HStack {
            Image(systemName: "tortoise")
            Slider(value: $player.speed, in: 0.5...2.5)
            Image(systemName: "hare")
        }
        .foregroundColor(.secondary)
        .padding(.horizontal, 32)
    }
}
