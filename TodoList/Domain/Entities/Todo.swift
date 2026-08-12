//
//  Todo.swift
//  TodoList
//
//  Created by Роман Мошковцев on 12.8.2026.
//

import Foundation

struct Todo: Equatable, Identifiable, Sendable {
    enum Status: String, CaseIterable, Sendable {
        case new
        case inProgress
        case completed
    }

    let id: UUID
    let shortDescription: String
    let fullDescription: String
    let status: Status
    let createdAt: Date

    var canStart: Bool {
        status == .new
    }

    var canComplete: Bool {
        status == .inProgress
    }

    var canDelete: Bool {
        status == .new
    }

    func changingStatus(to newStatus: Status) throws -> Todo {
        let isAllowed = switch (status, newStatus) {
        case (.new, .inProgress), (.inProgress, .completed):
            true
        default:
            false
        }

        guard isAllowed else {
            throw TodoError.invalidStatusTransition(from: status, to: newStatus)
        }

        return Todo(
            id: id,
            shortDescription: shortDescription,
            fullDescription: fullDescription,
            status: newStatus,
            createdAt: createdAt
        )
    }
}

enum TodoError: LocalizedError, Equatable {
    case emptyShortDescription
    case invalidStatusTransition(from: Todo.Status, to: Todo.Status)
    case deletionNotAllowed(status: Todo.Status)
    case todoNotFound

    var errorDescription: String? {
        switch self {
        case .emptyShortDescription:
            "Краткое описание не может быть пустым."
        case let .invalidStatusTransition(from, to):
            "Нельзя изменить статус задачи с \(from.rawValue) на \(to.rawValue)."
        case let .deletionNotAllowed(status):
            "Задачу в статусе \(status.rawValue) нельзя удалить."
        case .todoNotFound:
            "Задача не найдена."
        }
    }
}
