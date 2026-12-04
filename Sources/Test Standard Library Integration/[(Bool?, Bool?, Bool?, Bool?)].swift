extension [(Bool?, Bool?, Bool?, Bool?)] {

    public static let allCases: Self = [(Bool?, Bool?, Bool?)].allCases.flatMap {
        first,
        second,
        third in
        Bool?.allCases.map { fourth in (first, second, third, fourth) }
    }
}
