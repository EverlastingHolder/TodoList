//
//  TodoRepository.swift
//  TodoList
//
//  Created by Роман Мошковцев on 12.8.2026.
//

import Combine

protocol TodoRepository {
    func fetchTodos() -> AnyPublisher<[Todo], Error>
}
