#if canImport(SwiftUI)
import SwiftUI
import Testing

@MainActor
struct EmptyTests {

    @Test func `reads the default outside any graph`() {
        let c1 = Color.red
        let c2 = Color.init("blue")
        let c3 = Color.init(red: 29/255, green: 29/255, blue: 29/255)
        let c4 = Color.init(white: 10)
        let c5 = Color.accentColor

        dump(c1)
        dump(c2)
        dump(c3)
        dump(c4)
        dump(c5)

        print(c2.suggestedFilename)
    }
}

extension View {
    func mirroring() -> some View {
        _mirroring("", self)
        return self
    }
}

func _mirroring<T>(_ shift: String, _ obj: T) {
    let mirrored = Mirror(reflectingForTest: obj)

    mirrored.children.forEach { child in
        print("\(shift)\(child.label ?? "No Label"): \(type(of: child)) = \(child.value)")
        let shift = "\(shift)\t"
        _mirroring(shift, child.value)
    }
}

#endif
