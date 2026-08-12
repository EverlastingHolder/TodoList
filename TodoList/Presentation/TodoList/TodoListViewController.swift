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
        tableView.delegate = self
        tableView.register(
            TodoTableViewCell.self,
            forCellReuseIdentifier: TodoTableViewCell.reuseIdentifier
        )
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

        viewModel.$errorMessage
            .compactMap { $0 }
            .receive(on: DispatchQueue.main)
            .sink { [weak self] message in
                self?.showError(message)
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

    func showError(_ message: String) {
        let alert = UIAlertController(
            title: "Не удалось выполнить действие",
            message: message,
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "ОК", style: .default))
        present(alert, animated: true)
    }
}

extension TodoListViewController: UITableViewDataSource {
    func numberOfSections(in tableView: UITableView) -> Int {
        viewModel.sections.count
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        viewModel.sections[section].todos.count
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        viewModel.sections[section].status.sectionTitle
    }

    func tableView(
        _ tableView: UITableView,
        cellForRowAt indexPath: IndexPath
    ) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(
            withIdentifier: TodoTableViewCell.reuseIdentifier,
            for: indexPath
        ) as? TodoTableViewCell else {
            return UITableViewCell()
        }

        let todo = viewModel.sections[indexPath.section].todos[indexPath.row]
        cell.configure(
            with: todo,
            dateText: Self.dateFormatter.string(from: todo.createdAt),
            onStart: { [weak self] in
                self?.viewModel.startTodo(todo)
            },
            onComplete: { [weak self] in
                self?.viewModel.completeTodo(todo)
            }
        )

        return cell
    }
}

extension TodoListViewController: UITableViewDelegate {
    func tableView(
        _ tableView: UITableView,
        trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath
    ) -> UISwipeActionsConfiguration? {
        let todo = viewModel.sections[indexPath.section].todos[indexPath.row]

        guard todo.canDelete else {
            return nil
        }

        let deleteAction = UIContextualAction(
            style: .destructive,
            title: "Удалить"
        ) { [weak self] _, _, completion in
            guard let self else {
                completion(false)
                return
            }

            viewModel.deleteTodo(todo, completion: completion)
        }
        deleteAction.image = UIImage(systemName: "trash.fill")

        let configuration = UISwipeActionsConfiguration(actions: [deleteAction])
        configuration.performsFirstActionWithFullSwipe = false
        return configuration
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
