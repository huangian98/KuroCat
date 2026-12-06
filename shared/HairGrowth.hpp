#pragma once

#include <algorithm>

#include "Rig.hpp"

inline bool isHairCreamPoint(float x, float y) {
    return x >= kurorig::CreamX && x < kurorig::CreamX + kurorig::CreamWidth &&
           y >= kurorig::CreamY && y < kurorig::CreamY + kurorig::CreamHeight;
}

class HairGrowth {
public:
    bool isBald() const { return bald_; }

    void stroke(double distance, double now) {
        if (bald_) return;
        const double elapsed = now - lastStroke_;
        lastStroke_ = now;
        if (elapsed <= 0.0 || elapsed > 0.12) {
            excessDistance_ = 0.0;
            return;
        }

        // Accumulate only distance above a gentle petting pace (canvas points/second).
        excessDistance_ = std::max(0.0, excessDistance_ + distance - 350.0 * elapsed);
        bald_ = excessDistance_ >= 185.0;
    }

    bool applyCreamIfDue(double now) {
        // Stroke tracking stops while bald, so lastStroke_ marks when the coat was lost.
        return bald_ && now >= lastStroke_ + 210.0 && applyCream();
    }

    bool applyCream() {
        if (!bald_) return false;
        *this = HairGrowth{};
        return true;
    }

private:
    bool bald_ = false;
    double lastStroke_ = -1.0;
    double excessDistance_ = 0.0;
};
