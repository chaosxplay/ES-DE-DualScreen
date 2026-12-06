// SPDX-License-Identifier: MIT
//
// ES-DE DualScreen
// Android virtual touch overlay implementation.
//
// The overlay preserves the public ES-DE 3.5.0 InputOverlay call surface and
// uses the upstream MIT SVG controls under resources/graphics/overlay.

#ifndef ES_CORE_INPUT_OVERLAY_H
#define ES_CORE_INPUT_OVERLAY_H

#if defined(__ANDROID__) || defined(__IOS__)

#include <SDL2/SDL.h>
#include <glm/mat4x4.hpp>

#include <map>
#include <memory>
#include <vector>

class ImageComponent;

class InputOverlay
{
public:
    enum TriggerButtons {
        TRIGGER_LEFT = 100,
        TRIGGER_RIGHT = 101
    };

    static InputOverlay& getInstance();

    void init();
    void update(int deltaTime);
    void render(const glm::mat4& parentTrans);

    int getButtonId(Uint32 eventType,
                    int fingerId,
                    float x,
                    float y,
                    bool* releasedButton = nullptr);

    void createButtons();
    void clearButtons();
    void resetFadeTimer();
    void unselectAllButtons();

private:
    struct HitRegion {
        int id;
        float left;
        float top;
        float right;
        float bottom;

        bool contains(float x, float y) const
        {
            return x >= left && x <= right && y >= top && y <= bottom;
        }
    };

    InputOverlay() = default;
    ~InputOverlay();

    void addImage(const char* asset, float centerX, float centerY, float size);
    void addRegion(int id, float centerX, float centerY, float halfWidth, float halfHeight);
    float currentOpacity() const;

    std::vector<std::unique_ptr<ImageComponent>> mImages;
    std::vector<HitRegion> mRegions;
    std::map<int, int> mActiveFingers;
    int mFadeSeconds {6};
    float mFadeRemaining {6.0f};
    float mBaseOpacity {0.72f};
    bool mInitialized {false};
};

#endif // defined(__ANDROID__) || defined(__IOS__)

#endif // ES_CORE_INPUT_OVERLAY_H
