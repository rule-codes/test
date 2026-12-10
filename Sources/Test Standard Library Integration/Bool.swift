// swift-format-ignore: AvoidRetroactiveConformances
extension Bool: @retroactive CaseIterable {

    public static let allCases: [Bool] = [true, false]
}
