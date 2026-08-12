//
//  TodoListViewController.swift
//  TodoList
//
//  Created by Роман Мошковцев on 12.8.2026.
//

import Combine
import SnapKit
import UIKit

typealias CreateTodoViewControllerFactory = (@escaping () -> Void) -> UIViewController

@MainActor
final class TodoListViewController: UIViewController {
    private let viewModel: TodoListViewModel
    private let makeCreateTodoViewController: CreateTodoViewControllerFactory
    private let tableView = UITableView(frame: .zero, style: .insetGrouped)
    private var cancellables = Set<AnyCancellable>()

    init(
        viewModel: TodoListViewModel,
        makeCreateTodoViewController: @escaping CreateTodoViewControllerFactory
    ) {
        self.viewModel = viewModel
        self.makeCreateTodoViewController = makeCreateTodoViewController
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        configureView()
        bindViewModel()
        viewModel.loadTodos()
    }
}

private extension TodoListViewController {
    func configureView() {
        title = "Задачи"
        view.backgroundColor = .systemBackground
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            systemItem: .add,
            primaryAction: UIAction { [weak self] _ in
                self?.showCreateTodo()
            }
        )

        tableView.dataSource = self
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "TodoCell")
        view.addSubview(tableView)

        tableView.snp.makeConstraints { make in
            make.edges.equalTo(view.safeAreaLayoutGuide)
        }
    }

    func bindViewModel() {
        viewModel.$todos
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.tableView.reloadData()
            }
            .store(in: &cancellables)
    }

    func showCreateTodo() {
        let createViewController = makeCreateTodoViewController { [weak self] in
            self?.viewModel.loadTodos()
        }
        let navigationController = UINavigationController(rootViewController: createViewController)
        present(navigationController, animated: true)
    }
}

extension TodoListViewController: UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        viewModel.todos.count
    }

    func tableView(
        _ tableView: UITableView,
        cellForRowAt indexPath: IndexPath
    ) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "TodoCell", for: indexPath)
        let todo = viewModel.todos[indexPath.row]
        var configuration = cell.defaultContentConfiguration()
        configuration.text = todo.shortDescription
        configuration.secondaryText = "\(todo.status.title) · \(Self.dateFormatter.string(from: todo.createdAt))"
        configuration.image = UIImage(systemName: todo.status.symbolName)
        configuration.imageProperties.tintColor = todo.status.tintColor
        cell.contentConfiguration = configuration
        cell.accessoryType = .disclosureIndicator

        return cell
    }
}

private extension TodoListViewController {
    static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.dateStyle = .short
        formatter.timeStyle = .short
        return formatter
    }()
}

private extension Todo.Status {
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
