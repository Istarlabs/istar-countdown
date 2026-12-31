// SPDX-FileCopyrightText: 2026 Pascal Klose
// SPDX-License-Identifier: MIT

#pragma once

#include <QString>

namespace IstarCountdown
{
    /// What is shown when a countdown is over. The order is the order of the combo box in the dialog, of the
    /// values in countdowns.json and of the files in EffectScene.qml.
    enum class Effect
    {
        None,
        Fireworks,
        ChristmasTree,
        Presents,
    };

    inline constexpr int EffectCount = 4;

    /// How long an effect is shown, in seconds, unless the user chose otherwise.
    inline constexpr int DefaultEffectSeconds = 30;

    /// Instead of a number of seconds: until the user ends it.
    inline constexpr int UntilClosed = 0;

    /// Anything outside the enum - a hand-edited file, a newer version's value - reads as no effect.
    Effect effectFrom(int value);

    QString effectLabel(Effect effect);

    /// The message suggested for a countdown that ends with `effect`.
    QString effectGreeting(Effect effect);
} // namespace IstarCountdown
