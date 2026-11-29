// Mô hình khối Rubik ở mức "cubie" (từng mảnh góc / cạnh).
// Port từ thư viện cubejs (MIT) – thuật toán hai pha của Herbert Kociemba.

import Foundation

// Thứ tự mặt: U R F D L B (0...5)
// Góc:  URF UFL ULB UBR DFR DLF DBL DRB (0...7)
// Cạnh: UR UF UL UB DR DF DL DB FR FL BL BR (0...11)

struct CubieCube: Equatable {
    var cp: [Int] = Array(0..<8)
    var co: [Int] = Array(repeating: 0, count: 8)
    var ep: [Int] = Array(0..<12)
    var eo: [Int] = Array(repeating: 0, count: 12)

    static let solved = CubieCube()

    var isSolved: Bool { self == CubieCube.solved }

    // 6 phép xoay cơ bản U R F D L B (xoay 90° theo chiều kim đồng hồ)
    static let basicMoves: [CubieCube] = [
        // U
        CubieCube(cp: [3, 0, 1, 2, 4, 5, 6, 7], co: [0, 0, 0, 0, 0, 0, 0, 0],
                  ep: [3, 0, 1, 2, 4, 5, 6, 7, 8, 9, 10, 11], eo: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]),
        // R
        CubieCube(cp: [4, 1, 2, 0, 7, 5, 6, 3], co: [2, 0, 0, 1, 1, 0, 0, 2],
                  ep: [8, 1, 2, 3, 11, 5, 6, 7, 4, 9, 10, 0], eo: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]),
        // F
        CubieCube(cp: [1, 5, 2, 3, 0, 4, 6, 7], co: [1, 2, 0, 0, 2, 1, 0, 0],
                  ep: [0, 9, 2, 3, 4, 8, 6, 7, 1, 5, 10, 11], eo: [0, 1, 0, 0, 0, 1, 0, 0, 1, 1, 0, 0]),
        // D
        CubieCube(cp: [0, 1, 2, 3, 5, 6, 7, 4], co: [0, 0, 0, 0, 0, 0, 0, 0],
                  ep: [0, 1, 2, 3, 5, 6, 7, 4, 8, 9, 10, 11], eo: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]),
        // L
        CubieCube(cp: [0, 2, 6, 3, 4, 1, 5, 7], co: [0, 1, 2, 0, 0, 2, 1, 0],
                  ep: [0, 1, 10, 3, 4, 5, 9, 7, 8, 2, 6, 11], eo: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]),
        // B
        CubieCube(cp: [0, 1, 3, 7, 4, 5, 2, 6], co: [0, 0, 1, 2, 0, 0, 2, 1],
                  ep: [0, 1, 2, 11, 4, 5, 6, 10, 8, 9, 3, 7], eo: [0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 1, 1]),
    ]

    mutating func cornerMultiply(_ b: CubieCube) {
        var ncp = cp
        var nco = co
        for i in 0..<8 {
            let from = b.cp[i]
            ncp[i] = cp[from]
            nco[i] = (co[from] + b.co[i]) % 3
        }
        cp = ncp
        co = nco
    }

    mutating func edgeMultiply(_ b: CubieCube) {
        var nep = ep
        var neo = eo
        for i in 0..<12 {
            let from = b.ep[i]
            nep[i] = ep[from]
            neo[i] = (eo[from] + b.eo[i]) % 2
        }
        ep = nep
        eo = neo
    }

    /// move = mặt * 3 + lũy thừa (0: 90°, 1: 180°, 2: -90°)
    mutating func apply(move: Int) {
        let face = move / 3
        let power = move % 3
        let m = CubieCube.basicMoves[face]
        for _ in 0...power {
            cornerMultiply(m)
            edgeMultiply(m)
        }
    }

    mutating func apply(moves: [Int]) {
        for m in moves { apply(move: m) }
    }

    // MARK: - Toạ độ (coordinates)

    var twist: Int {
        var v = 0
        for i in 0..<7 { v = 3 * v + co[i] }
        return v
    }

    mutating func setTwist(_ value: Int) {
        var t = value
        var parity = 0
        for i in stride(from: 6, through: 0, by: -1) {
            co[i] = t % 3
            t /= 3
            parity += co[i]
        }
        co[7] = (3 - parity % 3) % 3
    }

    var flip: Int {
        var v = 0
        for i in 0..<11 { v = 2 * v + eo[i] }
        return v
    }

    mutating func setFlip(_ value: Int) {
        var f = value
        var parity = 0
        for i in stride(from: 10, through: 0, by: -1) {
            eo[i] = f % 2
            f /= 2
            parity += eo[i]
        }
        eo[11] = (2 - parity % 2) % 2
    }

    var cornerParity: Int {
        var s = 0
        for i in stride(from: 7, through: 1, by: -1) {
            for j in stride(from: i - 1, through: 0, by: -1) where cp[j] > cp[i] {
                s += 1
            }
        }
        return s % 2
    }

    var edgeParity: Int {
        var s = 0
        for i in stride(from: 11, through: 1, by: -1) {
            for j in stride(from: i - 1, through: 0, by: -1) where ep[j] > ep[i] {
                s += 1
            }
        }
        return s % 2
    }

    // Các toạ độ hoán vị
    var URFtoDLF: Int { PermCoord.get(cp, start: 0, end: 5, maxAll: 7, fromEnd: false) }
    mutating func setURFtoDLF(_ v: Int) { PermCoord.set(&cp, index: v, start: 0, end: 5, maxAll: 7, fromEnd: false) }

    var URtoUL: Int { PermCoord.get(ep, start: 0, end: 2, maxAll: 11, fromEnd: false) }
    mutating func setURtoUL(_ v: Int) { PermCoord.set(&ep, index: v, start: 0, end: 2, maxAll: 11, fromEnd: false) }

    var UBtoDF: Int { PermCoord.get(ep, start: 3, end: 5, maxAll: 11, fromEnd: false) }
    mutating func setUBtoDF(_ v: Int) { PermCoord.set(&ep, index: v, start: 3, end: 5, maxAll: 11, fromEnd: false) }

    var URtoDF: Int { PermCoord.get(ep, start: 0, end: 5, maxAll: 11, fromEnd: false) }
    mutating func setURtoDF(_ v: Int) { PermCoord.set(&ep, index: v, start: 0, end: 5, maxAll: 11, fromEnd: false) }

    var FRtoBR: Int { PermCoord.get(ep, start: 8, end: 11, maxAll: 11, fromEnd: true) }
    mutating func setFRtoBR(_ v: Int) { PermCoord.set(&ep, index: v, start: 8, end: 11, maxAll: 11, fromEnd: true) }

    // MARK: - Ngẫu nhiên

    static func random() -> CubieCube {
        var c = CubieCube()
        c.cp.shuffle()
        c.ep.shuffle()
        if c.cornerParity != c.edgeParity {
            c.ep.swapAt(0, 1)
        }
        var sum = 0
        for i in 0..<7 {
            c.co[i] = Int.random(in: 0..<3)
            sum += c.co[i]
        }
        c.co[7] = (3 - sum % 3) % 3
        sum = 0
        for i in 0..<11 {
            c.eo[i] = Int.random(in: 0..<2)
            sum += c.eo[i]
        }
        c.eo[11] = (2 - sum % 2) % 2
        return c
    }
}

// MARK: - Mã hoá hoán vị thành số

enum PermCoord {
    static func cnk(_ n: Int, _ kIn: Int) -> Int {
        var k = kIn
        if n < k { return 0 }
        if k > n / 2 { k = n - k }
        var s = 1
        var i = n
        var j = 1
        while i != n - k {
            s *= i
            s /= j
            i -= 1
            j += 1
        }
        return s
    }

    static func factorial(_ n: Int) -> Int {
        var f = 1
        if n >= 2 {
            for i in 2...n { f *= i }
        }
        return f
    }

    static func rotateLeft(_ a: inout [Int], _ l: Int, _ r: Int) {
        let tmp = a[l]
        var i = l
        while i < r {
            a[i] = a[i + 1]
            i += 1
        }
        a[r] = tmp
    }

    static func rotateRight(_ a: inout [Int], _ l: Int, _ r: Int) {
        let tmp = a[r]
        var i = r
        while i > l {
            a[i] = a[i - 1]
            i -= 1
        }
        a[l] = tmp
    }

    static func get(_ perm: [Int], start: Int, end: Int, maxAll: Int, fromEnd: Bool) -> Int {
        let maxOur = end - start
        let maxB = factorial(maxOur + 1)
        var our = Array(repeating: -1, count: maxOur + 1)
        var a = 0
        var b = 0
        var x = 0

        if fromEnd {
            for j in stride(from: maxAll, through: 0, by: -1) {
                let p = perm[j]
                if p >= start && p <= end {
                    a += cnk(maxAll - j, x + 1)
                    our[maxOur - x] = p
                    x += 1
                }
            }
        } else {
            for j in 0...maxAll {
                let p = perm[j]
                if p >= start && p <= end {
                    a += cnk(j, x + 1)
                    our[x] = p
                    x += 1
                }
            }
        }

        for j in stride(from: maxOur, through: 0, by: -1) {
            var k = 0
            while our[j] != start + j {
                rotateLeft(&our, 0, j)
                k += 1
            }
            b = (j + 1) * b + k
        }
        return a * maxB + b
    }

    static func set(_ perm: inout [Int], index: Int, start: Int, end: Int, maxAll: Int, fromEnd: Bool) {
        let maxOur = end - start
        let maxB = factorial(maxOur + 1)
        var our = (0...maxOur).map { $0 + start }
        var b = index % maxB
        var a = index / maxB

        for i in 0...maxAll { perm[i] = -1 }

        if maxOur >= 1 {
            for j in 1...maxOur {
                var k = b % (j + 1)
                b /= (j + 1)
                while k > 0 {
                    rotateRight(&our, 0, j)
                    k -= 1
                }
            }
        }

        var x = maxOur
        if fromEnd {
            for j in 0...maxAll {
                let c = cnk(maxAll - j, x + 1)
                if a - c >= 0 {
                    perm[j] = our[maxOur - x]
                    a -= c
                    x -= 1
                }
            }
        } else {
            for j in stride(from: maxAll, through: 0, by: -1) {
                let c = cnk(j, x + 1)
                if a - c >= 0 {
                    perm[j] = our[x]
                    a -= c
                    x -= 1
                }
            }
        }
    }
}
