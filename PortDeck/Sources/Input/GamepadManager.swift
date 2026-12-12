import GameController

/// Maps any connected MFi / Xbox / PlayStation controller onto the same InputEvents
/// the touch overlay produces, and reports connect/disconnect so touch can hide.
final class GamepadManager {
    var onEvent: ((InputEvent) -> Void)?
    var onConnectionChange: ((Bool) -> Void)?
    private var observers: [NSObjectProtocol] = []
    private var pressedButtons = Set<GameButton>()

    func start() {
        let nc = NotificationCenter.default
        observers.append(nc.addObserver(forName: .GCControllerDidConnect, object: nil, queue: .main) { [weak self] note in
            if let c = note.object as? GCController { self?.bind(c) }
            self?.notify()
        })
        observers.append(nc.addObserver(forName: .GCControllerDidDisconnect, object: nil, queue: .main) { [weak self] _ in
            self?.releaseAllInputs()
            self?.notify()
        })
        for c in GCController.controllers() { bind(c) }
        notify()
    }

    func stop() {
        releaseAllInputs()
        observers.forEach { NotificationCenter.default.removeObserver($0) }
        observers.removeAll()
        onEvent = nil
        onConnectionChange = nil
    }

    private func notify() {
        onConnectionChange?(!GCController.controllers().isEmpty)
    }

    private func setButton(_ button: GameButton, pressed: Bool) {
        if pressed { pressedButtons.insert(button) } else { pressedButtons.remove(button) }
        onEvent?(.button(button, pressed))
    }

    private func releaseAllInputs() {
        for button in pressedButtons { onEvent?(.button(button, false)) }
        pressedButtons.removeAll()
        onEvent?(.axis(.leftStick, 0, 0))
        onEvent?(.axis(.rightStick, 0, 0))
    }

    private func bind(_ controller: GCController) {
        guard let pad = controller.extendedGamepad else { return }
        pad.leftThumbstick.valueChangedHandler = { [weak self] _, x, y in
            let v = InputMath.radialDeadzone(x: x, y: y)
            self?.onEvent?(.axis(.leftStick, v.x, v.y))
        }
        pad.rightThumbstick.valueChangedHandler = { [weak self] _, x, y in
            let v = InputMath.radialDeadzone(x: x, y: y)
            self?.onEvent?(.axis(.rightStick, v.x, v.y))
        }

        func map(_ input: GCControllerButtonInput?, _ button: GameButton) {
            input?.valueChangedHandler = { [weak self] _, _, pressed in
                self?.setButton(button, pressed: pressed)
            }
        }
        map(pad.buttonA, .a)
        map(pad.buttonB, .b)
        map(pad.buttonX, .x)
        map(pad.buttonY, .y)
        map(pad.leftShoulder, .lb)
        map(pad.rightShoulder, .rb)
        map(pad.leftTrigger, .lt)
        map(pad.rightTrigger, .rt)
        map(pad.leftThumbstickButton, .l3)
        map(pad.rightThumbstickButton, .r3)
        map(pad.buttonMenu, .start)
        map(pad.buttonOptions, .select)
        map(pad.dpad.up, .dpadUp)
        map(pad.dpad.down, .dpadDown)
        map(pad.dpad.left, .dpadLeft)
        map(pad.dpad.right, .dpadRight)
    }
}

enum InputMath {
    /// Removes stick drift inside `deadzone` and rescales the rest back to 0...1, so a tiny
    /// resting offset never turns into constant camera movement and full deflection still
    /// reaches 1.0. Radial (not per-axis) so diagonals are not distorted.
    static func radialDeadzone(x: Float, y: Float, deadzone: Float = 0.12) -> (x: Float, y: Float) {
        let length = (x * x + y * y).squareRoot()
        guard length > deadzone, length > 0 else { return (0, 0) }
        let k = min(1, (length - deadzone) / (1 - deadzone))
        return (x / length * k, y / length * k)
    }
}
