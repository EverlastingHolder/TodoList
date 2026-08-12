//
//  CreateTodoViewModel.swift
//  TodoList
//
//  Created by Роман Мошковцев on 12.8.2026.
//

import Combine
import Foundation

@MainActor
final class CreateTodoViewModel {
    @Published private(set) var createdTodo: Todo?
    @Published private(set) var errorMessage: String?
    @Published private(set) var isSaving = false

    private let createTodoUseCase: CreateTodoUseCase
    private var cancellables = Set<AnyCancellable>()

    init(createTodoUseCase: CreateTodoUseCase) {
        self.createTodoUseCase = createTodoUseCase
    }

    func createTodo(shortDescription: String, fullDescription: String) {
        guard !isSaving else {
            return
        }

        isSaving = true
        errorMessage = nil

        createTodoUseCase.execute(
            shortDescription: shortDescription,
            fullDescription: fullDescription
        )
        .receive(on: DispatchQueue.main)
        .sink { [weak self] completion in
            guard let self else {
                return
            }

            isSaving = false

            if case let .failure(error) = completion {
                errorMessage = error.localizedDescription
            }
        } receiveValue: { [weak self] todo in
            self?.createdTodo = todo
        }
        .store(in: &cancellables)
    }
}
