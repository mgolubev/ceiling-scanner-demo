import Combine
import CoreData
import Foundation

@MainActor
final class CoreDataProjectRepository: ProjectRepository {
    private let viewContext: NSManagedObjectContext
    private let seedProjects: [Project]
    private let subject: CurrentValueSubject<[Project], Never>

    init(
        persistenceController: PersistenceController,
        seedProjects: [Project]? = nil
    ) {
        self.viewContext = persistenceController.container.viewContext
        self.seedProjects = seedProjects ?? Project.demoProjects
        self.subject = CurrentValueSubject([])
        publishCurrentProjects()
    }

    var projectsPublisher: AnyPublisher<[Project], Never> {
        subject.eraseToAnyPublisher()
    }

    func bootstrapIfNeeded() {
        guard storedProjectsCount == 0 else {
            publishCurrentProjects()
            return
        }

        seedProjects.forEach { project in
            let entity = ProjectEntity(context: viewContext)
            entity.update(from: project)
        }

        saveContext()
    }

    @discardableResult
    func createProject() -> Project {
        let project = Project.makeDraft(sequence: storedProjectsCount + 1)
        let entity = ProjectEntity(context: viewContext)
        entity.update(from: project)
        saveContext()
        return project
    }

    @discardableResult
    func updateSyncStatus(
        for projectID: Project.ID,
        syncStatus: SyncStatus
    ) -> Project? {
        guard let entity = fetchEntity(id: projectID) else {
            return nil
        }

        let updatedProject = entity.toDomain().applyingSyncStatus(syncStatus)
        entity.update(from: updatedProject)
        saveContext()
        return updatedProject
    }

    @discardableResult
    func deleteProject(id: Project.ID) -> Bool {
        guard let entity = fetchEntity(id: id) else {
            return false
        }

        viewContext.delete(entity)
        saveContext()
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
        guard let entity = fetchEntity(id: projectID) else {
            return nil
        }

        let updatedProject = entity.toDomain().applyingRoomCapture(
            captureSummary,
            note: note,
            snapshotPath: snapshotPath,
            ceilingContour: ceilingContour
        )
        entity.update(from: updatedProject)
        saveContext()
        return updatedProject
    }

    @discardableResult
    func saveLayout(
        for projectID: Project.ID,
        fixtures: [CeilingFixture]
    ) -> Project? {
        guard let entity = fetchEntity(id: projectID) else {
            return nil
        }

        let updatedProject = entity.toDomain().applyingLayout(fixtures: fixtures)
        entity.update(from: updatedProject)
        saveContext()
        return updatedProject
    }

    private var storedProjectsCount: Int {
        let request = NSFetchRequest<NSFetchRequestResult>(entityName: "ProjectEntity")
        return (try? viewContext.count(for: request)) ?? 0
    }

    private func fetchEntity(id: UUID) -> ProjectEntity? {
        let request = ProjectEntity.fetchRequest()
        request.fetchLimit = 1
        request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
        return try? viewContext.fetch(request).first
    }

    private func publishCurrentProjects() {
        let request = ProjectEntity.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(key: "updatedAt", ascending: false)]
        let projects = (try? viewContext.fetch(request).map { $0.toDomain() }) ?? []
        subject.send(projects)
    }

    private func saveContext() {
        guard viewContext.hasChanges else {
            publishCurrentProjects()
            return
        }

        do {
            try viewContext.save()
            publishCurrentProjects()
        } catch {
            viewContext.rollback()
            assertionFailure("Failed to save projects: \(error.localizedDescription)")
            publishCurrentProjects()
        }
    }
}
