// Màn hình nhập màu khối Rubik.

import SwiftUI

final class SolverStore: ObservableObject {
    @Published var ready = false
    @Published var loadSeconds: Double = 0

    init() {
        let start = Date()
        DispatchQueue.global(qos: .userInitiated).async {
            _ = TwoPhaseSolver.shared
            let elapsed = Date().timeIntervalSince(start)
            DispatchQueue.main.async {
                self.loadSeconds = elapsed
                self.ready = true
            }
        }
    }
}

struct SolveResult: Identifiable {
    let id = UUID()
    let facelets: [Int]
    let moves: [Int]
}

struct InputView: View {
    @EnvironmentObject var store: SolverStore
    @State private var facelets: [Int] = CubeState.emptyFacelets
    @State private var selectedColor = 0
    @State private var errorMessage: String?
    @State private var solving = false
    @State private var result: SolveResult?
    @State private var showScrambleInput = false
    @State private var scrambleText = ""
    @State private var showHelp = false
    @State private var mode3D = false
    @State private var focusFace = 2
    @StateObject private var scene3D = CubeSceneController()

    /// Thứ tự tự xoay khi nhập trên 3D: Trước, Phải, Sau, Trái, Trên, Dưới
    private static let faceOrder = [2, 1, 5, 4, 0, 3]

    var body: some View {
        Group {
            if mode3D {
                // Không bọc trong ScrollView để thao tác vuốt xoay khối không bị cuộn trang
                VStack(spacing: 12) { content }
                    .padding(.vertical)
            } else {
                ScrollView {
                    VStack(spacing: 16) { content }
                        .padding(.vertical)
                }
            }
        }
        .navigationTitle("Giải Rubik")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { showHelp = true } label: { Image(systemName: "questionmark.circle") }
            }
        }
        .sheet(item: $result) { r in
            SolutionView(startFacelets: r.facelets, moves: r.moves)
        }
        .sheet(isPresented: $showHelp) { HelpView() }
        .sheet(isPresented: $showScrambleInput) {
            ScrambleInputView(text: $scrambleText) { applyScramble() }
        }
    }

    @ViewBuilder private var content: some View {
        guide
        Picker("Chế độ nhập", selection: $mode3D) {
            Text("Lưới 2D").tag(false)
            Text("Khối 3D").tag(true)
        }
        .pickerStyle(.segmented)
        .padding(.horizontal)
        if mode3D {
            cube3D
        } else {
            CubeNetView(facelets: $facelets, selectedColor: selectedColor)
                .padding(.horizontal, 8)
        }
        palette
        if let msg = errorMessage {
            Text(msg)
                .font(.callout)
                .foregroundColor(.red)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
        actionButtons
        solveButton
    }

    // MARK: - Nhập trên khối 3D

    private var cube3D: some View {
        VStack(spacing: 8) {
            CubeSceneView(controller: scene3D, facelets: facelets, onTapFacelet: tap3D)
                .frame(minHeight: 200, maxHeight: .infinity)
                .onAppear {
                    focusFace = firstIncompleteFace(after: nil) ?? 2
                    scene3D.showFace(focusFace, animated: false)
                }
            faceChips
        }
    }

    /// Hàng nút chọn nhanh mặt cần xem
    private var faceChips: some View {
        HStack(spacing: 8) {
            ForEach(Self.faceOrder, id: \.self) { f in
                Button {
                    focusFace = f
                    scene3D.showFace(f)
                } label: {
                    HStack(spacing: 3) {
                        Circle().fill(CubeColors.swiftUI(f)).frame(width: 10, height: 10)
                            .overlay(Circle().stroke(Color.black.opacity(0.3), lineWidth: 0.5))
                        Text(Face(rawValue: f)!.letter).font(.caption.bold())
                        if isFaceComplete(f) {
                            Image(systemName: "checkmark").font(.caption2)
                        }
                    }
                    .padding(.horizontal, 7)
                    .padding(.vertical, 5)
                    .background(
                        Capsule().fill(focusFace == f ? Color.accentColor.opacity(0.25) : Color.secondary.opacity(0.12))
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func tap3D(_ i: Int) {
        let face = i / 9
        guard i % 9 != 4 else { return } // ô tâm cố định
        let wasComplete = isFaceComplete(face)
        facelets[i] = selectedColor
        errorMessage = nil
        focusFace = face
        // Vừa tô xong mặt này → tự xoay sang mặt kế tiếp chưa tô xong
        if !wasComplete && isFaceComplete(face) {
            if let next = firstIncompleteFace(after: face) {
                focusFace = next
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { scene3D.showFace(next) }
            } else {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { scene3D.showOverview() }
            }
        }
    }

    private func isFaceComplete(_ face: Int) -> Bool {
        (0..<9).allSatisfy { facelets[face * 9 + $0] >= 0 }
    }

    /// Mặt chưa tô xong đầu tiên theo thứ tự xoay, bắt đầu sau mặt `face`
    private func firstIncompleteFace(after face: Int?) -> Int? {
        let order = Self.faceOrder
        let start = face.flatMap { order.firstIndex(of: $0) }.map { $0 + 1 } ?? 0
        for k in 0..<order.count {
            let f = order[(start + k) % order.count]
            if !isFaceComplete(f) { return f }
        }
        return nil
    }

    private var guide: some View {
        VStack(spacing: 4) {
            Text("Cầm khối: tâm **Trắng** ở trên, tâm **Xanh lá** hướng về bạn.")
            Text(mode3D
                 ? "Chọn màu rồi chạm vào ô trên khối 3D. Tô xong một mặt, khối tự xoay sang mặt tiếp theo. Vuốt để xoay tự do."
                 : "Chọn màu bên dưới rồi chạm vào các ô để tô.")
                .foregroundColor(.secondary)
        }
        .font(.footnote)
        .multilineTextAlignment(.center)
        .padding(.horizontal)
    }

    private var palette: some View {
        HStack(spacing: 10) {
            ForEach(0..<6, id: \.self) { c in
                let count = facelets.filter { $0 == c }.count
                Button {
                    selectedColor = c
                } label: {
                    VStack(spacing: 4) {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(CubeColors.swiftUI(c))
                            .frame(width: 42, height: 42)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(selectedColor == c ? Color.accentColor : Color.black.opacity(0.25),
                                            lineWidth: selectedColor == c ? 4 : 1)
                            )
                        Text("\(count)/9")
                            .font(.caption2.monospacedDigit())
                            .foregroundColor(count == 9 ? Color.secondary : (count > 9 ? Color.red : Color.primary))
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var actionButtons: some View {
        HStack(spacing: 10) {
            Button {
                facelets = CubeState.facelets(from: CubieCube.random())
                errorMessage = nil
            } label: { Label("Ngẫu nhiên", systemImage: "shuffle") }

            Button {
                scrambleText = ""
                showScrambleInput = true
            } label: { Label("Công thức", systemImage: "text.cursor") }

            Menu {
                Button("Xoá hết màu") { facelets = CubeState.emptyFacelets; errorMessage = nil }
                Button("Đặt về khối đã giải") { facelets = CubeState.solvedFacelets; errorMessage = nil }
            } label: { Label("Đặt lại", systemImage: "arrow.counterclockwise") }
        }
        .buttonStyle(.bordered)
        .font(.subheadline)
    }

    private var solveButton: some View {
        Button(action: solve) {
            HStack {
                if solving || !store.ready {
                    ProgressView().tint(.white)
                }
                Text(!store.ready ? "Đang chuẩn bị bộ giải…" : (solving ? "Đang giải…" : "Giải"))
                    .fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .disabled(!store.ready || solving)
        .padding(.horizontal)
    }

    private func applyScramble() {
        do {
            let moves = try MoveNotation.parse(scrambleText)
            var c = CubieCube()
            c.apply(moves: moves)
            facelets = CubeState.facelets(from: c)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func solve() {
        errorMessage = nil
        let input = facelets
        let cube: CubieCube
        do {
            cube = try CubeState.cubie(from: input)
        } catch {
            errorMessage = error.localizedDescription
            return
        }
        if cube.isSolved {
            errorMessage = "Khối này đã được giải rồi 🎉"
            return
        }
        solving = true
        DispatchQueue.global(qos: .userInitiated).async {
            let moves = TwoPhaseSolver.shared.solve(cube, timeLimit: 1.0)
            var check = cube
            if let m = moves { check.apply(moves: m) }
            DispatchQueue.main.async {
                solving = false
                if let m = moves, check.isSolved {
                    result = SolveResult(facelets: input, moves: m)
                } else {
                    errorMessage = "Không tìm được lời giải. Hãy kiểm tra lại màu đã nhập."
                }
            }
        }
    }
}

// MARK: - Lưới 6 mặt

struct CubeNetView: View {
    @Binding var facelets: [Int]
    let selectedColor: Int

    // Vị trí (cột, hàng) của mỗi mặt trong lưới chữ thập 4x3
    private struct Slot: Identifiable {
        let face: Int
        let col: Int
        let row: Int
        var id: Int { face }
    }

    private let layout: [Slot] = [
        Slot(face: 0, col: 1, row: 0), Slot(face: 4, col: 0, row: 1), Slot(face: 2, col: 1, row: 1),
        Slot(face: 1, col: 2, row: 1), Slot(face: 5, col: 3, row: 1), Slot(face: 3, col: 1, row: 2),
    ]

    var body: some View {
        GeometryReader { geo in
            let faceSize = geo.size.width / 4
            ZStack(alignment: .topLeading) {
                ForEach(layout) { item in
                    faceView(item.face, size: faceSize)
                        .offset(x: CGFloat(item.col) * faceSize, y: CGFloat(item.row) * faceSize)
                }
            }
        }
        .aspectRatio(4.0 / 3.0, contentMode: .fit)
    }

    private func faceView(_ face: Int, size: CGFloat) -> some View {
        let cell = (size - 6) / 3
        return VStack(spacing: 1) {
            ForEach(0..<3, id: \.self) { r in
                HStack(spacing: 1) {
                    ForEach(0..<3, id: \.self) { c in
                        let i = face * 9 + r * 3 + c
                        let isCenter = r == 1 && c == 1
                        RoundedRectangle(cornerRadius: cell * 0.15)
                            .fill(CubeColors.swiftUI(facelets[i]))
                            .frame(width: cell, height: cell)
                            .overlay(
                                Group {
                                    if isCenter {
                                        Text(Face(rawValue: face)!.letter)
                                            .font(.system(size: cell * 0.4, weight: .bold))
                                            .foregroundColor(face == 0 || face == 3 ? Color.black.opacity(0.6) : Color.white.opacity(0.9))
                                    }
                                }
                            )
                            .onTapGesture {
                                if !isCenter { facelets[i] = selectedColor }
                            }
                    }
                }
            }
        }
        .padding(2)
        .background(Color.black.opacity(0.85))
        .cornerRadius(4)
        .frame(width: size, height: size)
    }
}

// MARK: - Nhập công thức

struct ScrambleInputView: View {
    @Binding var text: String
    let onApply: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            Form {
                Section {
                    TextField("VD: R U R' U' F2", text: $text)
                        .autocapitalization(.allCharacters)
                        .disableAutocorrection(true)
                        .font(.body.monospaced())
                } footer: {
                    Text("Dùng các ký hiệu U D L R F B, thêm ' (ngược chiều) hoặc 2 (180°). Khối sẽ được xáo trộn từ trạng thái đã giải theo công thức này.")
                }
            }
            .navigationTitle("Công thức xáo trộn")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Huỷ") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Áp dụng") {
                        onApply()
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - Hướng dẫn

struct HelpView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            List {
                Section("Cách cầm khối") {
                    Text("Luôn giữ tâm Trắng ở trên và tâm Xanh lá ở mặt trước (hướng về bạn).")
                }
                Section("Cách nhìn từng mặt trên lưới") {
                    Text("F (Trước, xanh lá): nhìn thẳng vào mặt trước.")
                    Text("R (Phải, đỏ), B (Sau, xanh dương), L (Trái, cam): xoay cả khối quanh trục đứng (Trắng vẫn ở trên) rồi nhìn thẳng vào mặt đó.")
                    Text("U (Trên, trắng): nghiêng khối để nhìn từ trên xuống, mặt Xanh lá ở phía dưới tầm nhìn.")
                    Text("D (Dưới, vàng): nghiêng khối để nhìn từ dưới lên, mặt Xanh lá ở phía trên tầm nhìn.")
                }
                Section("Ký hiệu nước đi") {
                    Text("U, D, L, R, F, B: xoay mặt Trên, Dưới, Trái, Phải, Trước, Sau 90° theo chiều kim đồng hồ (khi nhìn thẳng vào mặt đó).")
                    Text("Thêm ' (VD: R'): xoay ngược chiều kim đồng hồ.")
                    Text("Thêm 2 (VD: U2): xoay 180°.")
                }
                Section("Mẹo") {
                    Text("Chế độ Khối 3D: chạm vào ô trên khối để tô màu đang chọn. Tô đủ 9 ô một mặt thì khối tự xoay sang mặt kế tiếp (Trước → Phải → Sau → Trái → Trên → Dưới). Có thể bấm F R B L U D để nhảy tới mặt bất kỳ.")
                    Text("Ở màn hình lời giải, kéo trên khối 3D để xoay góc nhìn. Luôn giữ khối thật đúng hướng như lúc nhập màu khi làm theo.")
                }
            }
            .navigationTitle("Hướng dẫn")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Xong") { dismiss() }
                }
            }
        }
    }
}
