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
                    let request: NSFetchRequest<TodoItem> = TodoItem.fetchRequest()
                    request.sortDescriptors = [NSSortDescriptor(key: "createdAt", ascending: false)]

                    do {
                        let todos = try managedObjectContext.fetch(request).compactMap(Self.makeTodo)
                        promise(.success(todos))
                    } catch {
                        promise(.failure(error))
                    }
                }
            }
        }
        .eraseToAnyPublisher()
    }

    func createTodo(_ todo: Todo) -> AnyPublisher<Todo, Error> {
        Deferred { [managedObjectContext] in
            Future { promise in
                managedObjectContext.perform {
                    do {
                        let todoItem = TodoItem(context: managedObjectContext)
                        Self.apply(todo, to: todoItem)
                        try managedObjectContext.save()
                        promise(.success(todo))
                    } catch {
                        managedObjectContext.rollback()
                        promise(.failure(error))
                    }
                }
            }
        }
        .eraseToAnyPublisher()
    }

    func updateTodo(_ todo: Todo) -> AnyPublisher<Todo, Error> {
        Deferred { [managedObjectContext] in
            Future { promise in
                managedObjectContext.perform {
                    do {
                        let todoItem = try Self.fetchTodoItem(
                            id: todo.id,
                            in: managedObjectContext
                        )
                        Self.apply(todo, to: todoItem)
                        try managedObjectContext.save()
                        promise(.success(todo))
                    } catch {
                        managedObjectContext.rollback()
                        promise(.failure(error))
                    }
                }
            }
        }
        .eraseToAnyPublisher()
    }

    func deleteTodo(id: UUID) -> AnyPublisher<Void, Error> {
        Deferred { [managedObjectContext] in
            Future { promise in
                managedObjectContext.perform {
                    do {
                        let todoItem = try Self.fetchTodoItem(
                            id: id,
                            in: managedObjectContext
                        )
                        managedObjectContext.delete(todoItem)
                        try managedObjectContext.save()
                        promise(.success(()))
                    } catch {
                        managedObjectContext.rollback()
                        promise(.failure(error))
                    }
                }
            }
        }
        .eraseToAnyPublisher()
    }
}

private extension CoreDataTodoRepository {
    static func makeTodo(todoItem: TodoItem) -> Todo? {
        guard
            let id = todoItem.id,
            let shortDescription = todoItem.shortDescription,
            let statusRawValue = todoItem.statusRawValue,
            let status = Todo.Status(rawValue: statusRawValue),
            let createdAt = todoItem.createdAt
        else {
            return nil
        }

        return Todo(
            id: id,
            shortDescription: shortDescription,
            fullDescription: todoItem.fullDescription ?? "",
            status: status,
            createdAt: createdAt
        )
    }

    static func apply(_ todo: Todo, to todoItem: TodoItem) {
        todoItem.id = todo.id
        todoItem.shortDescription = todo.shortDescription
        todoItem.fullDescription = todo.fullDescription
        todoItem.statusRawValue = todo.status.rawValue
        todoItem.createdAt = todo.createdAt
    }

    static func fetchTodoItem(
        id: UUID,
        in context: NSManagedObjectContext
    ) throws -> TodoItem {
        let request: NSFetchRequest<TodoItem> = TodoItem.fetchRequest()
        request.fetchLimit = 1
        request.predicate = NSPredicate(format: "id == %@", id as CVarArg)

        guard let todoItem = try context.fetch(request).first else {
            throw TodoError.todoNotFound
        }

        return todoItem
    }
}
