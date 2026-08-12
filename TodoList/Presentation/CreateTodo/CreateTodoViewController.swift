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

    private let rootStackView = UIStackView()
    private let scrollView = UIScrollView()
    private let contentView = UIView()
    private let contentStackView = UIStackView()
    private let titleSectionLabel = UILabel()
    private let titleCardView = UIView()
    private let shortDescriptionTextField = UITextField()
    private let descriptionSectionLabel = UILabel()
    private let descriptionCardView = UIView()
    private let fullDescriptionTextView = UITextView()
    private let fullDescriptionPlaceholderLabel = UILabel()
    private let actionContainerView = UIView()
    private let actionSeparatorView = UIView()
    private let saveButton = UIButton(type: .system)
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

        configureKeyboardDismissal()
        configureAppearance()
        configureHierarchy()
        configureConstraints()
    }

    func configureKeyboardDismissal() {
        let tapGestureRecognizer = UITapGestureRecognizer(
            target: self,
            action: #selector(dismissKeyboard)
        )
        tapGestureRecognizer.cancelsTouchesInView = false
        tapGestureRecognizer.delegate = self
        view.addGestureRecognizer(tapGestureRecognizer)
    }

    func configureAppearance() {
        rootStackView.axis = .vertical

        contentStackView.axis = .vertical
        contentStackView.spacing = 0

        configureSectionLabel(titleSectionLabel, text: "НАЗВАНИЕ")
        configureCard(titleCardView)

        shortDescriptionTextField.placeholder = "Что нужно сделать?"
        shortDescriptionTextField.borderStyle = .none
        shortDescriptionTextField.font = .preferredFont(forTextStyle: .body)
        shortDescriptionTextField.adjustsFontForContentSizeCategory = true
        shortDescriptionTextField.clearButtonMode = .whileEditing
        shortDescriptionTextField.returnKeyType = .next
        shortDescriptionTextField.addTarget(
            self,
            action: #selector(shortDescriptionChanged),
            for: .editingChanged
        )
        shortDescriptionTextField.delegate = self

        configureSectionLabel(descriptionSectionLabel, text: "ОПИСАНИЕ")
        configureCard(descriptionCardView)

        fullDescriptionTextView.backgroundColor = .clear
        fullDescriptionTextView.font = .preferredFont(forTextStyle: .body)
        fullDescriptionTextView.adjustsFontForContentSizeCategory = true
        fullDescriptionTextView.textContainerInset = UIEdgeInsets(
            top: 0,
            left: 0,
            bottom: 0,
            right: 0
        )
        fullDescriptionTextView.textContainer.lineFragmentPadding = 0
        fullDescriptionTextView.delegate = self

        fullDescriptionPlaceholderLabel.text = "Добавьте подробности"
        fullDescriptionPlaceholderLabel.font = .preferredFont(forTextStyle: .body)
        fullDescriptionPlaceholderLabel.adjustsFontForContentSizeCategory = true
        fullDescriptionPlaceholderLabel.textColor = .placeholderText

        actionContainerView.backgroundColor = .systemGroupedBackground
        actionSeparatorView.backgroundColor = .separator

        var configuration = UIButton.Configuration.filled()
        configuration.title = "Создать задачу"
        configuration.cornerStyle = .large
        configuration.baseBackgroundColor = .systemBlue
        saveButton.configuration = configuration
        saveButton.addTarget(self, action: #selector(saveTodo), for: .touchUpInside)
    }

    func configureHierarchy() {
        view.addSubview(rootStackView)
        rootStackView.addArrangedSubview(scrollView)
        rootStackView.addArrangedSubview(actionContainerView)
        scrollView.addSubview(contentView)
        contentView.addSubview(contentStackView)
        contentStackView.addArrangedSubview(titleSectionLabel)
        contentStackView.setCustomSpacing(8, after: titleSectionLabel)
        contentStackView.addArrangedSubview(titleCardView)
        contentStackView.setCustomSpacing(24, after: titleCardView)
        contentStackView.addArrangedSubview(descriptionSectionLabel)
        contentStackView.setCustomSpacing(8, after: descriptionSectionLabel)
        contentStackView.addArrangedSubview(descriptionCardView)

        titleCardView.addSubview(shortDescriptionTextField)
        descriptionCardView.addSubview(fullDescriptionTextView)
        fullDescriptionTextView.addSubview(fullDescriptionPlaceholderLabel)
        actionContainerView.addSubview(actionSeparatorView)
        actionContainerView.addSubview(saveButton)
    }

    func configureConstraints() {
        rootStackView.snp.makeConstraints { make in
            make.top.horizontalEdges.equalTo(view.safeAreaLayoutGuide)
            make.bottom.equalTo(view.keyboardLayoutGuide.snp.top)
        }
        contentView.snp.makeConstraints { make in
            make.edges.equalTo(scrollView.contentLayoutGuide)
            make.width.equalTo(scrollView.frameLayoutGuide)
        }
        contentStackView.snp.makeConstraints { make in
            make.top.equalToSuperview().offset(18)
            make.horizontalEdges.equalToSuperview().inset(16)
            make.bottom.equalToSuperview().inset(24)
        }
        shortDescriptionTextField.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(16)
            make.height.greaterThanOrEqualTo(24)
        }
        fullDescriptionTextView.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(16)
            make.height.equalTo(150)
        }
        fullDescriptionPlaceholderLabel.snp.makeConstraints { make in
            make.top.leading.equalToSuperview()
            make.trailing.lessThanOrEqualToSuperview()
        }
        actionSeparatorView.snp.makeConstraints { make in
            make.top.horizontalEdges.equalToSuperview()
            make.height.equalTo(1 / traitCollection.displayScale)
        }
        saveButton.snp.makeConstraints { make in
            make.top.equalToSuperview().offset(10)
            make.horizontalEdges.equalToSuperview().inset(16)
            make.bottom.equalToSuperview().inset(16)
            make.height.greaterThanOrEqualTo(50)
        }
    }

    func configureSectionLabel(_ label: UILabel, text: String) {
        label.text = text
        label.font = .preferredFont(forTextStyle: .caption1)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .secondaryLabel
    }

    func configureCard(_ cardView: UIView) {
        cardView.backgroundColor = .secondarySystemGroupedBackground
        cardView.layer.cornerRadius = 14
        cardView.layer.cornerCurve = .continuous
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
        saveButton.configuration?.showsActivityIndicator = isSaving
        updateSaveButtonState()
    }

    func updateSaveButtonState() {
        let text = shortDescriptionTextField.text ?? ""
        saveButton.isEnabled = !viewModel.isSaving && !text.trimmingCharacters(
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

    @objc func dismissKeyboard() {
        view.endEditing(true)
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

extension CreateTodoViewController: UIGestureRecognizerDelegate {
    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldReceive touch: UITouch
    ) -> Bool {
        guard let touchedView = touch.view else {
            return true
        }

        return !touchedView.isDescendant(of: shortDescriptionTextField)
            && !touchedView.isDescendant(of: fullDescriptionTextView)
            && !touchedView.isDescendant(of: saveButton)
    }
}
