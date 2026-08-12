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
    private let todoListUpdates = TodoListUpdates()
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
            deleteTodoUseCase: DeleteTodoUseCase(repository: todoRepository),
            todoListUpdates: todoListUpdates
        )

        return TodoListViewController(viewModel: viewModel)
    }

    func makeCreateTodoViewController() -> CreateTodoViewController {
        let viewModel = CreateTodoViewModel(
            createTodoUseCase: CreateTodoUseCase(repository: todoRepository),
            todoListUpdates: todoListUpdates
        )

        return CreateTodoViewController(viewModel: viewModel)
    }

    func makeTodoDetailsViewController(todo: Todo) -> TodoDetailsViewController {
        let viewModel = TodoDetailsViewModel(
            todo: todo,
            updateTodoStatusUseCase: UpdateTodoStatusUseCase(repository: todoRepository),
            todoListUpdates: todoListUpdates
        )

        return TodoDetailsViewController(viewModel: viewModel)
    }
}
