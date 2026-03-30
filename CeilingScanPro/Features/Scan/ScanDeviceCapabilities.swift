import ARKit
import Foundation

struct ScanDeviceCapabilities: Equatable {
    let supportsWorldTracking: Bool
    let supportsSceneMesh: Bool
    let supportsClassifiedMesh: Bool

    static var current: ScanDeviceCapabilities {
        ScanDeviceCapabilities(
            supportsWorldTracking: ARWorldTrackingConfiguration.isSupported,
            supportsSceneMesh: ARWorldTrackingConfiguration.supportsSceneReconstruction(.mesh),
            supportsClassifiedMesh: ARWorldTrackingConfiguration.supportsSceneReconstruction(.meshWithClassification)
        )
    }

    var recommendedPreset: ScanCapturePreset {
        supportsSceneMesh ? .lidarRoom : .demoRoom
    }

    var supportsLiveCapture: Bool {
        supportsWorldTracking
    }

    var availabilityTitle: String {
        supportsSceneMesh ? "LiDAR доступен" : "Режим совместимости"
    }

    var availabilitySummary: String {
        if supportsSceneMesh {
            return "Устройство поддерживает mesh reconstruction, поэтому доступен live AR scan с попыткой извлечения contour потолка."
        }

        return "Для устройств без LiDAR доступно сохранение снимка помещения и режим подготовки контура для дальнейшей работы."
    }

    var liveCaptureSummary: String {
        if supportsSceneMesh {
            return "Живая AR-сессия может сохранить snapshot и при достаточном mesh построить contour потолка."
        }

        if supportsWorldTracking {
            return "Живая AR-сессия доступна без mesh reconstruction: сохранится снимок помещения и базовая сводка без контура."
        }

        return "На этом устройстве доступен режим подготовки контура без live AR-сканирования."
    }
}

enum ScanCapturePreset: Equatable {
    case lidarRoom
    case demoRoom

    var title: String {
        switch self {
        case .lidarRoom:
            return "Сохранить быстрый замер"
        case .demoRoom:
            return "Сохранить подготовленный контур"
        }
    }

    var ceilingContour: CeilingContour? {
        switch self {
        case .lidarRoom:
            return .demoRectangle(width: 4.9, depth: 4.0, height: 2.92)
        case .demoRoom:
            return .demoRectangle(width: 4.4, depth: 3.5, height: 2.73)
        }
    }

    var summary: RoomCaptureSummary {
        guard let ceilingContour else {
            return .empty
        }

        return RoomCaptureSummary(
            area: ceilingContour.area,
            perimeter: ceilingContour.perimeter,
            height: ceilingContour.ceilingHeight,
            wallSegments: ceilingContour.points.count,
            lightPoints: max(4, Int(round(ceilingContour.area / 4.8)))
        )
    }

    var actionSummary: String {
        switch self {
        case .lidarRoom:
            return "Сохраняет параметры помещения, контур и предварительный расчет для дальнейшей работы."
        case .demoRoom:
            return "Сохраняет подготовленный контур, чтобы сразу перейти к планированию."
        }
    }

    var note: String {
        switch self {
        case .lidarRoom:
            return "Замер сохранен. Контур готов, расчет обновлен."
        case .demoRoom:
            return "Контур сохранен. Проект готов к дальнейшему планированию."
        }
    }
}
