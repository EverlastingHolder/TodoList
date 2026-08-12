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

    private let cardView = UIView()
    private let statusView = UIView()
    private let statusStackView = UIStackView()
    private let statusImageView = UIImageView()
    private let statusLabel = UILabel()
    private let titleLabel = UILabel()
    private let dateLabel = UILabel()
    private let chevronImageView = UIImageView()
    private let primaryActionButton = UIButton(type: .system)
    private let metadataStackView = UIStackView()
    private let actionsStackView = UIStackView()
    private let contentStackView = UIStackView()

    private var onPrimaryAction: (() -> Void)?
    private var hasPrimaryAction = false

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
        hasPrimaryAction = false
        updateBatchEditingAppearance(isBatchEditing: false)
    }

    override func setHighlighted(_ highlighted: Bool, animated: Bool) {
        super.setHighlighted(highlighted, animated: animated)
        cardView.alpha = highlighted ? 0.7 : 1
    }

    func configure(
        with todo: Todo,
        dateText: String,
        onStart: @escaping () -> Void,
        onComplete: @escaping () -> Void
    ) {
        titleLabel.text = todo.shortDescription
        statusLabel.text = todo.status.title
        statusLabel.textColor = todo.status.tintColor
        statusView.backgroundColor = todo.status.tintColor.withAlphaComponent(0.12)
        dateLabel.text = dateText
        statusImageView.image = UIImage(systemName: todo.status.symbolName)
        statusImageView.tintColor = todo.status.tintColor

        switch todo.status {
        case .new:
            configurePrimaryButton(title: "В работу")
            onPrimaryAction = onStart
            hasPrimaryAction = true
        case .inProgress:
            configurePrimaryButton(title: "Выполнить")
            onPrimaryAction = onComplete
            hasPrimaryAction = true
        case .completed:
            onPrimaryAction = nil
            hasPrimaryAction = false
        }

        updateBatchEditingAppearance(isBatchEditing: false)
    }

    func setBatchEditing(_ isBatchEditing: Bool) {
        updateBatchEditingAppearance(isBatchEditing: isBatchEditing)
    }
}

private extension TodoTableViewCell {
    func configureView() {
        configureAppearance()
        configureHierarchy()
        configureConstraints()
    }

    func configureAppearance() {
        selectionStyle = .default
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        selectedBackgroundView = UIView()
        selectedBackgroundView?.backgroundColor = .clear

        cardView.backgroundColor = .secondarySystemGroupedBackground
        cardView.layer.cornerRadius = 14
        cardView.layer.cornerCurve = .continuous

        statusView.layer.cornerRadius = 12
        statusView.layer.cornerCurve = .continuous

        statusStackView.axis = .horizontal
        statusStackView.alignment = .center
        statusStackView.spacing = 6

        statusImageView.contentMode = .scaleAspectFit
        statusImageView.setContentHuggingPriority(.required, for: .horizontal)

        statusLabel.font = .preferredFont(forTextStyle: .caption1)
        statusLabel.adjustsFontForContentSizeCategory = true

        titleLabel.font = .preferredFont(forTextStyle: .body)
        titleLabel.adjustsFontForContentSizeCategory = true
        titleLabel.numberOfLines = 3

        dateLabel.font = .preferredFont(forTextStyle: .caption1)
        dateLabel.adjustsFontForContentSizeCategory = true
        dateLabel.textColor = .secondaryLabel

        chevronImageView.image = UIImage(systemName: "chevron.right")
        chevronImageView.tintColor = .tertiaryLabel
        chevronImageView.contentMode = .scaleAspectFit

        metadataStackView.axis = .horizontal
        metadataStackView.alignment = .center
        metadataStackView.spacing = 10

        actionsStackView.axis = .horizontal
        actionsStackView.alignment = .center
        actionsStackView.spacing = 8
        actionsStackView.addArrangedSubview(primaryActionButton)

        contentStackView.axis = .vertical
        contentStackView.spacing = 14
        contentStackView.addArrangedSubview(titleLabel)
        contentStackView.addArrangedSubview(metadataStackView)
        contentStackView.addArrangedSubview(actionsStackView)

        primaryActionButton.addTarget(self, action: #selector(primaryActionTapped), for: .touchUpInside)
    }

    func configureHierarchy() {
        contentView.addSubview(cardView)
        cardView.addSubview(contentStackView)
        statusView.addSubview(statusStackView)
        statusStackView.addArrangedSubview(statusImageView)
        statusStackView.addArrangedSubview(statusLabel)
        metadataStackView.addArrangedSubview(statusView)
        metadataStackView.addArrangedSubview(dateLabel)
        metadataStackView.addArrangedSubview(UIView())
        metadataStackView.addArrangedSubview(chevronImageView)
    }

    func configureConstraints() {
        cardView.snp.makeConstraints { make in
            make.verticalEdges.equalToSuperview().inset(6)
            make.horizontalEdges.equalToSuperview().inset(16)
        }
        contentStackView.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(16)
        }
        statusStackView.snp.makeConstraints { make in
            make.verticalEdges.equalToSuperview().inset(5)
            make.horizontalEdges.equalToSuperview().inset(9)
        }
        statusImageView.snp.makeConstraints { make in
            make.size.equalTo(14)
        }
        chevronImageView.snp.makeConstraints { make in
            make.width.equalTo(8).priority(.high)
        }
    }

    func configurePrimaryButton(title: String) {
        var configuration = UIButton.Configuration.tinted()
        configuration.title = title
        configuration.baseForegroundColor = .systemBlue
        configuration.baseBackgroundColor = .systemBlue
        configuration.cornerStyle = .medium
        primaryActionButton.configuration = configuration
    }

    func updateBatchEditingAppearance(isBatchEditing: Bool) {
        chevronImageView.isHidden = isBatchEditing
        primaryActionButton.isEnabled = hasPrimaryAction && !isBatchEditing
        actionsStackView.isHidden = !hasPrimaryAction || isBatchEditing
        cardView.alpha = 1
    }

    @objc func primaryActionTapped() {
        onPrimaryAction?()
    }
}
