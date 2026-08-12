//
//  UpdateTodoStatusUseCase.swift
//  TodoList
//
//  Created by Роман Мошковцев on 12.8.2026.
//

import Combine

struct UpdateTodoStatusUseCase {
    private let repository: any TodoRepository

    init(repository: any TodoRepository) {
        self.repository = repository
    }

    func execute(todo: Todo, newStatus: Todo.Status) -> AnyPublisher<Todo, Error> {
        do {
            return repository.updateTodo(try todo.changingStatus(to: newStatus))
        } catch {
            return Fail(error: error)
                .eraseToAnyPublisher()
        }
    }
}
