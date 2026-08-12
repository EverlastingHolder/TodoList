//
//  TodoListEmptyView.swift
//  TodoList
//
//  Created by Роман Мошковцев on 12.8.2026.
//

import SnapKit
import UIKit

@MainActor
final class TodoListEmptyView: UIView {
    private let cardView = UIView()
    private let stackView = UIStackView()
    private let imageView = UIImageView()
    private let titleLabel = UILabel()
    private let messageLabel = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        configureView()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

private extension TodoListEmptyView {
    func configureView() {
        backgroundColor = .clear

        cardView.backgroundColor = .secondarySystemGroupedBackground
        cardView.layer.cornerRadius = 14
        cardView.layer.cornerCurve = .continuous

        stackView.axis = .vertical
        stackView.alignment = .center
        stackView.spacing = 8

        imageView.image = UIImage(systemName: "checklist")
        imageView.tintColor = .secondaryLabel
        imageView.contentMode = .scaleAspectFit

        titleLabel.text = "Задач пока нет"
        titleLabel.font = .preferredFont(forTextStyle: .headline)
        titleLabel.adjustsFontForContentSizeCategory = true
        titleLabel.textAlignment = .center

        messageLabel.text = "Нажмите «+», чтобы создать первую задачу"
        messageLabel.font = .preferredFont(forTextStyle: .subheadline)
        messageLabel.adjustsFontForContentSizeCategory = true
        messageLabel.textColor = .secondaryLabel
        messageLabel.textAlignment = .center
        messageLabel.numberOfLines = 0

        addSubview(cardView)
        cardView.addSubview(stackView)
        stackView.addArrangedSubview(imageView)
        stackView.setCustomSpacing(14, after: imageView)
        stackView.addArrangedSubview(titleLabel)
        stackView.addArrangedSubview(messageLabel)

        cardView.snp.makeConstraints { make in
            make.centerY.equalToSuperview().offset(-24)
            make.horizontalEdges.equalToSuperview().inset(16)
        }
        stackView.snp.makeConstraints { make in
            make.edges.equalToSuperview().inset(24)
        }
        imageView.snp.makeConstraints { make in
            make.size.equalTo(36)
        }
    }
}
