import SwiftUI
import UIKit

@main
struct CeilingScanProApp: App {
    @StateObject private var container = AppContainer()

    init() {
        configureNavigationBarAppearance()
    }

    var body: some Scene {
        WindowGroup {
            RootView(store: container.projectStore)
        }
    }

    private func configureNavigationBarAppearance() {
        let standardAppearance = UINavigationBarAppearance()
        standardAppearance.configureWithDefaultBackground()
        standardAppearance.titleTextAttributes = [
            .foregroundColor: UIColor(AppTheme.textPrimary)
        ]
        standardAppearance.largeTitleTextAttributes = [
            .foregroundColor: UIColor(AppTheme.textPrimary)
        ]

        let scrollEdgeAppearance = UINavigationBarAppearance()
        scrollEdgeAppearance.configureWithTransparentBackground()
        scrollEdgeAppearance.titleTextAttributes = [
            .foregroundColor: UIColor(AppTheme.textPrimary)
        ]
        scrollEdgeAppearance.largeTitleTextAttributes = [
            .foregroundColor: UIColor(AppTheme.textPrimary)
        ]

        let navigationBarAppearance = UINavigationBar.appearance()
        navigationBarAppearance.standardAppearance = standardAppearance
        navigationBarAppearance.compactAppearance = standardAppearance
        navigationBarAppearance.scrollEdgeAppearance = scrollEdgeAppearance
        navigationBarAppearance.tintColor = UIColor(AppTheme.accent)
    }
}
