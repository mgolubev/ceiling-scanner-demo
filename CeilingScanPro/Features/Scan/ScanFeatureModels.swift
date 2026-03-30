import Foundation

enum ScanRoute: Hashable {
    case liveCapture
}

enum ARSessionEvent {
    case telemetryUpdated(SessionTelemetry)
    case sessionFailed(String)
    case sessionInterrupted
    case sessionResumed
}

struct SessionTelemetry: Equatable {
    var trackingSummary = "Ожидаем запуск AR-сессии"
    var meshAnchorCount = 0
    var planeAnchorCount = 0
    var worldMappingSummary = "Сессия еще не успела собрать карту пространства."
}

struct LiveCaptureResult {
    let captureSummary: RoomCaptureSummary
    let ceilingContour: CeilingContour?
    let note: String
    let snapshotPath: String
}

struct ScanFeatureState: Equatable {
    let projectID: Project.ID
    var hasStarted = false
    var project: Project?
    var capabilities: ScanDeviceCapabilities
    var route: ScanRoute?
    var shouldDismiss = false
    var live = LiveScanState()
}

struct LiveScanState: Equatable {
    var telemetry = SessionTelemetry()
    var isRunning = false
    var isSaving = false
    var errorMessage: String?
}

enum ScanFeatureAction {
    case task
    case projectLoaded(Project?)
    case liveScanTapped
    case presetTapped(ScanCapturePreset)
    case liveCaptureDismissed
    case dismissHandled
    case live(LiveAction)
}

enum LiveAction {
    case viewportAppeared
    case viewportDisappeared
    case telemetryUpdated(SessionTelemetry)
    case sessionFailed(String)
    case sessionInterrupted
    case sessionResumed
    case saveTapped
    case captureResponse(Result<LiveCaptureResult, Error>)
}

struct ScanRoomViewState: Equatable {
    let project: Project?
    let capabilities: ScanDeviceCapabilities
    let isLiveCaptureAvailable: Bool
    let recommendedPreset: ScanCapturePreset
    let showFallbackDemoRoom: Bool
    let isLiveCapturePresented: Bool
    let shouldDismiss: Bool

    var projectTitle: String {
        project?.title ?? ""
    }

    var projectSiteName: String {
        project?.siteName ?? ""
    }
}

struct LiveCaptureViewState {
    let project: Project?
    let capabilities: ScanDeviceCapabilities
    let telemetry: SessionTelemetry
    let isSaving: Bool
    let errorMessage: String?

    var projectTitle: String {
        project?.title ?? ""
    }
}
