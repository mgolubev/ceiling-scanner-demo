//
//  CeilingScanProApp.swift
//  CeilingScanPro
//
//  Created by Michael Golubev on 29.03.2026.
//

import SwiftUI
import CoreData

@main
struct CeilingScanProApp: App {
    let persistenceController = PersistenceController.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
        }
    }
}
