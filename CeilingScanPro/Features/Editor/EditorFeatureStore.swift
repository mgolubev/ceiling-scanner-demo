import Combine
import Foundation

@MainActor
final class EditorFeatureStore: ObservableObject {
    @Published private(set) var state: EditorFeatureState

    private let projectStore: ProjectStore
    private var projectCancellable: AnyCancellable?

    init(projectID: Project.ID, projectStore: ProjectStore) {
        self.state = EditorFeatureState(projectID: projectID)
        self.projectStore = projectStore
    }

    var viewState: CeilingEditorViewState {
        CeilingEditorViewState(state: state)
    }

    func send(_ action: EditorFeatureAction) {
        switch action {
        case .task:
            guard !state.hasStarted else {
                return
            }

            state.hasStarted = true
            bindProject()

        case .projectLoaded(let project):
            guard let project else {
                state.project = nil
                state.fixtures = []
                state.selectedFixtureID = nil
                state.hasInitializedDraft = false
                return
            }

            state.project = project
            initializeDraftIfNeeded(with: project)
            normalizeSelection()

        case .fixtureTapped(let fixtureID):
            state.selectedFixtureID = fixtureID

        case .addFixtureTapped(let type):
            guard let contour = state.project?.ceilingContour else {
                return
            }

            let fixture = CeilingFixture(
                type: type,
                position: nextPlacement(in: contour)
            )
            state.fixtures.append(fixture)
            state.selectedFixtureID = fixture.id

        case let .fixtureDragged(fixtureID, point):
            guard let contour = state.project?.ceilingContour,
                  contour.contains(point),
                  let index = state.fixtures.firstIndex(where: { $0.id == fixtureID }) else {
                return
            }

            state.selectedFixtureID = fixtureID
            state.fixtures[index].position = point

        case .selectedFixtureTypeChanged(let newType):
            updateSelectedFixture { fixture in
                fixture.type = newType
                fixture.applyDefaultsForCurrentType()
            }

        case .selectedFixtureSpanChanged(let newValue):
            updateSelectedFixture { fixture in
                fixture.span = newValue
            }

        case .selectedFixtureRotationChanged(let newValue):
            updateSelectedFixture { fixture in
                fixture.rotationDegrees = newValue
            }

        case .selectedFixtureDropHeightChanged(let newValue):
            updateSelectedFixture { fixture in
                fixture.dropHeight = newValue
            }

        case .deleteSelectedFixtureTapped:
            guard let selectedIndex = selectedFixtureIndex else {
                return
            }

            state.fixtures.remove(at: selectedIndex)
            state.selectedFixtureID = state.fixtures.indices.contains(selectedIndex)
                ? state.fixtures[selectedIndex].id
                : state.fixtures.last?.id

        case .saveTapped:
            projectStore.send(.layoutSaved(state.projectID, state.fixtures))
        }
    }

    private var selectedFixtureIndex: Int? {
        guard let selectedFixtureID = state.selectedFixtureID else {
            return nil
        }

        return state.fixtures.firstIndex { $0.id == selectedFixtureID }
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

    private func initializeDraftIfNeeded(with project: Project) {
        guard !state.hasInitializedDraft, let contour = project.ceilingContour else {
            return
        }

        state.hasInitializedDraft = true
        state.fixtures = project.fixtures.isEmpty
            ? contour.suggestedFixtures(count: project.captureSummary.lightPoints)
            : project.fixtures
        state.selectedFixtureID = state.fixtures.first?.id
    }

    private func normalizeSelection() {
        guard let selectedFixtureID = state.selectedFixtureID else {
            state.selectedFixtureID = state.fixtures.first?.id
            return
        }

        if !state.fixtures.contains(where: { $0.id == selectedFixtureID }) {
            state.selectedFixtureID = state.fixtures.first?.id
        }
    }

    private func updateSelectedFixture(_ update: (inout CeilingFixture) -> Void) {
        guard let selectedFixtureIndex else {
            return
        }

        update(&state.fixtures[selectedFixtureIndex])
    }

    private func nextPlacement(in contour: CeilingContour) -> CeilingContourPoint {
        let suggestions = contour.suggestedLightPoints(count: max(state.fixtures.count + 6, 6))

        if let freePoint = suggestions.first(where: { !isOccupied($0) }) {
            return freePoint
        }

        let bounds = contour.bounds
        return CeilingContourPoint(
            x: (bounds.minX + bounds.maxX) / 2,
            y: (bounds.minY + bounds.maxY) / 2
        )
    }

    private func isOccupied(_ point: CeilingContourPoint) -> Bool {
        state.fixtures.contains { fixture in
            hypot(fixture.position.x - point.x, fixture.position.y - point.y) < 0.35
        }
    }
}
