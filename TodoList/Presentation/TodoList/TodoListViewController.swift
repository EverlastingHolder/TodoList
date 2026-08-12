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
    private lazy var editListButtonItem = UIBarButtonItem(
        title: "Править",
        style: .plain,
        target: self,
        action: #selector(editListButtonTapped)
    )
    private lazy var addTodoButtonItem = UIBarButtonItem(
        barButtonSystemItem: .add,
        target: self,
        action: #selector(addTodoButtonTapped)
    )
    private lazy var deleteSelectedButtonItem: UIBarButtonItem = {
        let item = UIBarButtonItem(
            title: "Удалить",
            style: .plain,
            target: self,
            action: #selector(deleteSelectedTodos)
        )
        item.tintColor = .systemRed
        item.isEnabled = false
        return item
    }()
    private var isDeletingTodos = false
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
        navigationItem.rightBarButtonItem = addTodoButtonItem

        tableView.dataSource = self
        tableView.delegate = self
        tableView.allowsMultipleSelectionDuringEditing = true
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
        navigationItem.leftBarButtonItem = isEmpty ? nil : editListButtonItem
        tableView.reloadData()
        editListButtonItem.isEnabled = !isDeletingTodos
        updateDeleteButton()
    }

    func setListEditing(_ isEditing: Bool, animated: Bool) {
        tableView.setEditing(isEditing, animated: animated)
        tableView.visibleCells
            .compactMap { $0 as? TodoTableViewCell }
            .forEach { $0.setBatchEditing(isEditing) }
        tableView.beginUpdates()
        tableView.endUpdates()
        editListButtonItem.title = isEditing ? "Готово" : "Править"
        navigationItem.rightBarButtonItem = isEditing
            ? deleteSelectedButtonItem
            : addTodoButtonItem
        updateDeleteButton()
    }

    func updateDeleteButton() {
        let selectedCount = tableView.indexPathsForSelectedRows?
            .compactMap(todo(at:))
            .filter(\.canDelete)
            .count ?? 0
        deleteSelectedButtonItem.title = selectedCount == 0
            ? "Удалить"
            : "Удалить (\(selectedCount))"
        deleteSelectedButtonItem.isEnabled = selectedCount > 0 && !isDeletingTodos
    }

    func todo(at indexPath: IndexPath) -> Todo? {
        guard viewModel.sections.indices.contains(indexPath.section) else {
            return nil
        }

        let todos = viewModel.sections[indexPath.section].todos
        guard todos.indices.contains(indexPath.row) else {
            return nil
        }

        return todos[indexPath.row]
    }

    @objc func editListButtonTapped() {
        setListEditing(!tableView.isEditing, animated: true)
    }

    @objc func addTodoButtonTapped() {
        delegate?.todoListViewControllerDidRequestCreateTodo(self)
    }

    @objc func deleteSelectedTodos() {
        let selectedTodos = tableView.indexPathsForSelectedRows?
            .compactMap(todo(at:))
            .filter(\.canDelete) ?? []

        guard !selectedTodos.isEmpty else {
            return
        }

        isDeletingTodos = true
        reloadTodos()
        viewModel.deleteTodos(selectedTodos) { [weak self] isDeleted in
            guard let self else {
                return
            }

            isDeletingTodos = false
            reloadTodos()

            if isDeleted {
                setListEditing(false, animated: true)
            }
        }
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
        cell.setBatchEditing(tableView.isEditing)

        return cell
    }

    func tableView(_ tableView: UITableView, canEditRowAt indexPath: IndexPath) -> Bool {
        todo(at: indexPath)?.canDelete == true
    }
}

extension TodoListViewController: UITableViewDelegate {
    func tableView(
        _ tableView: UITableView,
        willSelectRowAt indexPath: IndexPath
    ) -> IndexPath? {
        guard tableView.isEditing else {
            return indexPath
        }

        return todo(at: indexPath)?.canDelete == true ? indexPath : nil
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        guard !tableView.isEditing else {
            updateDeleteButton()
            return
        }

        tableView.deselectRow(at: indexPath, animated: true)
        let todo = viewModel.sections[indexPath.section].todos[indexPath.row]
        delegate?.todoListViewController(self, didSelect: todo)
    }

    func tableView(_ tableView: UITableView, didDeselectRowAt indexPath: IndexPath) {
        guard tableView.isEditing else {
            return
        }

        updateDeleteButton()
    }

    func tableView(
        _ tableView: UITableView,
        editingStyleForRowAt indexPath: IndexPath
    ) -> UITableViewCell.EditingStyle {
        .none
    }

    func tableView(
        _ tableView: UITableView,
        shouldIndentWhileEditingRowAt indexPath: IndexPath
    ) -> Bool {
        false
    }

    func tableView(
        _ tableView: UITableView,
        trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath
    ) -> UISwipeActionsConfiguration? {
        guard
            !tableView.isEditing,
            let todo = todo(at: indexPath),
            todo.canDelete
        else {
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
