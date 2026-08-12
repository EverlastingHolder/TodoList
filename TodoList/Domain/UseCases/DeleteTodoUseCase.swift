//
//  DeleteTodoUseCase.swift
//  TodoList
//
//  Created by Роман Мошковцев on 12.8.2026.
//

import Combine

struct DeleteTodoUseCase {
    private let repository: any TodoRepository

    init(repository: any TodoRepository) {
        self.repository = repository
    }

    func execute(todo: Todo) -> AnyPublisher<Void, Error> {
        repository.deleteTodo(id: todo.id)
    }
}
