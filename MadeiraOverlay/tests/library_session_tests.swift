import Foundation

// Each input is a Boolean, so cover all combinations, including the brief
// overlapping states published while Madeira enters or clears a session.
for bits in 0..<32 {
    let current = bits & 1 != 0
    let launching = bits & 2 != 0
    let preparing = bits & 4 != 0
    let jit = bits & 8 != 0
    let action = bits & 16 != 0
    let state = PortDeckLibrarySessionState.resolve(
        hasCurrent: current, launching: launching, hasPreparation: preparing,
        startingJIT: jit, actionRequired: action
    )
    let expected: PortDeckLibrarySessionState
    if current { expected = launching ? .starting : .active }
    else if action { expected = .actionRequired }
    else if preparing || jit || launching { expected = .preparing }
    else { expected = .idle }
    precondition(state == expected, "Unexpected state for flags \(bits)")
    precondition((state == .idle) == (!current && !launching && !preparing && !jit && !action))
    precondition(!state.label.isEmpty)
}
precondition(PortDeckLibrarySessionState.active.label == "Library session active")
print("Madeira observational library session state passed")
