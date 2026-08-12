//
//  Todo.swift
//  TodoList
//
//  Created by Роман Мошковцев on 12.8.2026.
//

import Foundation

struct Todo: Equatable, Identifiable {
    let id: UUID
    let title: String
    let isCompleted: Bool
    let createdAt: Date
}
