import Combine
import Foundation

@MainActor
final class DemoProjectRepository: ProjectRepository {
    private let subject: CurrentValueSubject<[Project], Never>
    private var hasBootstrapped: Bool

    init(seedProjects: [Project] = []) {
        let sortedProjects = Self.sortProjects(seedProjects)
        self.subject = CurrentValueSubject(sortedProjects)
        self.hasBootstrapped = !sortedProjects.isEmpty
    }

    var projectsPublisher: AnyPublisher<[Project], Never> {
        subject.eraseToAnyPublisher()
    }

    func bootstrapIfNeeded() {
        guard !hasBootstrapped else {
            return
        }

        hasBootstrapped = true
        subject.send(Self.sortProjects(Project.demoProjects))
    }

    @discardableResult
    func createProject() -> Project {
        let project = Project.makeDraft(sequence: subject.value.count + 1)
        var projects = subject.value
        projects.insert(project, at: 0)
        subject.send(Self.sortProjects(projects))
        return project
    }

    @discardableResult
    func updateSyncStatus(
        for projectID: Project.ID,
        syncStatus: SyncStatus
    ) -> Project? {
        guard let index = subject.value.firstIndex(where: { $0.id == projectID }) else {
            return nil
        }

        var projects = subject.value
        let updatedProject = projects[index].applyingSyncStatus(syncStatus)
        projects[index] = updatedProject
        subject.send(Self.sortProjects(projects))
        return updatedProject
    }

    @discardableResult
    func deleteProject(id: Project.ID) -> Bool {
        let existingCount = subject.value.count
        let projects = subject.value.filter { $0.id != id }
        guard projects.count != existingCount else {
            return false
        }

        subject.send(Self.sortProjects(projects))
        return true
    }

    @discardableResult
    func saveRoomCapture(
        for projectID: Project.ID,
        captureSummary: RoomCaptureSummary,
        note: String,
        snapshotPath: String?,
        ceilingContour: CeilingContour?
    ) -> Project? {
        guard let index = subject.value.firstIndex(where: { $0.id == projectID }) else {
            return nil
        }

        var projects = subject.value
        let updatedProject = projects[index].applyingRoomCapture(
            captureSummary,
            note: note,
            snapshotPath: snapshotPath,
            ceilingContour: ceilingContour
        )
        projects[index] = updatedProject
        subject.send(Self.sortProjects(projects))
        return updatedProject
    }

    @discardableResult
    func saveLayout(
        for projectID: Project.ID,
        fixtures: [CeilingFixture]
    ) -> Project? {
        guard let index = subject.value.firstIndex(where: { $0.id == projectID }) else {
            return nil
        }

        var projects = subject.value
        let updatedProject = projects[index].applyingLayout(fixtures: fixtures)
        projects[index] = updatedProject
        subject.send(Self.sortProjects(projects))
        return updatedProject
    }

    private static func sortProjects(_ projects: [Project]) -> [Project] {
        projects.sorted { left, right in
            left.updatedAt > right.updatedAt
        }
    }
}
