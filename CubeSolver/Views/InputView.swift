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
    /// Ô đang chọn để nhập màu; nil khi đã tô hết
    @State private var cursor: Int? = 2 * 9
    @State private var errorMessage: String?
    @State private var solving = false
    @State private var result: SolveResult?
    @State private var showScrambleInput = false
    @State private var scrambleText = ""
    @State private var showHelp = false
    @State private var mode3D = false
    @State private var focusFace = 2
    @StateObject private var scene3D = CubeSceneController()

    /// Thứ tự nhập các mặt: Trước, Phải, Sau, Trái, Trên, Dưới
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
            CubeNetView(facelets: facelets, cursor: cursor, onTap: selectCell)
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

    // MARK: - Khối 3D

    private var cube3D: some View {
        VStack(spacing: 8) {
            CubeSceneView(controller: scene3D, facelets: facelets, onTapFacelet: selectCell, activeFacelet: cursor)
                .frame(minHeight: 200, maxHeight: .infinity)
                .onAppear {
                    if let c = cursor { focusFace = c / 9 }
                    scene3D.showFace(focusFace, animated: false)
                }
            faceChips
        }
    }

    /// Hàng nút chọn nhanh mặt cần nhập
    private var faceChips: some View {
        HStack(spacing: 8) {
            ForEach(Self.faceOrder, id: \.self) { f in
                Button { jump(to: f) } label: { faceChip(f) }
                    .buttonStyle(.plain)
            }
        }
    }

    private func faceChip(_ f: Int) -> some View {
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

    // MARK: - Chọn ô và tô màu

    /// Chạm vào một ô (2D hoặc 3D) → chọn ô đó để nhập màu
    private func selectCell(_ i: Int) {
        guard i % 9 != 4 else { return } // ô tâm cố định
        cursor = i
        focusFace = i / 9
        errorMessage = nil
    }

    private func jump(to f: Int) {
        focusFace = f
        cursor = firstEmptyCell(on: f) ?? f * 9
        if mode3D { scene3D.showFace(f) }
    }

    /// Bấm một màu trên bảng màu → tô vào ô đang chọn rồi chuyển sang ô kế tiếp
    private func pick(_ color: Int) {
        guard let i = cursor else { return }
        guard ColorAdvisor.allowedColors(at: i, in: facelets).contains(color) else {
            errorMessage = "Ô này không thể là màu \(Face(rawValue: color)!.colorName). Kiểm tra lại khối thật nhé."
            return
        }
        facelets[i] = color
        errorMessage = nil
        advance(from: i)
    }

    /// Chuyển tới ô trống tiếp theo; tô xong một mặt thì xoay khối sang mặt kế tiếp
    private func advance(from i: Int) {
        let face = i / 9
        let pos = i % 9
        for k in 1..<9 {
            let p = (pos + k) % 9
            if p != 4 && facelets[face * 9 + p] < 0 {
                cursor = face * 9 + p
                return
            }
        }
        if let next = firstIncompleteFace(after: face), let cell = firstEmptyCell(on: next) {
            cursor = cell
            focusFace = next
            if mode3D {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { scene3D.showFace(next) }
            }
        } else {
            cursor = nil
            if mode3D {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { scene3D.showOverview() }
            }
        }
    }

    private func isFaceComplete(_ face: Int) -> Bool {
        (0..<9).allSatisfy { facelets[face * 9 + $0] >= 0 }
    }

    private func firstEmptyCell(on face: Int) -> Int? {
        (0..<9).map { face * 9 + $0 }.first { facelets[$0] < 0 }
    }

    /// Mặt chưa tô xong đầu tiên theo thứ tự nhập, bắt đầu sau mặt `face`
    private func firstIncompleteFace(after face: Int?) -> Int? {
        let order = Self.faceOrder
        let start = face.flatMap { order.firstIndex(of: $0) }.map { $0 + 1 } ?? 0
        for k in 0..<order.count {
            let f = order[(start + k) % order.count]
            if !isFaceComplete(f) { return f }
        }
        return nil
    }

    /// Thay toàn bộ màu và đặt lại ô đang chọn
    private func setFacelets(_ f: [Int]) {
        facelets = f
        errorMessage = nil
        if let face = firstIncompleteFace(after: nil) {
            cursor = firstEmptyCell(on: face)
            focusFace = face
            if mode3D { scene3D.showFace(face) }
        } else {
            cursor = nil
            if mode3D { scene3D.showOverview() }
        }
    }

    private var guide: some View {
        VStack(spacing: 4) {
            Text("Cầm khối: tâm **Trắng** ở trên, tâm **Xanh lá** hướng về bạn.")
            Text(mode3D
                 ? "Ô đang nhấp nháy là ô cần nhập: bấm màu tương ứng bên dưới. Tô xong một mặt, khối tự xoay sang mặt tiếp theo. Chạm ô khác để sửa, vuốt để xoay tự do."
                 : "Ô có viền sáng là ô cần nhập: bấm màu tương ứng bên dưới. Chạm ô khác để sửa.")
                .foregroundColor(.secondary)
        }
        .font(.footnote)
        .multilineTextAlignment(.center)
        .padding(.horizontal)
    }

    // MARK: - Bảng màu có gợi ý

    private var palette: some View {
        let allowed: Set<Int> = cursor.map { ColorAdvisor.allowedColors(at: $0, in: facelets) } ?? []
        return VStack(spacing: 6) {
            Text(cursorLabel(allowed))
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            HStack(spacing: 10) {
                ForEach(0..<6, id: \.self) { c in
                    paletteButton(c, allowed: allowed)
                }
            }
        }
    }

    private func paletteButton(_ c: Int, allowed: Set<Int>) -> some View {
        let count = facelets.filter { $0 == c }.count
        let ok = allowed.contains(c)
        let onlyChoice = ok && allowed.count == 1
        let current = cursor.map { facelets[$0] == c } ?? false
        let marked = onlyChoice || current
        let borderColor: Color = marked ? Color.accentColor : Color.black.opacity(0.25)
        let borderWidth: CGFloat = marked ? 4 : 1
        let crossOpacity: Double = ok || cursor == nil ? 0 : 1
        let labelColor: Color = onlyChoice ? Color.accentColor : (count >= 9 ? Color.secondary : Color.primary)
        return Button { pick(c) } label: {
            VStack(spacing: 4) {
                RoundedRectangle(cornerRadius: 8)
                    .fill(CubeColors.swiftUI(c))
                    .frame(width: 42, height: 42)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(borderColor, lineWidth: borderWidth))
                    .overlay(
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(Color.black.opacity(0.55))
                            .opacity(crossOpacity)
                    )
                    .opacity(ok ? 1 : 0.3)
                Text(onlyChoice ? "Gợi ý" : "\(count)/9")
                    .font(.caption2.monospacedDigit())
                    .fontWeight(onlyChoice ? .bold : .regular)
                    .foregroundColor(labelColor)
            }
        }
        .buttonStyle(.plain)
        .disabled(!ok)
    }

    private func cursorLabel(_ allowed: Set<Int>) -> String {
        guard let i = cursor else {
            return "Đã nhập đủ 54 ô. Chạm vào một ô nếu muốn sửa."
        }
        let face = Face(rawValue: i / 9)!
        let row = (i % 9) / 3 + 1
        let col = i % 3 + 1
        var s = "Ô đang chọn: mặt \(face.vietnameseName) (\(face.letter)), hàng \(row), cột \(col)"
        if allowed.count == 1, let c = allowed.first {
            s += " — chỉ có thể là \(Face(rawValue: c)!.colorName)"
        } else if allowed.isEmpty {
            s += " — các ô đã tô đang mâu thuẫn, hãy kiểm tra lại"
        }
        return s
    }

    private var actionButtons: some View {
        HStack(spacing: 10) {
            Button {
                setFacelets(CubeState.facelets(from: CubieCube.random()))
            } label: { Label("Ngẫu nhiên", systemImage: "shuffle") }

            Button {
                scrambleText = ""
                showScrambleInput = true
            } label: { Label("Công thức", systemImage: "text.cursor") }

            Menu {
                Button("Xoá hết màu") { setFacelets(CubeState.emptyFacelets) }
                Button("Đặt về khối đã giải") { setFacelets(CubeState.solvedFacelets) }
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
            setFacelets(CubeState.facelets(from: c))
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
    let facelets: [Int]
    let cursor: Int?
    let onTap: (Int) -> Void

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
                        cellView(face * 9 + r * 3 + c, size: cell)
                    }
                }
            }
        }
        .padding(2)
        .background(Color.black.opacity(0.85))
        .cornerRadius(4)
        .frame(width: size, height: size)
    }

    private func cellView(_ i: Int, size cell: CGFloat) -> some View {
        let face = i / 9
        let isCenter = i % 9 == 4
        let strokeWidth: CGFloat = i == cursor ? 3 : 0
        let corner: CGFloat = cell * 0.15
        let letterColor: Color = face == 0 || face == 3 ? Color.black.opacity(0.6) : Color.white.opacity(0.9)
        return RoundedRectangle(cornerRadius: corner)
            .fill(CubeColors.swiftUI(facelets[i]))
            .frame(width: cell, height: cell)
            .overlay(RoundedRectangle(cornerRadius: corner).stroke(Color.accentColor, lineWidth: strokeWidth))
            .overlay(
                Text(isCenter ? Face(rawValue: face)!.letter : "")
                    .font(.system(size: cell * 0.4, weight: .bold))
                    .foregroundColor(letterColor)
            )
            .onTapGesture { onTap(i) }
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
                    Text("Nhập màu: ô đang chọn được làm nổi bật, bấm màu tương ứng trên bảng màu để tô, app tự chuyển sang ô kế tiếp. Tô đủ 9 ô một mặt thì chuyển sang mặt kế tiếp (Trước → Phải → Sau → Trái → Trên → Dưới); ở chế độ Khối 3D, khối tự xoay theo. Chạm vào ô bất kỳ để sửa, hoặc bấm F R B L U D để nhảy tới mặt đó.")
                    Text("Gợi ý màu: app chỉ cho bấm những màu hợp lệ với các ô đã tô (màu không hợp lệ bị làm mờ và gạch chéo). Nếu ô chỉ có thể là một màu, màu đó được đánh dấu \"Gợi ý\".")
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
