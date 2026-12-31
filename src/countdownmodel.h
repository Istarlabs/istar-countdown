// SPDX-FileCopyrightText: 2026 Pascal Klose
// SPDX-License-Identifier: MIT

#pragma once

#include "effect.h"
#include "occurrence.h"

#include <QAbstractListModel>
#include <QDateTime>
#include <QHash>
#include <QList>
#include <QStringList>
#include <QtQmlIntegration>

namespace IstarCountdown
{
    /// The user's countdowns, saved to countdowns.json after every change.
    class CountdownModel : public QAbstractListModel
    {
        Q_OBJECT
        QML_ELEMENT

        /// Indexed by the `occurrence` role and by the `occurrence` argument of add() and update().
        Q_PROPERTY(QStringList occurrenceLabels READ occurrenceLabels CONSTANT)

        /// Both indexed by the `effect` role; the greetings are what the dialog suggests as the message.
        Q_PROPERTY(QStringList effectLabels READ effectLabels CONSTANT)
        Q_PROPERTY(QStringList effectGreetings READ effectGreetings CONSTANT)

    public:
        enum Role
        {
            NameRole = Qt::UserRole + 1,
            DateTimeRole,
            OccurrenceRole,
            OccurrenceTextRole,
            IconRole,
            MessageRole,
            EffectRole,
            EffectSecondsRole,
        };

        explicit CountdownModel(QObject* parent = nullptr);
        explicit CountdownModel(QString file, QObject* parent = nullptr);

        [[nodiscard]] int rowCount(const QModelIndex& parent = {}) const override;
        [[nodiscard]] QVariant data(const QModelIndex& index, int role) const override;
        [[nodiscard]] QHash<int, QByteArray> roleNames() const override;

        [[nodiscard]] QStringList occurrenceLabels() const;
        [[nodiscard]] QStringList effectLabels() const;
        [[nodiscard]] QStringList effectGreetings() const;

        Q_INVOKABLE void add(const QString& name, const QDateTime& dateTime, int occurrence, const QString& message,
                             int effect = 0, int effectSeconds = DefaultEffectSeconds);
        Q_INVOKABLE void update(int row, const QString& name, const QDateTime& dateTime, int occurrence,
                                const QString& message, int effect = 0, int effectSeconds = DefaultEffectSeconds);
        /// Returns what restore() brings the countdown back with, or -1 when there is no such row.
        Q_INVOKABLE int remove(int row);
        /// Back to its old place, for as long as the program runs. Works once per remove().
        Q_INVOKABLE void restore(int removal);

    private:
        struct Entry
        {
            QString name;
            QDateTime dateTime;
            Occurrence occurrence = Occurrence::Once;
            QString message;
            Effect effect = Effect::None;
            int effectSeconds = DefaultEffectSeconds;
        };

        struct Removed
        {
            int row = 0;
            Entry entry;
        };

        static Entry makeEntry(const QString& name, const QDateTime& dateTime, int occurrence, const QString& message,
                               int effect, int effectSeconds);
        void load();
        void save() const;

        QString m_file;
        QList<Entry> m_entries;
        QHash<int, Removed> m_removed;
        int m_nextRemoval = 0;
    };
} // namespace IstarCountdown
