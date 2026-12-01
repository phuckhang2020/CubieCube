// Chuyển đổi giữa 54 ô màu (facelet) và mô hình cubie, kèm kiểm tra hợp lệ.
//
// Thứ tự facelet: U1..U9, R1..R9, F1..F9, D1..D9, L1..L9, B1..B9 (chuẩn Kociemba)
// Mỗi ô lưu chỉ số mặt 0...5 (U R F D L B), -1 = chưa tô.
// Vì tâm cố định nên màu = mặt: U trắng, R đỏ, F xanh lá, D vàng, L cam, B xanh dương.

import Foundation

enum Face: Int, CaseIterable {
    case U = 0, R, F, D, L, B

    var letter: String { ["U", "R", "F", "D", "L", "B"][rawValue] }
    var vietnameseName: String { ["Trên", "Phải", "Trước", "Dưới", "Trái", "Sau"][rawValue] }
    var colorName: String { ["Trắng", "Đỏ", "Xanh lá", "Vàng", "Cam", "Xanh dương"][rawValue] }
}

enum CubeInputError: LocalizedError {
    case message(String)
    var errorDescription: String? {
        switch self { case .message(let s): return s }
    }
}

enum FaceletMap {
    static func idx(_ face: Int, _ n: Int) -> Int { face * 9 + n - 1 }

    static let cornerFacelet: [[Int]] = [
        [idx(0, 9), idx(1, 1), idx(2, 3)], [idx(0, 7), idx(2, 1), idx(4, 3)],
        [idx(0, 1), idx(4, 1), idx(5, 3)], [idx(0, 3), idx(5, 1), idx(1, 3)],
        [idx(3, 3), idx(2, 9), idx(1, 7)], [idx(3, 1), idx(4, 9), idx(2, 7)],
        [idx(3, 7), idx(5, 9), idx(4, 7)], [idx(3, 9), idx(1, 9), idx(5, 7)],
    ]

    static let edgeFacelet: [[Int]] = [
        [idx(0, 6), idx(1, 2)], [idx(0, 8), idx(2, 2)], [idx(0, 4), idx(4, 2)], [idx(0, 2), idx(5, 2)],
        [idx(3, 6), idx(1, 8)], [idx(3, 2), idx(2, 8)], [idx(3, 4), idx(4, 8)], [idx(3, 8), idx(5, 8)],
        [idx(2, 6), idx(1, 4)], [idx(2, 4), idx(4, 6)], [idx(5, 6), idx(4, 4)], [idx(5, 4), idx(1, 6)],
    ]

    static let cornerColor: [[Int]] = [
        [0, 1, 2], [0, 2, 4], [0, 4, 5], [0, 5, 1],
        [3, 2, 1], [3, 4, 2], [3, 5, 4], [3, 1, 5],
    ]

    static let edgeColor: [[Int]] = [
        [0, 1], [0, 2], [0, 4], [0, 5], [3, 1], [3, 2],
        [3, 4], [3, 5], [2, 1], [2, 4], [5, 4], [5, 1],
    ]

    static let cornerNames = ["Trắng-Đỏ-Xanh lá", "Trắng-Xanh lá-Cam", "Trắng-Cam-Xanh dương", "Trắng-Xanh dương-Đỏ",
                              "Vàng-Xanh lá-Đỏ", "Vàng-Cam-Xanh lá", "Vàng-Xanh dương-Cam", "Vàng-Đỏ-Xanh dương"]
    static let edgeNames = ["Trắng-Đỏ", "Trắng-Xanh lá", "Trắng-Cam", "Trắng-Xanh dương",
                            "Vàng-Đỏ", "Vàng-Xanh lá", "Vàng-Cam", "Vàng-Xanh dương",
                            "Xanh lá-Đỏ", "Xanh lá-Cam", "Xanh dương-Cam", "Xanh dương-Đỏ"]
}

enum CubeState {
    static var solvedFacelets: [Int] { (0..<54).map { $0 / 9 } }

    /// Facelet trống: chỉ có 6 ô tâm
    static var emptyFacelets: [Int] { (0..<54).map { $0 % 9 == 4 ? $0 / 9 : -1 } }

    static func facelets(from c: CubieCube) -> [Int] {
        var f = solvedFacelets
        for i in 0..<8 {
            let corner = c.cp[i]
            let ori = c.co[i]
            for n in 0..<3 {
                f[FaceletMap.cornerFacelet[i][(n + ori) % 3]] = FaceletMap.cornerColor[corner][n]
            }
        }
        for i in 0..<12 {
            let edge = c.ep[i]
            let ori = c.eo[i]
            for n in 0..<2 {
                f[FaceletMap.edgeFacelet[i][(n + ori) % 2]] = FaceletMap.edgeColor[edge][n]
            }
        }
        return f
    }

    /// Kiểm tra và chuyển 54 ô màu thành CubieCube.
    static func cubie(from f: [Int]) throws -> CubieCube {
        guard f.count == 54 else { throw CubeInputError.message("Dữ liệu không đủ 54 ô.") }

        let empty = f.filter { $0 < 0 }.count
        if empty > 0 {
            throw CubeInputError.message("Còn \(empty) ô chưa tô màu.")
        }
        for face in Face.allCases {
            let count = f.filter { $0 == face.rawValue }.count
            if count != 9 {
                throw CubeInputError.message("Màu \(face.colorName) đang có \(count) ô (phải đúng 9).")
            }
        }
        for face in 0..<6 where f[face * 9 + 4] != face {
            throw CubeInputError.message("Ô tâm không đúng.")
        }

        var c = CubieCube()
        var cornerSeen = [Bool](repeating: false, count: 8)
        for i in 0..<8 {
            var ori = 0
            while ori < 3 {
                let col = f[FaceletMap.cornerFacelet[i][ori]]
                if col == Face.U.rawValue || col == Face.D.rawValue { break }
                ori += 1
            }
            if ori == 3 {
                throw CubeInputError.message("Có một mảnh góc không có màu Trắng hoặc Vàng – kiểm tra lại các góc.")
            }
            let col1 = f[FaceletMap.cornerFacelet[i][(ori + 1) % 3]]
            let col2 = f[FaceletMap.cornerFacelet[i][(ori + 2) % 3]]
            var found = -1
            for j in 0..<8 where col1 == FaceletMap.cornerColor[j][1] && col2 == FaceletMap.cornerColor[j][2] {
                found = j
            }
            if found < 0 {
                throw CubeInputError.message("Có một mảnh góc với tổ hợp màu không tồn tại – kiểm tra lại các góc.")
            }
            if cornerSeen[found] {
                throw CubeInputError.message("Góc \(FaceletMap.cornerNames[found]) xuất hiện hai lần.")
            }
            cornerSeen[found] = true
            c.cp[i] = found
            c.co[i] = ori % 3
        }

        var edgeSeen = [Bool](repeating: false, count: 12)
        for i in 0..<12 {
            let a = f[FaceletMap.edgeFacelet[i][0]]
            let b = f[FaceletMap.edgeFacelet[i][1]]
            var found = -1
            var ori = 0
            for j in 0..<12 {
                if a == FaceletMap.edgeColor[j][0] && b == FaceletMap.edgeColor[j][1] {
                    found = j; ori = 0; break
                }
                if a == FaceletMap.edgeColor[j][1] && b == FaceletMap.edgeColor[j][0] {
                    found = j; ori = 1; break
                }
            }
            if found < 0 {
                throw CubeInputError.message("Có một mảnh cạnh với tổ hợp màu không tồn tại – kiểm tra lại các cạnh.")
            }
            if edgeSeen[found] {
                throw CubeInputError.message("Cạnh \(FaceletMap.edgeNames[found]) xuất hiện hai lần.")
            }
            edgeSeen[found] = true
            c.ep[i] = found
            c.eo[i] = ori
        }

        if c.co.reduce(0, +) % 3 != 0 {
            throw CubeInputError.message("Có một mảnh góc bị xoay sai hướng (khối không thể giải được). Kiểm tra lại màu các góc.")
        }
        if c.eo.reduce(0, +) % 2 != 0 {
            throw CubeInputError.message("Có một mảnh cạnh bị lật ngược (khối không thể giải được). Kiểm tra lại màu các cạnh.")
        }
        if c.cornerParity != c.edgeParity {
            throw CubeInputError.message("Có hai mảnh bị đổi chỗ cho nhau (khối không thể giải được). Kiểm tra lại.")
        }
        return c
    }
}

// MARK: - Ký hiệu nước đi

enum MoveNotation {
    static let names: [String] = {
        var r: [String] = []
        for face in Face.allCases {
            for p in ["", "2", "'"] { r.append(face.letter + p) }
        }
        return r
    }()

    static func name(_ m: Int) -> String { names[m] }

    static func inverse(_ m: Int) -> Int { (m / 3) * 3 + (2 - m % 3) }

    static func describe(_ m: Int) -> String {
        let face = Face(rawValue: m / 3)!
        switch m % 3 {
        case 0: return "Xoay mặt \(face.vietnameseName) 90° theo chiều kim đồng hồ"
        case 1: return "Xoay mặt \(face.vietnameseName) 180°"
        default: return "Xoay mặt \(face.vietnameseName) 90° ngược chiều kim đồng hồ"
        }
    }

    /// Phân tích chuỗi như "R U R' U2" thành các nước đi
    static func parse(_ text: String) throws -> [Int] {
        let cleaned = text
            .replacingOccurrences(of: "’", with: "'")
            .replacingOccurrences(of: "′", with: "'")
        var result: [Int] = []
        for token in cleaned.split(whereSeparator: { $0 == " " || $0 == "\n" || $0 == "," }) {
            let s = String(token)
            guard let first = s.first,
                  let faceIndex = ["U", "R", "F", "D", "L", "B"].firstIndex(of: String(first)) else {
                throw CubeInputError.message("Nước đi không hợp lệ: \(s)")
            }
            let rest = s.dropFirst()
            let power: Int
            switch rest {
            case "": power = 0
            case "2", "2'": power = 1
            case "'": power = 2
            default: throw CubeInputError.message("Nước đi không hợp lệ: \(s)")
            }
            result.append(faceIndex * 3 + power)
        }
        return result
    }
}

// MARK: - Gợi ý màu hợp lệ khi nhập

/// Xác định những màu có thể đặt vào một ô mà không mâu thuẫn với các ô đã tô:
/// không quá 9 ô mỗi màu, mỗi mảnh góc/cạnh phải là mảnh có thật (đúng thứ tự màu),
/// không mảnh nào xuất hiện hai lần, và tổng hướng xoay góc/lật cạnh phải hợp lệ.
enum ColorAdvisor {
    private struct Cand { let piece: Int; let ori: Int }

    private struct GroupResult {
        let ok: Bool
        /// Mảnh tại từng vị trí, chỉ có khi mọi vị trí đã xác định
        let perm: [Int]?
    }

    /// Các màu được phép đặt vào ô `index`
    static func allowedColors(at index: Int, in f: [Int]) -> Set<Int> {
        guard index >= 0, index < f.count else { return [] }
        if index % 9 == 4 { return [f[index]] }
        var base = f
        base[index] = -1
        // Nếu bản thân phần còn lại đã mâu thuẫn thì chỉ kiểm tra cục bộ để không khoá hết màu
        let strict = isConsistent(base)
        var result = Set<Int>()
        for c in 0..<6 {
            var t = base
            t[index] = c
            let ok = strict ? isConsistent(t) : locallyConsistent(t, index: index)
            if ok { result.insert(c) }
        }
        return result
    }

    static func isConsistent(_ f: [Int]) -> Bool {
        var counts = [Int](repeating: 0, count: 6)
        for c in f where c >= 0 && c < 6 { counts[c] += 1 }
        if counts.contains(where: { $0 > 9 }) { return false }

        let corners = analyze(f, slots: FaceletMap.cornerFacelet, colors: FaceletMap.cornerColor, mod: 3)
        if !corners.ok { return false }
        let edges = analyze(f, slots: FaceletMap.edgeFacelet, colors: FaceletMap.edgeColor, mod: 2)
        if !edges.ok { return false }
        if let cp = corners.perm, let ep = edges.perm {
            var c = CubieCube()
            c.cp = cp
            c.ep = ep
            if c.cornerParity != c.edgeParity { return false }
        }
        return true
    }

    private static func locallyConsistent(_ f: [Int], index: Int) -> Bool {
        let c = f[index]
        if f.filter({ $0 == c }).count > 9 { return false }
        if let s = FaceletMap.cornerFacelet.first(where: { $0.contains(index) }) {
            return !candidates(f, stickers: s, colors: FaceletMap.cornerColor, mod: 3).isEmpty
        }
        if let s = FaceletMap.edgeFacelet.first(where: { $0.contains(index) }) {
            return !candidates(f, stickers: s, colors: FaceletMap.edgeColor, mod: 2).isEmpty
        }
        return true
    }

    /// Các (mảnh, hướng) khớp với màu đã tô tại một vị trí.
    /// Quy ước hướng giống CubeState: ô thứ p mang màu colors[piece][(p - ori) mod n].
    private static func candidates(_ f: [Int], stickers: [Int], colors: [[Int]], mod: Int) -> [Cand] {
        var out: [Cand] = []
        for j in 0..<colors.count {
            for o in 0..<mod {
                var match = true
                for p in 0..<mod {
                    let v = f[stickers[p]]
                    if v >= 0 && v != colors[j][(p - o + mod) % mod] { match = false; break }
                }
                if match { out.append(Cand(piece: j, ori: o)) }
            }
        }
        return out
    }

    private static func analyze(_ f: [Int], slots: [[Int]], colors: [[Int]], mod: Int) -> GroupResult {
        let n = slots.count
        var cands: [[Cand]] = []
        for s in slots {
            let c = candidates(f, stickers: s, colors: colors, mod: mod)
            if c.isEmpty { return GroupResult(ok: false, perm: nil) }
            cands.append(c)
        }

        // Mỗi vị trí phải nhận một mảnh khác nhau → cần có ghép cặp hoàn hảo
        let adj: [[Int]] = cands.map { Array(Set($0.map { $0.piece })) }
        if !hasPerfectMatching(adj, size: n) { return GroupResult(ok: false, perm: nil) }

        // Tổng hướng xoay/lật phải chia hết cho mod
        let determined = (0..<n).filter { cands[$0].count == 1 }
        var oriSum = 0
        for s in determined { oriSum += cands[s][0].ori }
        if determined.count == n {
            if oriSum % mod != 0 { return GroupResult(ok: false, perm: nil) }
            return GroupResult(ok: true, perm: cands.map { $0[0].piece })
        }
        if determined.count == n - 1, let last = (0..<n).first(where: { cands[$0].count != 1 }) {
            let used = Set(determined.map { cands[$0][0].piece })
            let ok = cands[last].contains { !used.contains($0.piece) && (oriSum + $0.ori) % mod == 0 }
            if !ok { return GroupResult(ok: false, perm: nil) }
        }
        return GroupResult(ok: true, perm: nil)
    }

    /// Thuật toán Kuhn tìm ghép cặp vị trí → mảnh
    private static func hasPerfectMatching(_ adj: [[Int]], size: Int) -> Bool {
        var matchOfPiece = [Int](repeating: -1, count: size)
        func tryAssign(_ slot: Int, _ seen: inout [Bool]) -> Bool {
            for p in adj[slot] where !seen[p] {
                seen[p] = true
                if matchOfPiece[p] < 0 || tryAssign(matchOfPiece[p], &seen) {
                    matchOfPiece[p] = slot
                    return true
                }
            }
            return false
        }
        for s in 0..<size {
            var seen = [Bool](repeating: false, count: size)
            if !tryAssign(s, &seen) { return false }
        }
        return true
    }
}
