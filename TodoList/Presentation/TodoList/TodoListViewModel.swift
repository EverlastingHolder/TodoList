//
//  TodoListViewModel.swift
//  TodoList
//
//  Created by Роман Мошковцев on 12.8.2026.
//

import Combine
import Foundation

@MainActor
final class TodoListViewModel {
    @Published private(set) var todos: [Todo] = []
    @Published private(set) var errorMessage: String?

    private let fetchTodosUseCase: FetchTodosUseCase
    private var cancellables = Set<AnyCancellable>()

    init(fetchTodosUseCase: FetchTodosUseCase) {
        self.fetchTodosUseCase = fetchTodosUseCase
    }

    func loadTodos() {
        fetchTodosUseCase.execute()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                if case let .failure(error) = completion {
                    self?.errorMessage = error.localizedDescription
                }
            } receiveValue: { [weak self] todos in
                self?.todos = todos
            }
            .store(in: &cancellables)
    }
}
