extension [(Bool?, Bool?, Bool?)] {

    public static let allCases: Self = [(Bool?, Bool?)].allCases.flatMap { first, second in
        Bool?.allCases.map { third in (first, second, third) }
    }
}
