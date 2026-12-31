// SPDX-FileCopyrightText: 2026 Pascal Klose
// SPDX-License-Identifier: MIT

#include "effect.h"

#include <KLocalizedString>

namespace IstarCountdown
{
    Effect effectFrom(int value)
    {
        return value >= 0 && value < EffectCount ? static_cast<Effect>(value) : Effect::None;
    }

    QString effectLabel(Effect effect)
    {
        switch (effect)
        {
            case Effect::None:
                return i18n("No effect");
            case Effect::Fireworks:
                return i18n("Fireworks");
            case Effect::ChristmasTree:
                return i18n("Christmas tree");
            case Effect::Presents:
                return i18n("Presents");
        }
        return {};
    }

    QString effectGreeting(Effect effect)
    {
        switch (effect)
        {
            case Effect::None:
                return i18n("Let's go!");
            case Effect::Fireworks:
                return i18n("Happy New Year!");
            case Effect::ChristmasTree:
                return i18n("Merry Christmas");
            case Effect::Presents:
                return i18n("Happy birthday!");
        }
        return {};
    }
} // namespace IstarCountdown
