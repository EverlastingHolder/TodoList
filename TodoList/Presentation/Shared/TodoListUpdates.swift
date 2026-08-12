//
//  TodoListUpdates.swift
//  TodoList
//
//  Created by Роман Мошковцев on 12.8.2026.
//

import Combine
import Foundation

enum TodoListUpdate {
    case created(Todo)
    case updated(Todo)
    case deleted(UUID)
}

@MainActor
protocol TodoListUpdatesObserving: AnyObject {
    var publisher: AnyPublisher<TodoListUpdate, Never> { get }
}

@MainActor
protocol TodoListUpdatesSending: AnyObject {
    func send(_ update: TodoListUpdate)
}

@MainActor
protocol TodoListUpdatesHandling: TodoListUpdatesObserving, TodoListUpdatesSending {}

@MainActor
final class TodoListUpdates: TodoListUpdatesHandling {
    private let subject = PassthroughSubject<TodoListUpdate, Never>()

    var publisher: AnyPublisher<TodoListUpdate, Never> {
        subject.eraseToAnyPublisher()
    }

    func send(_ update: TodoListUpdate) {
        subject.send(update)
    }
}
