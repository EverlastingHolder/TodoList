//
//  TodoStatus+Presentation.swift
//  TodoList
//
//  Created by Роман Мошковцев on 12.8.2026.
//

import UIKit

extension Todo.Status {
    var title: String {
        switch self {
        case .new:
            "Новая"
        case .inProgress:
            "В работе"
        case .completed:
            "Выполнена"
        }
    }

    var sectionTitle: String {
        switch self {
        case .new:
            "Новые"
        case .inProgress:
            "В работе"
        case .completed:
            "Выполненные"
        }
    }

    var symbolName: String {
        switch self {
        case .new:
            "circle"
        case .inProgress:
            "clock.fill"
        case .completed:
            "checkmark.circle.fill"
        }
    }

    var tintColor: UIColor {
        switch self {
        case .new:
            .systemBlue
        case .inProgress:
            .systemOrange
        case .completed:
            .systemGreen
        }
    }
}
