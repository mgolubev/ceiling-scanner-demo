import Combine
import Foundation

@MainActor
final class AppContainer: ObservableObject {
    let persistenceController: PersistenceController
    let projectStore: ProjectStore

    init(
        persistenceController: PersistenceController? = nil,
        projectRepository: (any ProjectRepository)? = nil
    ) {
        let persistenceController = persistenceController ?? .shared
        self.persistenceController = persistenceController
        let repository = projectRepository ?? CoreDataProjectRepository(
            persistenceController: persistenceController
        )
        self.projectStore = ProjectStore(repository: repository)
    }
}
