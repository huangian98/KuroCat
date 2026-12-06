#pragma once

#include "Rig.hpp"
#include "UiLanguage.hpp"
#include <algorithm>
#include <cmath>

namespace feeding {

enum class Snack { Tilapia, Pork, Clam };
enum class Phase { Idle, Ready, Holding, Eating };

inline const char* name(Snack snack, int language) {
    switch (snack) {
        case Snack::Tilapia: return kuro_i18n::pick(language, "罗非鱼", "Tilapia", "Тилапия");
        case Snack::Pork: return kuro_i18n::pick(language, "红烧肉", "Braised pork", "Тушёная свинина");
        case Snack::Clam: return kuro_i18n::pick(language, "蛤蜊", "Clam", "Моллюск");
    }
    return "";
}

struct State {
    static constexpr float biteDuration = 0.24f;
    Snack snack = Snack::Tilapia;
    Phase phase = Phase::Idle;
    float x = kurorig::SnackTrayX;
    float y = kurorig::SnackTrayY;
    float elapsed = 0;

    void offer(Snack kind) {
        *this = {};
        snack = kind;
        phase = Phase::Ready;
    }

    bool active() const { return phase != Phase::Idle; }
    bool moving() const { return phase == Phase::Holding || phase == Phase::Eating; }

    static bool onTray(float px, float py) {
        return std::abs(px - kurorig::SnackTrayX) <= kurorig::SnackHitRadius &&
               py >= kurorig::SnackTrayY - kurorig::SnackHitRadius &&
               py <= kurorig::SnackTrayY + kurorig::SnackHitRadius + kurorig::SnackLabelHeight;
    }

    void follow(float px, float py) {
        if (phase != Phase::Holding) return;
        const float margin = kurorig::SnackSize * 0.5f;
        x = std::clamp(px, margin, kurorig::CanvasWidth - margin);
        y = std::clamp(py, margin, kurorig::CanvasHeight - margin);
    }

    bool deliver(float px, float py, bool onHead) {
        if (phase != Phase::Holding || !onHead) return false;
        x = px;
        y = py;
        elapsed = 0;
        phase = Phase::Eating;
        return true;
    }

    bool click(float px, float py, bool onHead) {
        if (deliver(px, py, onHead)) return true;
        if (onTray(px, py)) {
            if (phase == Phase::Ready) {
                phase = Phase::Holding;
                follow(px, py);
                return true;
            }
            if (phase == Phase::Holding) {
                offer(snack);
                return true;
            }
        }
        return false;
    }

    float spriteScale() const {
        if (phase != Phase::Eating) return 1.0f;
        return 1.0f - 0.28f * std::floor(elapsed / biteDuration);
    }

    bool step(float dt) {
        if (phase != Phase::Eating) return false;
        elapsed += dt;
        if (elapsed < 3 * biteDuration) return false;
        phase = Phase::Idle;
        return true;
    }
};

} // namespace feeding
