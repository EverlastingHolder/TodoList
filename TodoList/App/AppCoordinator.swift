//
//  AppCoordinator.swift
//  TodoList
//
//  Created by Роман Мошковцев on 12.8.2026.
//

import UIKit

@MainActor
final class AppCoordinator {
    private let navigationController: UINavigationController
    private let dependencyContainer: AppDependencyContainer
    private weak var todoListViewController: TodoListViewController?

    init(
        navigationController: UINavigationController,
        dependencyContainer: AppDependencyContainer
    ) {
        self.navigationController = navigationController
        self.dependencyContainer = dependencyContainer
    }

    func start() {
        let viewController = dependencyContainer.makeTodoListViewController()
        viewController.delegate = self
        todoListViewController = viewController
        navigationController.setViewControllers([viewController], animated: false)
    }
}

extension AppCoordinator: TodoListViewControllerDelegate {
    func todoListViewControllerDidRequestCreateTodo(_ viewController: TodoListViewController) {
        let createViewController = dependencyContainer.makeCreateTodoViewController()
        createViewController.delegate = self

        let modalNavigationController = UINavigationController(rootViewController: createViewController)
        navigationController.present(modalNavigationController, animated: true)
    }

    func todoListViewController(
        _ viewController: TodoListViewController,
        didRequestShowError message: String
    ) {
        showError(title: "Не удалось выполнить действие", message: message)
    }
}

extension AppCoordinator: CreateTodoViewControllerDelegate {
    func createTodoViewControllerDidCancel(_ viewController: CreateTodoViewController) {
        navigationController.dismiss(animated: true)
    }

    func createTodoViewController(
        _ viewController: CreateTodoViewController,
        didCreate todo: Todo
    ) {
        navigationController.dismiss(animated: true)
        todoListViewController?.reloadTodos()
    }

    func createTodoViewController(
        _ viewController: CreateTodoViewController,
        didRequestShowError message: String
    ) {
        showError(title: "Не удалось сохранить задачу", message: message)
    }
}

private extension AppCoordinator {
    func showError(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "ОК", style: .default))

        let presenter = navigationController.presentedViewController ?? navigationController
        presenter.present(alert, animated: true)
    }
}
