// swift-format-ignore: AvoidRetroactiveConformances
extension Optional<Bool>: @retroactive CaseIterable {

    public static let allCases: [Bool?] = [.some(true), .some(false), .none]
}
