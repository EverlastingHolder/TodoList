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
    private lazy var todoRepository = CoreDataTodoRepository(
        managedObjectContext: persistenceController.viewContext
    )

    init(persistenceController: PersistenceController = .shared) {
        self.persistenceController = persistenceController
    }

    func makeTodoListViewController() -> TodoListViewController {
        let viewModel = TodoListViewModel(
            fetchTodosUseCase: FetchTodosUseCase(repository: todoRepository),
            updateTodoStatusUseCase: UpdateTodoStatusUseCase(repository: todoRepository),
            deleteTodoUseCase: DeleteTodoUseCase(repository: todoRepository)
        )

        return TodoListViewController(viewModel: viewModel)
    }

    func makeCreateTodoViewController() -> CreateTodoViewController {
        let viewModel = CreateTodoViewModel(
            createTodoUseCase: CreateTodoUseCase(repository: todoRepository)
        )

        return CreateTodoViewController(viewModel: viewModel)
    }
}
