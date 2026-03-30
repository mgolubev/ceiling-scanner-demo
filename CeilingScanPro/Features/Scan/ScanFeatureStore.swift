import Combine
import Foundation

@MainActor
final class ScanFeatureStore: ObservableObject {
    @Published private(set) var state: ScanFeatureState

    private let projectStore: ProjectStore
    private let sessionController: any ARSessionControlling
    private var cancellables = Set<AnyCancellable>()
    private var projectCancellable: AnyCancellable?

    init(
        projectID: Project.ID,
        projectStore: ProjectStore,
        capabilitiesProvider: (() -> ScanDeviceCapabilities)? = nil,
        sessionControllerFactory: ((ScanDeviceCapabilities) -> any ARSessionControlling)? = nil
    ) {
        let capabilities = capabilitiesProvider?() ?? .current
        self.state = ScanFeatureState(
            projectID: projectID,
            capabilities: capabilities
        )
        self.projectStore = projectStore
        self.sessionController = sessionControllerFactory?(capabilities) ?? ARSessionController(capabilities: capabilities)

        self.sessionController.events
            .receive(on: DispatchQueue.main)
            .sink { [weak self] event in
                switch event {
                case .telemetryUpdated(let telemetry):
                    self?.send(.live(.telemetryUpdated(telemetry)))
                case .sessionFailed(let message):
                    self?.send(.live(.sessionFailed(message)))
                case .sessionInterrupted:
                    self?.send(.live(.sessionInterrupted))
                case .sessionResumed:
                    self?.send(.live(.sessionResumed))
                }
            }
            .store(in: &cancellables)
    }

    var roomViewState: ScanRoomViewState {
        ScanRoomViewState(
            project: state.project,
            capabilities: state.capabilities,
            isLiveCaptureAvailable: state.capabilities.supportsLiveCapture,
            recommendedPreset: state.capabilities.recommendedPreset,
            showFallbackDemoRoom: state.capabilities.supportsSceneMesh,
            isLiveCapturePresented: state.route == .liveCapture,
            shouldDismiss: state.shouldDismiss
        )
    }

    var liveViewState: LiveCaptureViewState {
        LiveCaptureViewState(
            project: state.project,
            capabilities: state.capabilities,
            telemetry: state.live.telemetry,
            isSaving: state.live.isSaving,
            errorMessage: state.live.errorMessage
        )
    }

    var arSessionController: any ARSessionControlling {
        sessionController
    }

    func send(_ action: ScanFeatureAction) {
        switch action {
        case .task:
            guard !state.hasStarted else {
                return
            }

            state.hasStarted = true
            bindProject()

        case .projectLoaded(let project):
            state.project = project

        case .liveScanTapped:
            state.route = .liveCapture

        case .presetTapped(let preset):
            projectStore.send(
                .roomCaptureSaved(
                    state.projectID,
                    preset.summary,
                    preset.note,
                    nil,
                    preset.ceilingContour
                )
            )
            state.shouldDismiss = true

        case .liveCaptureDismissed:
            state.route = nil
            state.live.isRunning = false

        case .dismissHandled:
            state.shouldDismiss = false

        case .live(.viewportAppeared):
            state.live.isRunning = true
            state.live.errorMessage = nil
            sessionController.start()

        case .live(.viewportDisappeared):
            state.live.isRunning = false
            sessionController.stop()

        case .live(.telemetryUpdated(let telemetry)):
            state.live.telemetry = telemetry

        case .live(.sessionFailed(let message)):
            state.live.isRunning = false
            state.live.errorMessage = message

        case .live(.sessionInterrupted):
            state.live.telemetry.trackingSummary = "AR-сессия прервана"

        case .live(.sessionResumed):
            state.live.telemetry.trackingSummary = "AR-сессия восстановлена"

        case .live(.saveTapped):
            guard !state.live.isSaving else {
                return
            }

            state.live.isSaving = true
            state.live.errorMessage = nil

            sessionController.capture(projectID: state.projectID)
                .receive(on: DispatchQueue.main)
                .sink { [weak self] completion in
                    guard case .failure(let error) = completion else {
                        return
                    }
                    self?.send(.live(.captureResponse(.failure(error))))
                } receiveValue: { [weak self] result in
                    self?.send(.live(.captureResponse(.success(result))))
                }
                .store(in: &cancellables)

        case .live(.captureResponse(.success(let result))):
            state.live.isSaving = false
            state.route = nil
            projectStore.send(
                .roomCaptureSaved(
                    state.projectID,
                    result.captureSummary,
                    result.note,
                    result.snapshotPath,
                    result.ceilingContour
                )
            )

        case .live(.captureResponse(.failure(let error))):
            state.live.isSaving = false
            state.live.errorMessage = error.localizedDescription
        }
    }

    private func bindProject() {
        guard projectCancellable == nil else {
            return
        }

        projectCancellable = projectStore.projectPublisher(id: state.projectID)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] project in
                self?.send(.projectLoaded(project))
            }
    }
}
