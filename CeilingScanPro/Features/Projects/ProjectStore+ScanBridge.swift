import Combine
import Foundation

extension ProjectStore {
    func projectPublisher(id: Project.ID) -> AnyPublisher<Project?, Never> {
        $state
            .map { state in
                state.projects.first { $0.id == id }
            }
            .removeDuplicates()
            .eraseToAnyPublisher()
    }
}
