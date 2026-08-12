//
//  TodoDetailsViewController.swift
//  TodoList
//
//  Created by Роман Мошковцев on 12.8.2026.
//

import Combine
import SnapKit
import UIKit

@MainActor
protocol TodoDetailsViewControllerDelegate: AnyObject {
    func todoDetailsViewController(
        _ viewController: TodoDetailsViewController,
        didRequestShowError message: String
    )
}

@MainActor
final class TodoDetailsViewController: UIViewController {
    weak var delegate: (any TodoDetailsViewControllerDelegate)?

    private let viewModel: TodoDetailsViewModel
    private let rootStackView = UIStackView()
    private let scrollView = UIScrollView()
    private let contentView = UIView()
    private let contentStackView = UIStackView()
    private let summaryCardView = UIView()
    private let summaryStackView = UIStackView()
    private let metadataStackView = UIStackView()
    private let statusView = UIView()
    private let statusStackView = UIStackView()
    private let statusImageView = UIImageView()
    private let statusLabel = UILabel()
    private let dateLabel = UILabel()
    private let titleLabel = UILabel()
    private let descriptionTitleLabel = UILabel()
    private let descriptionCardView = UIView()
    private let fullDescriptionLabel = UILabel()
    private let actionContainerView = UIView()
    private let actionSeparatorView = UIView()
    private let primaryActionButton = UIButton(type: .system)
    private var cancellables = Set<AnyCancellable>()

    init(viewModel: TodoDetailsViewModel) {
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
    }
}

private extension TodoDetailsViewController {
    func configureView() {
        title = "Задача"
        view.backgroundColor = .systemGroupedBackground
        configureAppearance()
        configureHierarchy()
        configureConstraints()
    }

    func configureAppearance() {
        rootStackView.axis = .vertical

        contentStackView.axis = .vertical
        contentStackView.spacing = 0

        summaryCardView.backgroundColor = .secondarySystemGroupedBackground
        summaryCardView.layer.cornerRadius = 14
        summaryCardView.layer.cornerCurve = .continuous

        summaryStackView.axis = .vertical
        summaryStackView.spacing = 14

        titleLabel.font = .preferredFont(forTextStyle: .title2)
        titleLabel.adjustsFontForContentSizeCategory = true
        titleLabel.numberOfLines = 0

        metadataStackView.axis = .horizontal
        metadataStackView.alignment = .center
        metadataStackView.spacing = 12

        statusView.layer.cornerRadius = 12
        statusView.layer.cornerCurve = .continuous

        statusStackView.axis = .horizontal
        statusStackView.alignment = .center
        statusStackView.spacing = 6

        statusImageView.contentMode = .scaleAspectFit
        statusLabel.font = .preferredFont(forTextStyle: .caption1)
        statusLabel.adjustsFontForContentSizeCategory = true
        dateLabel.font = .preferredFont(forTextStyle: .subheadline)
        dateLabel.adjustsFontForContentSizeCategory = true
        dateLabel.textColor = .secondaryLabel
        dateLabel.numberOfLines = 1

        descriptionTitleLabel.text = "ОПИСАНИЕ"
        descriptionTitleLabel.font = .preferredFont(forTextStyle: .caption1)
        descriptionTitleLabel.adjustsFontForContentSizeCategory = true
        descriptionTitleLabel.textColor = .secondaryLabel

        descriptionCardView.backgroundColor = .secondarySystemGroupedBackground
        descriptionCardView.layer.cornerRadius = 14
        descriptionCardView.layer.cornerCurve = .continuous

        fullDescriptionLabel.font = .preferredFont(forTextStyle: .body)
        fullDescriptionLabel.adjustsFontForContentSizeCategory = true
        fullDescriptionLabel.numberOfLines = 0

        actionContainerView.backgroundColor = .systemGroupedBackground
        actionSeparatorView.backgroundColor = .separator

        primaryActionButton.addTarget(self, action: #selector(primaryActionTapped), for: .touchUpInside)
    }

    func configureHierarchy() {
        view.addSubview(rootStackView)
        rootStackView.addArrangedSubview(scrollView)
        rootStackView.addArrangedSubview(actionContainerView)
        scrollView.addSubview(contentView)
        contentView.addSubview(contentStackView)
        contentStackView.addArrangedSubview(summaryCardView)
        contentStackView.setCustomSpacing(24, after: summaryCardView)
        contentStackView.addArrangedSubview(descriptionTitleLabel)
        contentStackView.setCustomSpacing(8, after: descriptionTitleLabel)
        contentStackView.addArrangedSubview(descriptionCardView)

        summaryCardView.addSubview(summaryStackView)
        summaryStackView.addArrangedSubview(titleLabel)
        summaryStackView.addArrangedSubview(metadataStackView)
        metadataStackView.addArrangedSubview(statusView)
        metadataStackView.addArrangedSubview(dateLabel)
        metadataStackView.addArrangedSubview(UIView())
        statusView.addSubview(statusStackView)
        statusStackView.addArrangedSubview(statusImageView)
        statusStackView.addArrangedSubview(statusLabel)

        descriptionCardView.addSubview(fullDescriptionLabel)
        actionContainerView.addSubview(actionSeparatorView)
        actionContainerView.addSubview(primaryActionButton)
    }

    func configureConstraints() {
        rootStackView.snp.makeConstraints { make in
            make.edges.equalTo(view.safeAreaLayoutGuide)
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
        summaryStackView.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(16)
        }
        statusStackView.snp.makeConstraints { make in
            make.verticalEdges.equalToSuperview().inset(5)
            make.horizontalEdges.equalToSuperview().inset(9)
        }
        statusImageView.snp.makeConstraints { make in
            make.size.equalTo(14)
        }
        fullDescriptionLabel.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(16)
        }
        actionSeparatorView.snp.makeConstraints { make in
            make.top.horizontalEdges.equalToSuperview()
            make.height.equalTo(1 / traitCollection.displayScale)
        }
        primaryActionButton.snp.makeConstraints { make in
            make.top.equalToSuperview().offset(10)
            make.horizontalEdges.equalToSuperview().inset(16)
            make.bottom.equalToSuperview().inset(16)
            make.height.greaterThanOrEqualTo(50)
        }
    }

    func bindViewModel() {
        viewModel.$todo
            .receive(on: DispatchQueue.main)
            .sink { [weak self] todo in
                guard let self else {
                    return
                }

                updateContent(with: todo)
            }
            .store(in: &cancellables)

        viewModel.$isUpdating
            .receive(on: DispatchQueue.main)
            .sink { [weak self] isUpdating in
                self?.updateLoadingState(isUpdating)
            }
            .store(in: &cancellables)

        viewModel.$errorMessage
            .compactMap { $0 }
            .receive(on: DispatchQueue.main)
            .sink { [weak self] message in
                guard let self else {
                    return
                }

                delegate?.todoDetailsViewController(self, didRequestShowError: message)
            }
            .store(in: &cancellables)
    }

    func updateContent(with todo: Todo) {
        statusImageView.image = UIImage(systemName: todo.status.symbolName)
        statusImageView.tintColor = todo.status.tintColor
        statusLabel.textColor = todo.status.tintColor
        statusView.backgroundColor = todo.status.tintColor.withAlphaComponent(0.12)
        statusLabel.text = todo.status.title
        dateLabel.text = Self.dateFormatter.string(from: todo.createdAt)
        titleLabel.text = todo.shortDescription
        fullDescriptionLabel.text = todo.fullDescription.isEmpty ? "Описание отсутствует" : todo.fullDescription
        fullDescriptionLabel.textColor = todo.fullDescription.isEmpty ? .secondaryLabel : .label
        configurePrimaryAction(for: todo.status)
    }

    func configurePrimaryAction(for status: Todo.Status) {
        var configuration = UIButton.Configuration.filled()
        configuration.cornerStyle = .large
        configuration.baseBackgroundColor = .systemBlue

        switch status {
        case .new:
            configuration.title = "Взять в работу"
            actionContainerView.isHidden = false
        case .inProgress:
            configuration.title = "Выполнить"
            actionContainerView.isHidden = false
        case .completed:
            actionContainerView.isHidden = true
        }

        primaryActionButton.configuration = configuration
    }

    func updateLoadingState(_ isUpdating: Bool) {
        primaryActionButton.isEnabled = !isUpdating
        primaryActionButton.configuration?.showsActivityIndicator = isUpdating
    }

    @objc func primaryActionTapped() {
        viewModel.performPrimaryAction()
    }
}

private extension TodoDetailsViewController {
    static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.dateStyle = .long
        formatter.timeStyle = .short
        formatter.doesRelativeDateFormatting = true
        return formatter
    }()
}
