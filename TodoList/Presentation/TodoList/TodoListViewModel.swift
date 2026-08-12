//
//  TodoListViewModel.swift
//  TodoList
//
//  Created by Роман Мошковцев on 12.8.2026.
//

import Combine
import Foundation

struct TodoListSection {
    let status: Todo.Status
    let todos: [Todo]
}

@MainActor
final class TodoListViewModel {
    @Published private(set) var todos: [Todo] = []
    @Published private(set) var errorMessage: String?

    private let fetchTodosUseCase: FetchTodosUseCase
    private let updateTodoStatusUseCase: UpdateTodoStatusUseCase
    private let deleteTodoUseCase: DeleteTodoUseCase
    private let todoListUpdates: any TodoListUpdatesHandling
    private var processingTodoIDs = Set<UUID>()
    private var cancellables = Set<AnyCancellable>()

    var sections: [TodoListSection] {
        Todo.Status.allCases.compactMap { status in
            let todos = todos.filter { $0.status == status }
            return todos.isEmpty ? nil : TodoListSection(status: status, todos: todos)
        }
    }

    init(
        fetchTodosUseCase: FetchTodosUseCase,
        updateTodoStatusUseCase: UpdateTodoStatusUseCase,
        deleteTodoUseCase: DeleteTodoUseCase,
        todoListUpdates: any TodoListUpdatesHandling
    ) {
        self.fetchTodosUseCase = fetchTodosUseCase
        self.updateTodoStatusUseCase = updateTodoStatusUseCase
        self.deleteTodoUseCase = deleteTodoUseCase
        self.todoListUpdates = todoListUpdates
        bindTodoListUpdates()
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

    func startTodo(_ todo: Todo) {
        updateStatus(of: todo, to: .inProgress)
    }

    func completeTodo(_ todo: Todo) {
        updateStatus(of: todo, to: .completed)
    }

    func deleteTodo(_ todo: Todo, completion: @escaping (Bool) -> Void) {
        deleteTodos([todo], completion: completion)
    }

    func deleteTodos(_ todos: [Todo], completion: @escaping (Bool) -> Void) {
        guard !todos.isEmpty else {
            completion(false)
            return
        }

        guard let publishers = makeDeletePublishers(for: todos) else {
            completion(false)
            return
        }

        Publishers.MergeMany(publishers)
            .collect()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] results in
                guard let self else {
                    completion(false)
                    return
                }

                processingTodoIDs.subtract(todos.map(\.id))
                let failedResults = results.compactMap { result -> Error? in
                    if case let .failure(error) = result {
                        return error
                    }

                    return nil
                }

                results.forEach { result in
                    if case let .success(id) = result {
                        self.todoListUpdates.send(.deleted(id))
                    }
                }

                errorMessage = failedResults.first?.localizedDescription
                completion(failedResults.isEmpty)
            }
            .store(in: &cancellables)
    }
}

private extension TodoListViewModel {
    enum DeleteResult {
        case success(UUID)
        case failure(any Error)
    }

    func makeDeletePublishers(
        for todos: [Todo]
    ) -> [AnyPublisher<DeleteResult, Never>]? {
        let ids = Set(todos.map(\.id))

        guard ids.count == todos.count, ids.isDisjoint(with: processingTodoIDs) else {
            return nil
        }

        processingTodoIDs.formUnion(ids)
        return todos.map { todo in
            deleteTodoUseCase.execute(todo: todo)
                .map { DeleteResult.success(todo.id) }
                .catch { Just(DeleteResult.failure($0)) }
                .eraseToAnyPublisher()
        }
    }

    func updateStatus(
        of todo: Todo,
        to newStatus: Todo.Status
    ) {
        guard beginProcessing(todo) else {
            return
        }

        updateTodoStatusUseCase.execute(todo: todo, newStatus: newStatus)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] result in
                guard let self else {
                    return
                }

                processingTodoIDs.remove(todo.id)

                if case let .failure(error) = result {
                    errorMessage = error.localizedDescription
                }
            } receiveValue: { [weak self] updatedTodo in
                self?.todoListUpdates.send(.updated(updatedTodo))
            }
            .store(in: &cancellables)
    }

    func beginProcessing(_ todo: Todo) -> Bool {
        processingTodoIDs.insert(todo.id).inserted
    }

    func replaceTodo(_ updatedTodo: Todo) {
        guard let index = todos.firstIndex(where: { $0.id == updatedTodo.id }) else {
            todos.insert(updatedTodo, at: 0)
            return
        }

        todos[index] = updatedTodo
    }

    func bindTodoListUpdates() {
        todoListUpdates.publisher
            .sink { [weak self] event in
                guard let self else {
                    return
                }

                switch event {
                case let .created(todo):
                    guard !todos.contains(where: { $0.id == todo.id }) else {
                        return
                    }

                    todos.insert(todo, at: 0)
                case let .updated(todo):
                    replaceTodo(todo)
                case let .deleted(id):
                    todos.removeAll { $0.id == id }
                }
            }
            .store(in: &cancellables)
    }
}
