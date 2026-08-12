//
//  TodoRepository.swift
//  TodoList
//
//  Created by Роман Мошковцев on 12.8.2026.
//

import Combine
import Foundation

protocol TodoRepository {
    func fetchTodos() -> AnyPublisher<[Todo], Error>
    func createTodo(_ todo: Todo) -> AnyPublisher<Todo, Error>
    func updateTodo(_ todo: Todo) -> AnyPublisher<Todo, Error>
    func deleteTodo(id: UUID) -> AnyPublisher<Void, Error>
}
