import Combine
import Foundation

@MainActor
protocol ProjectRepository: AnyObject {
    var projectsPublisher: AnyPublisher<[Project], Never> { get }

    func bootstrapIfNeeded()

    @discardableResult
    func createProject() -> Project

    @discardableResult
    func updateSyncStatus(
        for projectID: Project.ID,
        syncStatus: SyncStatus
    ) -> Project?

    @discardableResult
    func deleteProject(id: Project.ID) -> Bool

    @discardableResult
    func saveRoomCapture(
        for projectID: Project.ID,
        captureSummary: RoomCaptureSummary,
        note: String,
        snapshotPath: String?,
        ceilingContour: CeilingContour?
    ) -> Project?

    @discardableResult
    func saveLayout(
        for projectID: Project.ID,
        fixtures: [CeilingFixture]
    ) -> Project?
}
