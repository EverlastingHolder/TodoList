//
//  AppDependencyContainer.swift
//  TodoList
//
//  Created by Роман Мошковцев on 12.8.2026.
//

import Foundation

@MainActor
final class AppDependencyContainer {
    private let persistenceController: PersistenceController

    init(persistenceController: PersistenceController = .shared) {
        self.persistenceController = persistenceController
    }

    func makeTodoListViewController() -> TodoListViewController {
        let repository = CoreDataTodoRepository(managedObjectContext: persistenceController.viewContext)
        let viewModel = TodoListViewModel(
            fetchTodosUseCase: FetchTodosUseCase(repository: repository),
            updateTodoStatusUseCase: UpdateTodoStatusUseCase(repository: repository),
            deleteTodoUseCase: DeleteTodoUseCase(repository: repository)
        )

        return TodoListViewController(
            viewModel: viewModel,
            makeCreateTodoViewController: { onTodoCreated in
                let createViewModel = CreateTodoViewModel(
                    createTodoUseCase: CreateTodoUseCase(repository: repository)
                )

                return CreateTodoViewController(
                    viewModel: createViewModel,
                    onTodoCreated: onTodoCreated
                )
            }
        )
    }
}
