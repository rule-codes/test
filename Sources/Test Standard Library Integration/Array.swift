extension Array<(Bool?, Bool?)> {

    public static let allCases: Self = Bool?.allCases.flatMap { first in
        Bool?.allCases.map { second in (first, second) }
    }
}

extension Array<(Bool?, Bool?, Bool?)> {

    public static let allCases: Self = [(Bool?, Bool?)].allCases.flatMap { first, second in
        Bool?.allCases.map { third in (first, second, third) }
    }
}

extension Array<(Bool?, Bool?, Bool?, Bool?)> {

    public static let allCases: Self = [(Bool?, Bool?, Bool?)].allCases.flatMap {
        first,
        second,
        third in
        Bool?.allCases.map { fourth in (first, second, third, fourth) }
    }
}

extension Array<(Bool?, Bool?, Bool?, Bool?, Bool?)> {

    public static let allCases: Self = [(Bool?, Bool?, Bool?, Bool?)].allCases.flatMap {
        first,
        second,
        third,
        fourth in
        Bool?.allCases.map { fifth in (first, second, third, fourth, fifth) }
    }
}

extension Array<(Bool?, Bool?, Bool?, Bool?, Bool?, Bool?)> {

    public static let allCases: Self = [(Bool?, Bool?, Bool?, Bool?, Bool?)].allCases.flatMap {
        first,
        second,
        third,
        fourth,
        fifth in
        Bool?.allCases.map { sixth in (first, second, third, fourth, fifth, sixth) }
    }

}
