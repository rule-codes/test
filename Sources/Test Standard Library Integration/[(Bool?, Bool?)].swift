extension [(Bool?, Bool?)] {

    public static let allCases: Self = Bool?.allCases.flatMap { first in
        Bool?.allCases.map { second in (first, second) }
    }
}
