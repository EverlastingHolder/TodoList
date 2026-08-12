//
//  CoreDataTodoRepository.swift
//  TodoList
//
//  Created by Роман Мошковцев on 12.8.2026.
//

import Combine
import CoreData

final class CoreDataTodoRepository: TodoRepository {
    private let managedObjectContext: NSManagedObjectContext

    init(managedObjectContext: NSManagedObjectContext) {
        self.managedObjectContext = managedObjectContext
    }

    func fetchTodos() -> AnyPublisher<[Todo], Error> {
        Deferred { [managedObjectContext] in
            Future { promise in
                managedObjectContext.perform {
                    let request = NSFetchRequest<NSManagedObject>(entityName: "TodoItem")
                    request.sortDescriptors = [NSSortDescriptor(key: "createdAt", ascending: false)]

                    do {
                        let todos = try managedObjectContext.fetch(request).compactMap(Todo.init)
                        promise(.success(todos))
                    } catch {
                        promise(.failure(error))
                    }
                }
            }
        }
        .eraseToAnyPublisher()
    }
}

private extension Todo {
    init?(managedObject: NSManagedObject) {
        guard
            let id = managedObject.value(forKey: "id") as? UUID,
            let title = managedObject.value(forKey: "title") as? String,
            let createdAt = managedObject.value(forKey: "createdAt") as? Date
        else {
            return nil
        }

        self.init(
            id: id,
            title: title,
            isCompleted: managedObject.value(forKey: "isCompleted") as? Bool ?? false,
            createdAt: createdAt
        )
    }
}
