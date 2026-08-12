//
//  TodoListViewController.swift
//  TodoList
//
//  Created by Роман Мошковцев on 12.8.2026.
//

import Combine
import SnapKit
import UIKit

@MainActor
protocol TodoListViewControllerDelegate: AnyObject {
    func todoListViewControllerDidRequestCreateTodo(_ viewController: TodoListViewController)
    func todoListViewController(
        _ viewController: TodoListViewController,
        didSelect todo: Todo
    )
    func todoListViewController(
        _ viewController: TodoListViewController,
        didRequestShowError message: String
    )
}

@MainActor
final class TodoListViewController: UIViewController {
    weak var delegate: (any TodoListViewControllerDelegate)?

    private let viewModel: TodoListViewModel
    private let tableView = UITableView(frame: .zero, style: .grouped)
    private let emptyView = TodoListEmptyView()
    private var cancellables = Set<AnyCancellable>()

    init(viewModel: TodoListViewModel) {
        self.viewModel = viewModel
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
        view.backgroundColor = .systemGroupedBackground
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            systemItem: .add,
            primaryAction: UIAction { [weak self] _ in
                guard let self else {
                    return
                }

                delegate?.todoListViewControllerDidRequestCreateTodo(self)
            }
        )

        tableView.dataSource = self
        tableView.delegate = self
        tableView.backgroundColor = .systemGroupedBackground
        tableView.separatorStyle = .none
        tableView.contentInsetAdjustmentBehavior = .always
        tableView.contentInset.bottom = 16
        tableView.verticalScrollIndicatorInsets.bottom = 16
        tableView.sectionFooterHeight = 8
        tableView.estimatedRowHeight = 140
        tableView.rowHeight = UITableView.automaticDimension
        tableView.register(
            TodoTableViewCell.self,
            forCellReuseIdentifier: TodoTableViewCell.reuseIdentifier
        )
        view.addSubview(tableView)

        tableView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
    }

    func bindViewModel() {
        viewModel.$todos
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.reloadTodos()
            }
            .store(in: &cancellables)

        viewModel.$errorMessage
            .compactMap { $0 }
            .receive(on: DispatchQueue.main)
            .sink { [weak self] message in
                guard let self else {
                    return
                }

                delegate?.todoListViewController(self, didRequestShowError: message)
            }
            .store(in: &cancellables)
    }

    func reloadTodos() {
        let isEmpty = viewModel.todos.isEmpty
        tableView.backgroundView = isEmpty ? emptyView : nil
        tableView.reloadData()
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
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let todo = viewModel.sections[indexPath.section].todos[indexPath.row]
        delegate?.todoListViewController(self, didSelect: todo)
    }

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
