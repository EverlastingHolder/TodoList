//
//  TodoTableViewCell.swift
//  TodoList
//
//  Created by Роман Мошковцев on 12.8.2026.
//

import SnapKit
import UIKit

@MainActor
final class TodoTableViewCell: UITableViewCell {
    static let reuseIdentifier = "TodoTableViewCell"

    private let statusImageView = UIImageView()
    private let titleLabel = UILabel()
    private let metadataLabel = UILabel()
    private let primaryActionButton = UIButton(type: .system)
    private let textStackView = UIStackView()
    private let headerStackView = UIStackView()
    private let actionsStackView = UIStackView()
    private let contentStackView = UIStackView()

    private var onPrimaryAction: (() -> Void)?

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        configureView()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        onPrimaryAction = nil
    }

    func configure(
        with todo: Todo,
        dateText: String,
        onStart: @escaping () -> Void,
        onComplete: @escaping () -> Void
    ) {
        titleLabel.text = todo.shortDescription
        metadataLabel.text = "\(todo.status.title) · \(dateText)"
        statusImageView.image = UIImage(systemName: todo.status.symbolName)
        statusImageView.tintColor = todo.status.tintColor

        switch todo.status {
        case .new:
            configurePrimaryButton(title: "В работу", imageName: "clock.fill", color: .systemOrange)
            onPrimaryAction = onStart
            actionsStackView.isHidden = false
        case .inProgress:
            configurePrimaryButton(
                title: "Выполнить",
                imageName: "checkmark.circle.fill",
                color: .systemGreen
            )
            onPrimaryAction = onComplete
            actionsStackView.isHidden = false
        case .completed:
            onPrimaryAction = nil
            actionsStackView.isHidden = true
        }
    }
}

private extension TodoTableViewCell {
    func configureView() {
        selectionStyle = .none
        backgroundColor = .secondarySystemGroupedBackground

        statusImageView.contentMode = .scaleAspectFit
        statusImageView.setContentHuggingPriority(.required, for: .horizontal)

        titleLabel.font = .preferredFont(forTextStyle: .headline)
        titleLabel.numberOfLines = 2

        metadataLabel.font = .preferredFont(forTextStyle: .caption1)
        metadataLabel.textColor = .secondaryLabel

        textStackView.axis = .vertical
        textStackView.spacing = 4
        textStackView.addArrangedSubview(titleLabel)
        textStackView.addArrangedSubview(metadataLabel)

        headerStackView.axis = .horizontal
        headerStackView.alignment = .top
        headerStackView.spacing = 12
        headerStackView.addArrangedSubview(statusImageView)
        headerStackView.addArrangedSubview(textStackView)

        actionsStackView.axis = .horizontal
        actionsStackView.alignment = .center
        actionsStackView.spacing = 8
        actionsStackView.addArrangedSubview(primaryActionButton)

        contentStackView.axis = .vertical
        contentStackView.spacing = 12
        contentStackView.addArrangedSubview(headerStackView)
        contentStackView.addArrangedSubview(actionsStackView)

        primaryActionButton.addTarget(self, action: #selector(primaryActionTapped), for: .touchUpInside)

        contentView.addSubview(contentStackView)
        contentStackView.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(16)
        }
        statusImageView.snp.makeConstraints { make in
            make.size.equalTo(24)
        }
    }

    func configurePrimaryButton(title: String, imageName: String, color: UIColor) {
        var configuration = UIButton.Configuration.tinted()
        configuration.title = title
        configuration.image = UIImage(systemName: imageName)
        configuration.imagePadding = 6
        configuration.baseForegroundColor = color
        configuration.baseBackgroundColor = color
        configuration.cornerStyle = .medium
        primaryActionButton.configuration = configuration
    }

    @objc func primaryActionTapped() {
        onPrimaryAction?()
    }
}
