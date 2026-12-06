// SPDX-License-Identifier: MIT
//
// ES-DE DualScreen
// Android virtual touch overlay implementation.

#include "InputOverlay.h"

#if defined(__ANDROID__) || defined(__IOS__)

#include "Settings.h"
#include "components/ImageComponent.h"
#include "renderers/Renderer.h"

#include <SDL2/SDL.h>

#include <algorithm>
#include <cmath>
#include <utility>

InputOverlay& InputOverlay::getInstance()
{
    static InputOverlay instance;
    return instance;
}

InputOverlay::~InputOverlay() = default;

void InputOverlay::init()
{
    createButtons();
}

void InputOverlay::addImage(const char* asset, float centerX, float centerY, float size)
{
    auto image = std::make_unique<ImageComponent>();
    image->setImage(std::string(":/graphics/overlay/") + asset);
    image->setSize(size, size);
    image->setPosition(centerX - size * 0.5f, centerY - size * 0.5f);
    image->setOpacity(mBaseOpacity);
    mImages.emplace_back(std::move(image));
}

void InputOverlay::addRegion(int id, float centerX, float centerY,
                             float halfWidth, float halfHeight)
{
    mRegions.push_back({id, centerX - halfWidth, centerY - halfHeight,
                        centerX + halfWidth, centerY + halfHeight});
}

void InputOverlay::createButtons()
{
    clearButtons();

    const float width {Renderer::getScreenWidth()};
    const float height {Renderer::getScreenHeight()};
    if (width <= 0.0f || height <= 0.0f)
        return;

    const std::string sizeSetting {
        Settings::getInstance()->getString("InputTouchOverlaySize")};
    float scale {1.0f};
    if (sizeSetting == "large")
        scale = 1.2f;
    else if (sizeSetting == "small")
        scale = 0.85f;
    else if (sizeSetting == "x-small")
        scale = 0.7f;

    const std::string opacitySetting {
        Settings::getInstance()->getString("InputTouchOverlayOpacity")};
    if (opacitySetting == "low")
        mBaseOpacity = 0.48f;
    else if (opacitySetting == "verylow")
        mBaseOpacity = 0.28f;
    else
        mBaseOpacity = 0.72f;

    const float unit {height * scale};

    // Direction pad: one graphic with four independent touch targets.
    const float dpadX {width * 0.17f};
    const float dpadY {height * 0.73f};
    const float dpadSize {unit * 0.25f};
    addImage("button_dpad.svg", dpadX, dpadY, dpadSize);
    const float dpadOffset {unit * 0.075f};
    const float dpadHalf {unit * 0.043f};
    addRegion(SDL_CONTROLLER_BUTTON_DPAD_UP, dpadX, dpadY - dpadOffset, dpadHalf, dpadHalf);
    addRegion(SDL_CONTROLLER_BUTTON_DPAD_DOWN, dpadX, dpadY + dpadOffset, dpadHalf, dpadHalf);
    addRegion(SDL_CONTROLLER_BUTTON_DPAD_LEFT, dpadX - dpadOffset, dpadY, dpadHalf, dpadHalf);
    addRegion(SDL_CONTROLLER_BUTTON_DPAD_RIGHT, dpadX + dpadOffset, dpadY, dpadHalf, dpadHalf);

    // Face buttons.
    const float faceX {width * 0.83f};
    const float faceY {height * 0.73f};
    const float faceSize {unit * 0.105f};
    const float faceOffset {unit * 0.082f};
    const float faceHalf {unit * 0.047f};
    addImage("button_y.svg", faceX, faceY - faceOffset, faceSize);
    addImage("button_x.svg", faceX - faceOffset, faceY, faceSize);
    addImage("button_b.svg", faceX + faceOffset, faceY, faceSize);
    addImage("button_a.svg", faceX, faceY + faceOffset, faceSize);
    addRegion(SDL_CONTROLLER_BUTTON_Y, faceX, faceY - faceOffset, faceHalf, faceHalf);
    addRegion(SDL_CONTROLLER_BUTTON_X, faceX - faceOffset, faceY, faceHalf, faceHalf);
    addRegion(SDL_CONTROLLER_BUTTON_B, faceX + faceOffset, faceY, faceHalf, faceHalf);
    addRegion(SDL_CONTROLLER_BUTTON_A, faceX, faceY + faceOffset, faceHalf, faceHalf);

    // Back and Start buttons.
    const float centerY {height * 0.91f};
    const float centerSize {unit * 0.075f};
    const float centerHalfX {unit * 0.04f};
    const float centerHalfY {unit * 0.035f};
    addImage("button_back.svg", width * 0.44f, centerY, centerSize);
    addImage("button_start.svg", width * 0.56f, centerY, centerSize);
    addRegion(SDL_CONTROLLER_BUTTON_BACK, width * 0.44f, centerY, centerHalfX, centerHalfY);
    addRegion(SDL_CONTROLLER_BUTTON_START, width * 0.56f, centerY, centerHalfX, centerHalfY);

    // Shoulder and trigger controls.
    const float shoulderSize {unit * 0.115f};
    const float shoulderHalfX {unit * 0.055f};
    const float shoulderHalfY {unit * 0.04f};
    addImage("button_shoulder_l.svg", width * 0.17f, height * 0.14f, shoulderSize);
    addImage("button_shoulder_r.svg", width * 0.83f, height * 0.14f, shoulderSize);
    addRegion(SDL_CONTROLLER_BUTTON_LEFTSHOULDER, width * 0.17f, height * 0.14f,
              shoulderHalfX, shoulderHalfY);
    addRegion(SDL_CONTROLLER_BUTTON_RIGHTSHOULDER, width * 0.83f, height * 0.14f,
              shoulderHalfX, shoulderHalfY);

    addImage("button_trigger_l.svg", width * 0.17f, height * 0.27f, shoulderSize);
    addImage("button_trigger_r.svg", width * 0.83f, height * 0.27f, shoulderSize);
    addRegion(TRIGGER_LEFT, width * 0.17f, height * 0.27f, shoulderHalfX, shoulderHalfY);
    addRegion(TRIGGER_RIGHT, width * 0.83f, height * 0.27f, shoulderHalfX, shoulderHalfY);

    mInitialized = true;
    resetFadeTimer();
}

void InputOverlay::clearButtons()
{
    mActiveFingers.clear();
    mRegions.clear();
    mImages.clear();
    mInitialized = false;
}

void InputOverlay::resetFadeTimer()
{
    mFadeSeconds = std::clamp(
        Settings::getInstance()->getInt("InputTouchOverlayFadeTime"), 0, 20);
    mFadeRemaining = static_cast<float>(mFadeSeconds);
}

void InputOverlay::unselectAllButtons()
{
    mActiveFingers.clear();
}

float InputOverlay::currentOpacity() const
{
    if (mFadeSeconds <= 0)
        return mBaseOpacity;
    if (mFadeRemaining <= 0.0f)
        return 0.0f;
    const float fade {std::clamp(mFadeRemaining, 0.0f, 1.0f)};
    return mBaseOpacity * fade;
}

void InputOverlay::update(int deltaTime)
{
    if (!mInitialized || mFadeSeconds <= 0 || mFadeRemaining <= 0.0f)
        return;
    mFadeRemaining = std::max(0.0f, mFadeRemaining - static_cast<float>(deltaTime) / 1000.0f);
}

void InputOverlay::render(const glm::mat4& parentTrans)
{
    if (!mInitialized)
        return;
    const float opacity {currentOpacity()};
    if (opacity <= 0.0f)
        return;
    for (auto& image : mImages) {
        image->setOpacity(opacity);
        image->render(parentTrans);
    }
}

int InputOverlay::getButtonId(Uint32 eventType, int fingerId, float x, float y,
                              bool* releasedButton)
{
    if (releasedButton != nullptr)
        *releasedButton = false;

    if (!mInitialized)
        createButtons();

    if (eventType == SDL_FINGERDOWN) {
        resetFadeTimer();
        for (const HitRegion& region : mRegions) {
            if (region.contains(x, y)) {
                mActiveFingers[fingerId] = region.id;
                return region.id;
            }
        }
        return -2;
    }

    const auto active {mActiveFingers.find(fingerId)};
    if (active == mActiveFingers.end())
        return -2;

    const int buttonId {active->second};
    if (eventType == SDL_FINGERUP) {
        mActiveFingers.erase(active);
        return buttonId;
    }

    if (eventType == SDL_FINGERMOTION) {
        const auto region = std::find_if(mRegions.begin(), mRegions.end(),
            [buttonId](const HitRegion& candidate) { return candidate.id == buttonId; });
        if (region == mRegions.end() || !region->contains(x, y)) {
            mActiveFingers.erase(active);
            if (releasedButton != nullptr)
                *releasedButton = true;
        }
        return buttonId;
    }

    return -2;
}

#endif // defined(__ANDROID__) || defined(__IOS__)
