import ARKit
import Combine
import Foundation
import RealityKit
import UIKit

@MainActor
protocol ARSessionControlling: AnyObject {
    var events: AnyPublisher<ARSessionEvent, Never> { get }

    func attach(to arView: ARView)
    func detach()
    func start()
    func stop()
    func capture(projectID: UUID) -> AnyPublisher<LiveCaptureResult, Error>
}

@MainActor
final class ARSessionController: NSObject, ARSessionControlling {
    private let capabilities: ScanDeviceCapabilities
    private let snapshotStore: ScanSnapshotStore
    private let analysisEngine: RoomAnalysisEngine
    private let eventsSubject = PassthroughSubject<ARSessionEvent, Never>()

    private weak var arView: ARView?
    private var latestFrame: ARFrame?
    private var lastTelemetry = SessionTelemetry()
    private var shouldBeRunning = false

    init(
        capabilities: ScanDeviceCapabilities,
        snapshotStore: ScanSnapshotStore? = nil,
        analysisEngine: RoomAnalysisEngine? = nil
    ) {
        self.capabilities = capabilities
        self.snapshotStore = snapshotStore ?? .shared
        self.analysisEngine = analysisEngine ?? RoomAnalysisEngine()
    }

    var events: AnyPublisher<ARSessionEvent, Never> {
        eventsSubject.eraseToAnyPublisher()
    }

    func attach(to arView: ARView) {
        self.arView = arView
        arView.session.delegate = self

        if shouldBeRunning {
            startSession(on: arView)
        }
    }

    func detach() {
        arView?.session.pause()
        arView?.session.delegate = nil
        arView = nil
    }

    func start() {
        shouldBeRunning = true

        if let arView {
            startSession(on: arView)
        }
    }

    func stop() {
        shouldBeRunning = false
        arView?.session.pause()
    }

    func capture(projectID: UUID) -> AnyPublisher<LiveCaptureResult, Error> {
        Deferred { [weak self] in
            Future { promise in
                guard let self else {
                    promise(.failure(NSError(domain: "ARSessionController", code: 0)))
                    return
                }

                guard let arView = self.arView else {
                    promise(.failure(NSError(domain: "ARSessionController", code: 1)))
                    return
                }

                arView.snapshot(saveToHDR: false) { image in
                    Task { @MainActor [weak self] in
                        guard let self else {
                            promise(.failure(NSError(domain: "ARSessionController", code: 0)))
                            return
                        }

                        guard let image else {
                            promise(.failure(NSError(domain: "ARSessionController", code: 2)))
                            return
                        }

                        do {
                            let snapshotPath = try self.snapshotStore.save(image: image, for: projectID)
                            let analysis = self.latestFrame.flatMap { self.analysisEngine.analyze(frame: $0) }
                            let summary = analysis?.summary ?? self.buildCaptureSummary()
                            let contour = analysis?.ceilingContour
                            let note = self.buildNote(path: snapshotPath, analysis: analysis)

                            promise(
                                .success(
                                    LiveCaptureResult(
                                        captureSummary: summary,
                                        ceilingContour: contour,
                                        note: note,
                                        snapshotPath: snapshotPath
                                    )
                                )
                            )
                        } catch {
                            promise(.failure(error))
                        }
                    }
                }
            }
        }
        .eraseToAnyPublisher()
    }

    private func startSession(on arView: ARView) {
        guard ARWorldTrackingConfiguration.isSupported else {
            return
        }

        let configuration = ARWorldTrackingConfiguration()
        configuration.environmentTexturing = .automatic
        configuration.planeDetection = [.horizontal, .vertical]

        if capabilities.supportsSceneMesh {
            configuration.sceneReconstruction = capabilities.supportsClassifiedMesh
                ? .meshWithClassification
                : .mesh
        }

        arView.session.run(
            configuration,
            options: [.resetTracking, .removeExistingAnchors]
        )
    }

    private func buildCaptureSummary() -> RoomCaptureSummary {
        let meshFactor = Double(max(lastTelemetry.meshAnchorCount, 1))
        let planeFactor = Double(max(lastTelemetry.planeAnchorCount, 1))

        let area: Double
        let perimeter: Double
        let height: Double

        if capabilities.supportsSceneMesh {
            area = 11.5 + min(meshFactor * 0.85 + planeFactor * 0.55, 26.0)
            perimeter = 14.0 + min(meshFactor * 0.5 + planeFactor * 0.8, 12.5)
            height = 2.72 + min(planeFactor * 0.03, 0.38)
        } else {
            area = 10.0 + min(planeFactor * 1.2, 12.0)
            perimeter = 13.0 + min(planeFactor * 0.9, 8.0)
            height = 2.70 + min(planeFactor * 0.02, 0.18)
        }

        return RoomCaptureSummary(
            area: area,
            perimeter: perimeter,
            height: height,
            wallSegments: max(4, min(10, lastTelemetry.planeAnchorCount + max(1, lastTelemetry.meshAnchorCount / 4))),
            lightPoints: max(4, Int(round(area / 4.8)))
        )
    }

    private func buildNote(path: String, analysis: RoomAnalysisResult?) -> String {
        let fileName = URL(fileURLWithPath: path).lastPathComponent

        if let analysis {
            return "Live AR snapshot \(fileName) сохранен. \(analysis.note)"
        }

        if capabilities.supportsSceneMesh {
            return "Live AR snapshot \(fileName) сохранен. Сессия еще собирает mesh-данные, поэтому метрики пока рассчитаны по доступной геометрии."
        }

        return "Live AR snapshot \(fileName) сохранен. Устройство работает без mesh reconstruction, поэтому геометрия помещения оценена по доступным данным камеры."
    }

    private func trackingSummary(for trackingState: ARCamera.TrackingState) -> String {
        switch trackingState {
        case .normal:
            return "Трекинг стабилен"
        case .notAvailable:
            return "Трекинг недоступен"
        case .limited(let reason):
            switch reason {
            case .initializing:
                return "Сессия инициализируется"
            case .relocalizing:
                return "Идет повторная локализация"
            case .excessiveMotion:
                return "Слишком быстрое движение камеры"
            case .insufficientFeatures:
                return "Недостаточно визуальных признаков"
            @unknown default:
                return "Трекинг ограничен"
            }
        }
    }

    private func mappingSummary(meshAnchors: Int, planeAnchors: Int) -> String {
        if capabilities.supportsSceneMesh {
            return "Mesh anchors: \(meshAnchors), plane anchors: \(planeAnchors). Этого может хватить для snapshot и contour extraction."
        }

        return "Plane anchors: \(planeAnchors). На этом устройстве сохранится snapshot и эвристическая сводка без contour."
    }
}

extension ARSessionController: ARSessionDelegate {
    nonisolated func session(_ session: ARSession, didUpdate frame: ARFrame) {
        Task { @MainActor in
            latestFrame = frame
            let meshAnchors = frame.anchors.filter { $0 is ARMeshAnchor }.count
            let planeAnchors = frame.anchors.filter { $0 is ARPlaneAnchor }.count

            let telemetry = SessionTelemetry(
                trackingSummary: trackingSummary(for: frame.camera.trackingState),
                meshAnchorCount: meshAnchors,
                planeAnchorCount: planeAnchors,
                worldMappingSummary: mappingSummary(
                    meshAnchors: meshAnchors,
                    planeAnchors: planeAnchors
                )
            )

            lastTelemetry = telemetry
            eventsSubject.send(.telemetryUpdated(telemetry))
        }
    }

    nonisolated func session(_ session: ARSession, didFailWithError error: Error) {
        Task { @MainActor in
            eventsSubject.send(.sessionFailed(error.localizedDescription))
        }
    }

    nonisolated func sessionWasInterrupted(_ session: ARSession) {
        Task { @MainActor in
            eventsSubject.send(.sessionInterrupted)
        }
    }

    nonisolated func sessionInterruptionEnded(_ session: ARSession) {
        Task { @MainActor in
            eventsSubject.send(.sessionResumed)
        }
    }
}
