// Bộ giải hai pha Kociemba.
// Bảng tra được tính một lần khi mở app (khoảng 1–2 giây trên iPhone).

import Foundation

final class TwoPhaseSolver {
    static let shared = TwoPhaseSolver()

    static let nTwist = 2187
    static let nFlip = 2048
    static let nSlice1 = 495
    static let nSlice2 = 24
    static let nFRtoBR = 11880
    static let nURFtoDLF = 20160
    static let nURtoDF = 20160
    static let nURtoUL = 1320
    static let nUBtoDF = 1320
    static let nMerge = 336

    static let parityMove: [[Int]] = [
        [1, 0, 1, 1, 0, 1, 1, 0, 1, 1, 0, 1, 1, 0, 1, 1, 0, 1],
        [0, 1, 0, 0, 1, 0, 0, 1, 0, 0, 1, 0, 0, 1, 0, 0, 1, 0],
    ]

    /// Các nước đi của pha 2: U*, D* và xoay 180° các mặt còn lại
    static let isPhase2Move: [Bool] = (0..<18).map { (m: Int) -> Bool in
        let face = m / 3
        let power = m % 3
        return face == 0 || face == 3 || power == 1
    }

    // Bảng di chuyển: index * 18 + move
    let twistMove: [Int32]
    let flipMove: [Int32]
    let FRtoBRMove: [Int32]
    let URFtoDLFMove: [Int32]
    let URtoDFMove: [Int32]
    let URtoULMove: [Int32]
    let UBtoDFMove: [Int32]
    let mergeURtoDF: [Int32]

    // Bảng cắt tỉa (khoảng cách tối thiểu)
    let sliceTwistPrun: [Int8]
    let sliceFlipPrun: [Int8]
    let sliceURFtoDLFParityPrun: [Int8]
    let sliceURtoDFParityPrun: [Int8]

    private init() {
        typealias T = TwoPhaseSolver

        let twistMoveL = T.moveTable(size: T.nTwist, corners: true,
                                set: { $0.setTwist($1) }, get: { $0.twist })
        let flipMoveL = T.moveTable(size: T.nFlip, corners: false,
                               set: { $0.setFlip($1) }, get: { $0.flip })
        let FRtoBRMoveL = T.moveTable(size: T.nFRtoBR, corners: false,
                                 set: { $0.setFRtoBR($1) }, get: { $0.FRtoBR })
        let URFtoDLFMoveL = T.moveTable(size: T.nURFtoDLF, corners: true,
                                   set: { $0.setURFtoDLF($1) }, get: { $0.URFtoDLF })
        let URtoDFMoveL = T.moveTable(size: T.nURtoDF, corners: false,
                                 set: { $0.setURtoDF($1) }, get: { $0.URtoDF })
        let URtoULMoveL = T.moveTable(size: T.nURtoUL, corners: false,
                                 set: { $0.setURtoUL($1) }, get: { $0.URtoUL })
        let UBtoDFMoveL = T.moveTable(size: T.nUBtoDF, corners: false,
                                 set: { $0.setUBtoDF($1) }, get: { $0.UBtoDF })

        // Gộp URtoUL + UBtoDF -> URtoDF ở đầu pha 2
        var merge = [Int32](repeating: -1, count: T.nMerge * T.nMerge)
        for a in 0..<T.nMerge {
            var ca = CubieCube()
            ca.setURtoUL(a)
            for b in 0..<T.nMerge {
                var cb = CubieCube()
                cb.setUBtoDF(b)
                var collision = false
                for i in 0..<8 where ca.ep[i] != -1 {
                    if cb.ep[i] != -1 {
                        collision = true
                        break
                    }
                    cb.ep[i] = ca.ep[i]
                }
                if !collision {
                    merge[a * T.nMerge + b] = Int32(cb.URtoDF)
                }
            }
        }

        // --- Bảng cắt tỉa pha 1 ---
        let allMoves1 = Array(0..<18)
        let allMoves2 = [0, 1, 2, 4, 7, 9, 10, 11, 13, 16]

        let frbr = FRtoBRMoveL
        let tw = twistMoveL
        let fl = flipMoveL
        let urfdlf = URFtoDLFMoveL
        let urdf = URtoDFMoveL
        let pm = T.parityMove

        let sliceTwistPrunL = T.pruningTable(size: T.nSlice1 * T.nTwist, moves: allMoves1) { index, move in
            let slice = index % T.nSlice1
            let twist = index / T.nSlice1
            let newSlice = Int(frbr[slice * 24 * 18 + move]) / 24
            let newTwist = Int(tw[twist * 18 + move])
            return newTwist * T.nSlice1 + newSlice
        }

        let sliceFlipPrunL = T.pruningTable(size: T.nSlice1 * T.nFlip, moves: allMoves1) { index, move in
            let slice = index % T.nSlice1
            let flip = index / T.nSlice1
            let newSlice = Int(frbr[slice * 24 * 18 + move]) / 24
            let newFlip = Int(fl[flip * 18 + move])
            return newFlip * T.nSlice1 + newSlice
        }

        // --- Bảng cắt tỉa pha 2 ---
        let sliceURFtoDLFParityPrunL = T.pruningTable(size: T.nSlice2 * T.nURFtoDLF * 2, moves: allMoves2) { index, move in
            let parity = index % 2
            let slice = (index / 2) % T.nSlice2
            let c = (index / 2) / T.nSlice2
            let newParity = pm[parity][move]
            let newSlice = Int(frbr[slice * 18 + move])
            let newC = Int(urfdlf[c * 18 + move])
            return (newC * T.nSlice2 + newSlice) * 2 + newParity
        }

        let sliceURtoDFParityPrunL = T.pruningTable(size: T.nSlice2 * T.nURtoDF * 2, moves: allMoves2) { index, move in
            let parity = index % 2
            let slice = (index / 2) % T.nSlice2
            let e = (index / 2) / T.nSlice2
            let newParity = pm[parity][move]
            let newSlice = Int(frbr[slice * 18 + move])
            let newE = Int(urdf[e * 18 + move])
            return (newE * T.nSlice2 + newSlice) * 2 + newParity
        }

        twistMove = twistMoveL
        flipMove = flipMoveL
        FRtoBRMove = FRtoBRMoveL
        URFtoDLFMove = URFtoDLFMoveL
        URtoDFMove = URtoDFMoveL
        URtoULMove = URtoULMoveL
        UBtoDFMove = UBtoDFMoveL
        mergeURtoDF = merge
        sliceTwistPrun = sliceTwistPrunL
        sliceFlipPrun = sliceFlipPrunL
        sliceURFtoDLFParityPrun = sliceURFtoDLFParityPrunL
        sliceURtoDFParityPrun = sliceURtoDFParityPrunL
    }

    private static func moveTable(size: Int, corners: Bool,
                                  set: (inout CubieCube, Int) -> Void,
                                  get: (CubieCube) -> Int) -> [Int32] {
        var table = [Int32](repeating: 0, count: size * 18)
        var cube = CubieCube()
        for i in 0..<size {
            set(&cube, i)
            for face in 0..<6 {
                let m = CubieCube.basicMoves[face]
                for k in 0..<3 {
                    if corners { cube.cornerMultiply(m) } else { cube.edgeMultiply(m) }
                    table[i * 18 + face * 3 + k] = Int32(get(cube))
                }
                // Xoay lần thứ 4 để trả về trạng thái ban đầu
                if corners { cube.cornerMultiply(m) } else { cube.edgeMultiply(m) }
            }
        }
        return table
    }

    private static func pruningTable(size: Int, moves: [Int],
                                     next: (Int, Int) -> Int) -> [Int8] {
        var table = [Int8](repeating: -1, count: size)
        table[0] = 0
        var done = 1
        var depth: Int8 = 0
        while done < size && depth < 30 {
            for index in 0..<size where table[index] == depth {
                for move in moves {
                    let n = next(index, move)
                    if table[n] == -1 {
                        table[n] = depth + 1
                        done += 1
                    }
                }
            }
            depth += 1
        }
        return table
    }

    // MARK: - Giải

    /// Tìm lời giải. Trả về danh sách nước đi (mặt*3 + lũy thừa) hoặc nil.
    /// - timeLimit: thời gian tối đa để cố tìm lời giải ngắn hơn.
    func solve(_ cube: CubieCube, maxDepth: Int = 22, timeLimit: TimeInterval = 1.0) -> [Int]? {
        if cube.isSolved { return [] }

        let hardDeadline = Date().addingTimeInterval(max(timeLimit, 10))
        var best: [Int]? = nil
        for depth in [maxDepth, 24, 26] {
            let search = Search(tables: self, cube: cube, maxDepth: depth, deadline: hardDeadline)
            if let s = search.run() {
                best = s
                break
            }
        }
        guard var current = best else { return nil }

        // Cố gắng rút ngắn lời giải trong thời gian cho phép
        let softDeadline = Date().addingTimeInterval(timeLimit)
        while current.count > 0 && Date() < softDeadline {
            let search = Search(tables: self, cube: cube, maxDepth: current.count - 1, deadline: softDeadline)
            if let s = search.run() {
                current = s
            } else {
                break
            }
        }
        return current
    }
}

// MARK: - Tìm kiếm IDA* hai pha

private final class Search {
    let t: TwoPhaseSolver
    let maxDepth: Int
    let deadline: Date
    var aborted = false
    var nodes = 0

    var moves = [Int](repeating: 0, count: 40)
    // Pha 1
    var flip = [Int](repeating: 0, count: 40)
    var twist = [Int](repeating: 0, count: 40)
    var slice = [Int](repeating: 0, count: 40)
    // Pha 2
    var urfdlf = [Int](repeating: 0, count: 40)
    var frbr = [Int](repeating: 0, count: 40)
    var parity = [Int](repeating: 0, count: 40)
    var urdf = [Int](repeating: 0, count: 40)

    let rootURFtoDLF: Int
    let rootFRtoBR: Int
    let rootParity: Int
    let rootURtoUL: Int
    let rootUBtoDF: Int

    var solutionLength = -1

    init(tables: TwoPhaseSolver, cube: CubieCube, maxDepth: Int, deadline: Date) {
        t = tables
        self.maxDepth = maxDepth
        self.deadline = deadline
        flip[0] = cube.flip
        twist[0] = cube.twist
        slice[0] = cube.FRtoBR / TwoPhaseSolver.nSlice2
        rootURFtoDLF = cube.URFtoDLF
        rootFRtoBR = cube.FRtoBR
        rootParity = cube.cornerParity
        rootURtoUL = cube.URtoUL
        rootUBtoDF = cube.UBtoDF
    }

    func run() -> [Int]? {
        for depth in 0...maxDepth {
            if phase1(0, depth) {
                return Array(moves[0..<solutionLength])
            }
            if aborted { return nil }
        }
        return nil
    }

    private func checkTime() -> Bool {
        nodes += 1
        if nodes & 0x3FFF == 0 && Date() > deadline {
            aborted = true
        }
        return aborted
    }

    private func minDist1(_ n: Int) -> Int {
        let d1 = Int(t.sliceFlipPrun[TwoPhaseSolver.nSlice1 * flip[n] + slice[n]])
        let d2 = Int(t.sliceTwistPrun[TwoPhaseSolver.nSlice1 * twist[n] + slice[n]])
        return max(d1, d2)
    }

    private func minDist2(_ n: Int) -> Int {
        let i1 = (TwoPhaseSolver.nSlice2 * urdf[n] + frbr[n]) * 2 + parity[n]
        let i2 = (TwoPhaseSolver.nSlice2 * urfdlf[n] + frbr[n]) * 2 + parity[n]
        return max(Int(t.sliceURtoDFParityPrun[i1]), Int(t.sliceURFtoDLFParityPrun[i2]))
    }

    private func phase1(_ n: Int, _ rem: Int) -> Bool {
        if checkTime() { return false }
        let d = minDist1(n)
        if rem == 0 {
            if d == 0 && (n == 0 || !TwoPhaseSolver.isPhase2Move[moves[n - 1]]) {
                return phase2Start(n)
            }
            return false
        }
        if d > rem { return false }

        let lastFace = n > 0 ? moves[n - 1] / 3 : -10
        for face in 0..<6 {
            if face == lastFace || face == lastFace - 3 { continue }
            for power in 0..<3 {
                let m = face * 3 + power
                moves[n] = m
                flip[n + 1] = Int(t.flipMove[flip[n] * 18 + m])
                twist[n + 1] = Int(t.twistMove[twist[n] * 18 + m])
                slice[n + 1] = Int(t.FRtoBRMove[slice[n] * 24 * 18 + m]) / 24
                if phase1(n + 1, rem - 1) { return true }
                if aborted { return false }
            }
        }
        return false
    }

    private func phase2Start(_ n: Int) -> Bool {
        var c = rootURFtoDLF
        var fr = rootFRtoBR
        var par = rootParity
        var ul = rootURtoUL
        var ub = rootUBtoDF
        for i in 0..<n {
            let m = moves[i]
            c = Int(t.URFtoDLFMove[c * 18 + m])
            fr = Int(t.FRtoBRMove[fr * 18 + m])
            par = TwoPhaseSolver.parityMove[par][m]
            ul = Int(t.URtoULMove[ul * 18 + m])
            ub = Int(t.UBtoDFMove[ub * 18 + m])
        }
        guard ul < TwoPhaseSolver.nMerge, ub < TwoPhaseSolver.nMerge else { return false }
        let merged = Int(t.mergeURtoDF[ul * TwoPhaseSolver.nMerge + ub])
        guard merged >= 0 else { return false }

        urfdlf[n] = c
        frbr[n] = fr
        parity[n] = par
        urdf[n] = merged

        let maxRem = maxDepth - n
        if maxRem < 0 { return false }
        let start = minDist2(n)
        if start > maxRem { return false }
        for d in start...maxRem {
            if phase2(n, d) { return true }
            if aborted { return false }
        }
        return false
    }

    private func phase2(_ n: Int, _ rem: Int) -> Bool {
        if checkTime() { return false }
        let d = minDist2(n)
        if rem == 0 {
            if d == 0 {
                solutionLength = n
                return true
            }
            return false
        }
        if d > rem { return false }

        let lastFace = n > 0 ? moves[n - 1] / 3 : -10
        for face in 0..<6 {
            if face == lastFace || face == lastFace - 3 { continue }
            let powers: ClosedRange<Int> = (face == 0 || face == 3) ? 0...2 : 1...1
            for power in powers {
                let m = face * 3 + power
                moves[n] = m
                urfdlf[n + 1] = Int(t.URFtoDLFMove[urfdlf[n] * 18 + m])
                frbr[n + 1] = Int(t.FRtoBRMove[frbr[n] * 18 + m])
                parity[n + 1] = TwoPhaseSolver.parityMove[parity[n]][m]
                urdf[n + 1] = Int(t.URtoDFMove[urdf[n] * 18 + m])
                if phase2(n + 1, rem - 1) { return true }
                if aborted { return false }
            }
        }
        return false
    }
}
