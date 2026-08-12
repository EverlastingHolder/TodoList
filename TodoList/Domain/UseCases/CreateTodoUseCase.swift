//
//  CreateTodoUseCase.swift
//  TodoList
//
//  Created by Роман Мошковцев on 12.8.2026.
//

import Combine
import Foundation

struct CreateTodoUseCase {
    private let repository: any TodoRepository
    private let makeID: () -> UUID
    private let currentDate: () -> Date

    init(
        repository: any TodoRepository,
        makeID: @escaping () -> UUID = UUID.init,
        currentDate: @escaping () -> Date = Date.init
    ) {
        self.repository = repository
        self.makeID = makeID
        self.currentDate = currentDate
    }

    func execute(
        shortDescription: String,
        fullDescription: String
    ) -> AnyPublisher<Todo, Error> {
        let trimmedShortDescription = shortDescription.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmedShortDescription.isEmpty else {
            return Fail(error: TodoError.emptyShortDescription)
                .eraseToAnyPublisher()
        }

        let todo = Todo(
            id: makeID(),
            shortDescription: trimmedShortDescription,
            fullDescription: fullDescription.trimmingCharacters(in: .whitespacesAndNewlines),
            status: .new,
            createdAt: currentDate()
        )

        return repository.createTodo(todo)
    }
}
