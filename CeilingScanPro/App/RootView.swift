import SwiftUI

struct RootView: View {
    @ObservedObject var store: ProjectStore

    var body: some View {
        NavigationStack {
            ProjectsView(store: store)
        }
        .tint(AppTheme.accent)
    }
}
