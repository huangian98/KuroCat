#include "HairGrowth.hpp"

#include <cassert>

int main() {
    HairGrowth hair;
    assert(!hair.applyCream());

    // Gentle strokes and isolated fast bursts never make the cat bald.
    for (int i = 0; i < 120; ++i) hair.stroke(4, 1.0 + i / 60.0);
    assert(!hair.isBald());
    for (int burst = 0; burst < 5; ++burst) {
        for (int i = 0; i < 4; ++i) hair.stroke(28, 10.0 + burst + i / 60.0);
    }
    assert(!hair.isBald());

    for (int i = 0; i < 20; ++i) hair.stroke(28, 20.0 + i / 60.0);
    assert(hair.isBald());
    hair.stroke(3, 60.0);
    assert(hair.isBald());
    assert(hair.applyCream());
    assert(!hair.isBald());
    assert(!hair.applyCream());

    for (int i = 0; i < 20; ++i) hair.stroke(45, 70.0 + i / 30.0);
    assert(hair.isBald());

    // A new episode starts its own deadline. Further strokes cannot postpone it.
    assert(hair.applyCream());
    assert(!hair.applyCreamIfDue(299.0));
    for (int i = 0; i <= 4; ++i) hair.stroke(70, 300.0 + i / 16.0);
    assert(hair.isBald());
    hair.stroke(70, 500.0);
    assert(!hair.applyCreamIfDue(510.249));
    assert(hair.applyCreamIfDue(510.25));
    assert(!hair.isBald());
    assert(!hair.applyCreamIfDue(900.0));

    assert(isHairCreamPoint(kurorig::CreamX, kurorig::CreamY));
    assert(!isHairCreamPoint(kurorig::CreamX - 1, kurorig::CreamY));
    assert(!isHairCreamPoint(kurorig::CreamX, kurorig::CreamY + kurorig::CreamHeight));
}
