// Khối Rubik 3D bằng SceneKit, có hoạt ảnh xoay từng mặt.

import SceneKit
import SwiftUI
import UIKit

enum CubeColors {
    // Chỉ số = mặt: U R F D L B
    static let ui: [UIColor] = [
        UIColor(red: 0.97, green: 0.97, blue: 0.97, alpha: 1), // Trắng
        UIColor(red: 0.80, green: 0.08, blue: 0.16, alpha: 1), // Đỏ
        UIColor(red: 0.00, green: 0.62, blue: 0.30, alpha: 1), // Xanh lá
        UIColor(red: 1.00, green: 0.84, blue: 0.00, alpha: 1), // Vàng
        UIColor(red: 1.00, green: 0.42, blue: 0.00, alpha: 1), // Cam
        UIColor(red: 0.00, green: 0.32, blue: 0.73, alpha: 1), // Xanh dương
    ]
    static let unset = UIColor(white: 0.55, alpha: 1)

    static func swiftUI(_ index: Int) -> Color {
        index >= 0 && index < 6 ? Color(ui[index]) : Color(unset)
    }
}

final class CubeSceneController: ObservableObject {
    let scene = SCNScene()
    let cameraNode = SCNNode()
    private let root = SCNNode()
    private let pivot = SCNNode()
    private var cubies: [SCNNode] = []
    private(set) var isAnimating = false

    // Pháp tuyến hướng ra ngoài của mỗi mặt U R F D L B
    private static let normals: [SCNVector3] = [
        SCNVector3(0, 1, 0), SCNVector3(1, 0, 0), SCNVector3(0, 0, 1),
        SCNVector3(0, -1, 0), SCNVector3(-1, 0, 0), SCNVector3(0, 0, -1),
    ]

    init() {
        scene.background.contents = UIColor.clear
        scene.rootNode.addChildNode(root)
        root.addChildNode(pivot)

        let camera = SCNCamera()
        camera.fieldOfView = 38
        cameraNode.camera = camera
        cameraNode.position = SCNVector3(4.2, 4.0, 6.2)
        cameraNode.look(at: SCNVector3(0, 0, 0))
        scene.rootNode.addChildNode(cameraNode)

        let ambient = SCNNode()
        ambient.light = SCNLight()
        ambient.light?.type = .ambient
        ambient.light?.intensity = 550
        scene.rootNode.addChildNode(ambient)

        let key = SCNNode()
        key.light = SCNLight()
        key.light?.type = .directional
        key.light?.intensity = 700
        key.eulerAngles = SCNVector3(-Float.pi / 4, Float.pi / 5, 0)
        scene.rootNode.addChildNode(key)
    }

    /// Nạp trạng thái từ 54 ô màu
    func load(facelets f: [Int]) {
        pivot.removeAllActions()
        pivot.transform = SCNMatrix4Identity
        for c in cubies { c.removeFromParentNode() }
        cubies.removeAll()
        isAnimating = false

        let bodyMaterial = SCNMaterial()
        bodyMaterial.diffuse.contents = UIColor(white: 0.08, alpha: 1)
        bodyMaterial.lightingModel = .blinn

        for x in -1...1 {
            for y in -1...1 {
                for z in -1...1 {
                    if x == 0 && y == 0 && z == 0 { continue }
                    let box = SCNBox(width: 0.96, height: 0.96, length: 0.96, chamferRadius: 0.08)
                    box.materials = [bodyMaterial]
                    let node = SCNNode(geometry: box)
                    node.position = SCNVector3(Float(x), Float(y), Float(z))

                    for face in 0..<6 {
                        let n = CubeSceneController.normals[face]
                        let d = Float(x) * n.x + Float(y) * n.y + Float(z) * n.z
                        guard d > 0.5 else { continue }
                        let color = f[CubeSceneController.faceletIndex(face: face, x: x, y: y, z: z)]
                        node.addChildNode(CubeSceneController.sticker(face: face, color: color))
                    }
                    root.addChildNode(node)
                    cubies.append(node)
                }
            }
        }
    }

    /// Vị trí ô dán trên lưới phẳng ứng với mảnh tại (x,y,z) trên mặt `face`
    static func faceletIndex(face: Int, x: Int, y: Int, z: Int) -> Int {
        let r: Int
        let c: Int
        switch face {
        case 0: c = x + 1; r = z + 1          // U
        case 1: r = 1 - y; c = 1 - z          // R
        case 2: r = 1 - y; c = x + 1          // F
        case 3: r = 1 - z; c = x + 1          // D
        case 4: r = 1 - y; c = z + 1          // L
        default: r = 1 - y; c = 1 - x         // B
        }
        return face * 9 + r * 3 + c
    }

    private static func sticker(face: Int, color: Int) -> SCNNode {
        let plane = SCNPlane(width: 0.82, height: 0.82)
        plane.cornerRadius = 0.1
        let m = SCNMaterial()
        m.diffuse.contents = color >= 0 && color < 6 ? CubeColors.ui[color] : CubeColors.unset
        m.lightingModel = .lambert
        plane.materials = [m]
        let node = SCNNode(geometry: plane)
        let o: Float = 0.485
        switch face {
        case 0: node.position = SCNVector3(0, o, 0); node.eulerAngles = SCNVector3(-Float.pi / 2, 0, 0)
        case 1: node.position = SCNVector3(o, 0, 0); node.eulerAngles = SCNVector3(0, Float.pi / 2, 0)
        case 2: node.position = SCNVector3(0, 0, o)
        case 3: node.position = SCNVector3(0, -o, 0); node.eulerAngles = SCNVector3(Float.pi / 2, 0, 0)
        case 4: node.position = SCNVector3(-o, 0, 0); node.eulerAngles = SCNVector3(0, -Float.pi / 2, 0)
        default: node.position = SCNVector3(0, 0, -o); node.eulerAngles = SCNVector3(0, Float.pi, 0)
        }
        return node
    }

    /// Thực hiện một nước đi (mặt*3 + lũy thừa)
    func perform(_ move: Int, animated: Bool, duration: TimeInterval = 0.35, completion: (() -> Void)? = nil) {
        guard !isAnimating else { return }
        let face = move / 3
        let power = move % 3
        let n = CubeSceneController.normals[face]
        // Theo chiều kim đồng hồ khi nhìn vào mặt = góc âm quanh pháp tuyến
        let angle: Float = power == 0 ? -Float.pi / 2 : (power == 1 ? Float.pi : Float.pi / 2)

        for node in cubies {
            let p = node.position
            if p.x * n.x + p.y * n.y + p.z * n.z > 0.5 {
                pivot.addChildNode(node)
            }
        }

        if animated {
            isAnimating = true
            let action = SCNAction.rotate(by: CGFloat(angle), around: n, duration: duration)
            action.timingMode = .easeInEaseOut
            pivot.runAction(action) { [weak self] in
                DispatchQueue.main.async {
                    guard let self = self else { return }
                    self.bake()
                    self.isAnimating = false
                    completion?()
                }
            }
        } else {
            pivot.transform = SCNMatrix4MakeRotation(angle, n.x, n.y, n.z)
            bake()
            completion?()
        }
    }

    /// Đưa các mảnh trở lại node gốc và làm tròn toạ độ để tránh sai số tích luỹ
    private func bake() {
        for node in pivot.childNodes {
            let t = pivot.convertTransform(node.transform, to: root)
            node.removeFromParentNode()
            node.transform = CubeSceneController.snap(t)
            root.addChildNode(node)
        }
        pivot.removeAllActions()
        pivot.transform = SCNMatrix4Identity
    }

    private static func snap(_ m: SCNMatrix4) -> SCNMatrix4 {
        var r = m
        r.m11 = m.m11.rounded(); r.m12 = m.m12.rounded(); r.m13 = m.m13.rounded(); r.m14 = m.m14.rounded()
        r.m21 = m.m21.rounded(); r.m22 = m.m22.rounded(); r.m23 = m.m23.rounded(); r.m24 = m.m24.rounded()
        r.m31 = m.m31.rounded(); r.m32 = m.m32.rounded(); r.m33 = m.m33.rounded(); r.m34 = m.m34.rounded()
        r.m41 = m.m41.rounded(); r.m42 = m.m42.rounded(); r.m43 = m.m43.rounded(); r.m44 = m.m44.rounded()
        return r
    }

    func resetCamera() {
        cameraNode.position = SCNVector3(4.2, 4.0, 6.2)
        cameraNode.look(at: SCNVector3(0, 0, 0))
    }
}

struct CubeSceneView: UIViewRepresentable {
    let controller: CubeSceneController

    func makeUIView(context: Context) -> SCNView {
        let v = SCNView()
        v.scene = controller.scene
        v.pointOfView = controller.cameraNode
        v.allowsCameraControl = true
        v.backgroundColor = .clear
        v.antialiasingMode = .multisampling4X
        v.rendersContinuously = false
        return v
    }

    func updateUIView(_ uiView: SCNView, context: Context) {}
}
