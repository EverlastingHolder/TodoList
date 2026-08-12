//
//  TodoDetailsViewModel.swift
//  TodoList
//
//  Created by Роман Мошковцев on 12.8.2026.
//

import Combine
import Foundation

@MainActor
final class TodoDetailsViewModel {
    @Published private(set) var todo: Todo
    @Published private(set) var errorMessage: String?
    @Published private(set) var isUpdating = false

    private let updateTodoStatusUseCase: UpdateTodoStatusUseCase
    private let todoListUpdates: any TodoListUpdatesSending
    private var cancellables = Set<AnyCancellable>()

    init(
        todo: Todo,
        updateTodoStatusUseCase: UpdateTodoStatusUseCase,
        todoListUpdates: any TodoListUpdatesSending
    ) {
        self.todo = todo
        self.updateTodoStatusUseCase = updateTodoStatusUseCase
        self.todoListUpdates = todoListUpdates
    }

    func performPrimaryAction() {
        let newStatus: Todo.Status

        switch todo.status {
        case .new:
            newStatus = .inProgress
        case .inProgress:
            newStatus = .completed
        case .completed:
            return
        }

        guard !isUpdating else {
            return
        }

        isUpdating = true
        errorMessage = nil

        updateTodoStatusUseCase.execute(todo: todo, newStatus: newStatus)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                guard let self else {
                    return
                }

                isUpdating = false

                if case let .failure(error) = completion {
                    errorMessage = error.localizedDescription
                }
            } receiveValue: { [weak self] updatedTodo in
                guard let self else {
                    return
                }

                todoListUpdates.send(.updated(updatedTodo))
                todo = updatedTodo
            }
            .store(in: &cancellables)
    }
}
