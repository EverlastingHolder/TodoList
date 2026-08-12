//
//  FetchTodosUseCase.swift
//  TodoList
//
//  Created by Роман Мошковцев on 12.8.2026.
//

import Combine

struct FetchTodosUseCase {
    private let repository: any TodoRepository

    init(repository: any TodoRepository) {
        self.repository = repository
    }

    func execute() -> AnyPublisher<[Todo], Error> {
        repository.fetchTodos()
    }
}
