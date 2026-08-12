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

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else {
            return
        }

        let window = UIWindow(windowScene: windowScene)
        window.rootViewController = UINavigationController(
            rootViewController: AppDependencyContainer().makeTodoListViewController()
        )
        self.window = window
        window.makeKeyAndVisible()
    }
}
