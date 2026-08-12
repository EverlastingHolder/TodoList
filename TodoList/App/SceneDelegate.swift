//
//  SceneDelegate.swift
//  TodoList
//
//  Created by Роман Мошковцев on 12.8.2026.
//

import UIKit

@MainActor
final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    private var appCoordinator: AppCoordinator?

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else {
            return
        }

        let window = UIWindow(windowScene: windowScene)
        let navigationController = UINavigationController()
        let appCoordinator = AppCoordinator(
            navigationController: navigationController,
            dependencyContainer: AppDependencyContainer()
        )
        appCoordinator.start()

        window.rootViewController = navigationController
        self.appCoordinator = appCoordinator
        self.window = window
        window.makeKeyAndVisible()
    }
}
