//
//  CreateTodoViewController.swift
//  TodoList
//
//  Created by Роман Мошковцев on 12.8.2026.
//

import Combine
import SnapKit
import UIKit

@MainActor
protocol CreateTodoViewControllerDelegate: AnyObject {
    func createTodoViewControllerDidCancel(_ viewController: CreateTodoViewController)
    func createTodoViewController(_ viewController: CreateTodoViewController, didCreate todo: Todo)
    func createTodoViewController(
        _ viewController: CreateTodoViewController,
        didRequestShowError message: String
    )
}

@MainActor
final class CreateTodoViewController: UIViewController {
    weak var delegate: (any CreateTodoViewControllerDelegate)?

    private let viewModel: CreateTodoViewModel

    private let scrollView = UIScrollView()
    private let contentView = UIView()
    private let stackView = UIStackView()
    private let shortDescriptionTextField = UITextField()
    private let fullDescriptionTextView = UITextView()
    private let fullDescriptionPlaceholderLabel = UILabel()
    private lazy var saveButton = UIBarButtonItem(
        title: "Сохранить",
        style: .prominent,
        target: self,
        action: #selector(saveTodo)
    )
    private var cancellables = Set<AnyCancellable>()

    init(viewModel: CreateTodoViewModel) {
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
        updateSaveButtonState()
    }
}

private extension CreateTodoViewController {
    func configureView() {
        title = "Новая задача"
        view.backgroundColor = .systemGroupedBackground
        navigationItem.leftBarButtonItem = UIBarButtonItem(
            title: "Отмена",
            style: .plain,
            target: self,
            action: #selector(cancel)
        )
        navigationItem.rightBarButtonItem = saveButton

        configureFields()
        configureLayout()
    }

    func configureFields() {
        stackView.axis = .vertical
        stackView.spacing = 12

        shortDescriptionTextField.placeholder = "Краткое описание"
        shortDescriptionTextField.borderStyle = .roundedRect
        shortDescriptionTextField.clearButtonMode = .whileEditing
        shortDescriptionTextField.returnKeyType = .next
        shortDescriptionTextField.addTarget(
            self,
            action: #selector(shortDescriptionChanged),
            for: .editingChanged
        )
        shortDescriptionTextField.delegate = self

        fullDescriptionTextView.backgroundColor = .secondarySystemGroupedBackground
        fullDescriptionTextView.font = .preferredFont(forTextStyle: .body)
        fullDescriptionTextView.layer.cornerRadius = 10
        fullDescriptionTextView.textContainerInset = UIEdgeInsets(
            top: 12,
            left: 8,
            bottom: 12,
            right: 8
        )
        fullDescriptionTextView.delegate = self

        fullDescriptionPlaceholderLabel.text = "Полное описание"
        fullDescriptionPlaceholderLabel.font = .preferredFont(forTextStyle: .body)
        fullDescriptionPlaceholderLabel.textColor = .placeholderText
    }

    func configureLayout() {
        view.addSubview(scrollView)
        scrollView.addSubview(contentView)
        contentView.addSubview(stackView)
        stackView.addArrangedSubview(makeSectionTitle("Краткое описание"))
        stackView.addArrangedSubview(shortDescriptionTextField)
        stackView.setCustomSpacing(24, after: shortDescriptionTextField)
        stackView.addArrangedSubview(makeSectionTitle("Полное описание"))
        stackView.addArrangedSubview(fullDescriptionTextView)
        fullDescriptionTextView.addSubview(fullDescriptionPlaceholderLabel)

        scrollView.snp.makeConstraints { make in
            make.edges.equalTo(view.safeAreaLayoutGuide)
        }

        contentView.snp.makeConstraints { make in
            make.edges.equalTo(scrollView.contentLayoutGuide)
            make.width.equalTo(scrollView.frameLayoutGuide)
        }

        stackView.snp.makeConstraints { make in
            make.top.equalToSuperview().offset(24)
            make.horizontalEdges.equalToSuperview().inset(20)
            make.bottom.equalToSuperview().inset(24)
        }

        shortDescriptionTextField.snp.makeConstraints { make in
            make.height.equalTo(44)
        }

        fullDescriptionTextView.snp.makeConstraints { make in
            make.height.equalTo(180)
        }

        fullDescriptionPlaceholderLabel.snp.makeConstraints { make in
            make.top.equalToSuperview().offset(12)
            make.leading.equalToSuperview().offset(13)
            make.trailing.lessThanOrEqualToSuperview().inset(8)
        }
    }

    func makeSectionTitle(_ text: String) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = .preferredFont(forTextStyle: .headline)
        return label
    }

    func bindViewModel() {
        viewModel.$isSaving
            .receive(on: DispatchQueue.main)
            .sink { [weak self] isSaving in
                self?.setSaving(isSaving)
            }
            .store(in: &cancellables)

        viewModel.$createdTodo
            .compactMap { $0 }
            .receive(on: DispatchQueue.main)
            .sink { [weak self] todo in
                guard let self else {
                    return
                }

                delegate?.createTodoViewController(self, didCreate: todo)
            }
            .store(in: &cancellables)

        viewModel.$errorMessage
            .compactMap { $0 }
            .receive(on: DispatchQueue.main)
            .sink { [weak self] message in
                guard let self else {
                    return
                }

                delegate?.createTodoViewController(self, didRequestShowError: message)
            }
            .store(in: &cancellables)
    }

    func setSaving(_ isSaving: Bool) {
        navigationItem.leftBarButtonItem?.isEnabled = !isSaving
        shortDescriptionTextField.isEnabled = !isSaving
        fullDescriptionTextView.isEditable = !isSaving

        if isSaving {
            navigationItem.rightBarButtonItem = UIBarButtonItem(
                customView: UIActivityIndicatorView.running
            )
        } else {
            navigationItem.rightBarButtonItem = saveButton
            updateSaveButtonState()
        }
    }

    func updateSaveButtonState() {
        let text = shortDescriptionTextField.text ?? ""
        saveButton.isEnabled = !text.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).isEmpty
    }

    @objc func shortDescriptionChanged() {
        updateSaveButtonState()
    }

    @objc func saveTodo() {
        view.endEditing(true)
        viewModel.createTodo(
            shortDescription: shortDescriptionTextField.text ?? "",
            fullDescription: fullDescriptionTextView.text
        )
    }

    @objc func cancel() {
        delegate?.createTodoViewControllerDidCancel(self)
    }
}

extension CreateTodoViewController: UITextFieldDelegate {
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        fullDescriptionTextView.becomeFirstResponder()
        return true
    }
}

extension CreateTodoViewController: UITextViewDelegate {
    func textViewDidChange(_ textView: UITextView) {
        fullDescriptionPlaceholderLabel.isHidden = !textView.text.isEmpty
    }
}

private extension UIActivityIndicatorView {
    static var running: UIActivityIndicatorView {
        let indicator = UIActivityIndicatorView(style: .medium)
        indicator.startAnimating()
        return indicator
    }
}
