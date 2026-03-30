import ARKit
import RealityKit
import SwiftUI

struct LiveARSessionView: UIViewRepresentable {
    let controller: any ARSessionControlling
    let supportsSceneMesh: Bool

    func makeCoordinator() -> Coordinator {
        Coordinator(controller: controller)
    }

    func makeUIView(context: Context) -> ARView {
        let arView = ARView(frame: .zero, cameraMode: .ar, automaticallyConfigureSession: false)
        arView.environment.background = .cameraFeed()

        #if DEBUG
        arView.debugOptions = [.showAnchorOrigins]
        if supportsSceneMesh {
            arView.debugOptions.insert(.showSceneUnderstanding)
        }
        #endif

        context.coordinator.controller.attach(to: arView)
        return arView
    }

    func updateUIView(_ uiView: ARView, context: Context) {
    }

    static func dismantleUIView(_ uiView: ARView, coordinator: Coordinator) {
        coordinator.controller.detach()
    }

    final class Coordinator {
        let controller: any ARSessionControlling

        init(controller: any ARSessionControlling) {
            self.controller = controller
        }
    }
}
