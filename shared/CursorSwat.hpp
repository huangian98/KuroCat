#pragma once
#include "Rig.hpp"

namespace kuro_swat {

class CursorSwat {
public:
    bool active() const { return remaining > 0.0f; }

    float biteOpen() const {
        if (!active() || !biting) return 0.0f;
        const float elapsed = BiteDuration - remaining;
        return std::max(0.0f, std::min({1.0f, elapsed / 0.05f, (0.15f - elapsed) / 0.04f}));
    }

    template<class Point>
    Point biteLunge() const {
        if (!active() || !biting) return {};
        const float progress = std::clamp(std::min((BiteDuration - remaining) / 0.12f, remaining / 0.17f), 0.0f, 1.0f);
        return {biteX * kurorig::BiteLungeX * progress, biteY * kurorig::BiteLungeY * progress};
    }

    float blend(bool left) const {
        if (!active() || biting || left != leftPaw) return 0.0f;
        const float t = std::clamp(std::min((SwatDuration - remaining) / Strike, remaining / (SwatDuration - Strike)), 0.0f, 1.0f);
        return t * t * (3.0f - 2.0f * t);
    }

    template<class Point>
    Point tip(bool left, Point normal, double originX = 0.0, double originY = 0.0, double scale = 1.0) const {
        const auto amount = blend(left);
        if (amount <= 0.0f) return normal;
        normal.x += ((x - originX) / scale - normal.x) * amount;
        normal.y += ((y - originY) / scale - normal.y) * amount;
        return normal;
    }

    template<class Point>
    Point target(double originX, double originY, double scale) const {
        Point point{};
        point.x = (x - originX) / scale;
        point.y = (y - originY) / scale;
        return point;
    }

    void step(float dt, float anger, bool canSwat, bool hasCursor, float cursorX, float cursorY, float centerX) {
        if (!canSwat) {
            *this = {};
            return;
        }
        remaining = std::max(0.0f, remaining - dt);
        cooldown = std::max(0.0f, cooldown - dt);


        if (!hasCursor || anger < 0.36f || cooldown > 0.0f
            || std::hypot((cursorX - centerX) / kurorig::SwatReachX, (cursorY - kurorig::SwatCenterY) / kurorig::SwatReachY) > 1.0f) return;

        biteX = (cursorX - centerX) / kurorig::BiteReachX;
        biteY = (cursorY - kurorig::BiteCenterY) / kurorig::BiteReachY;
        // Near the face, alternate a paw strike with a quick snap.
        biting = !biting && std::hypot(biteX, biteY) <= 1.0f;
        leftPaw = cursorX < centerX;
        x = cursorX;
        y = cursorY;
        remaining = biting ? BiteDuration : SwatDuration;
        cooldown = biting ? 0.37f : 0.30f;
    }

private:
    static constexpr float Strike = 0.075f, SwatDuration = 0.24f, BiteDuration = 0.29f;
    float remaining = 0.0f, cooldown = 0.0f;
    float x = 0.0f, y = 0.0f, biteX = 0.0f, biteY = 0.0f;
    bool biting = false, leftPaw = false;
};

} // namespace kuro_swat
