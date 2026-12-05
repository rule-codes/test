extension [(Bool?, Bool?, Bool?, Bool?, Bool?, Bool?)] {

    public static let allCases: Self = [(Bool?, Bool?, Bool?, Bool?, Bool?)].allCases.flatMap {
        first,
        second,
        third,
        fourth,
        fifth in
        Bool?.allCases.map { sixth in (first, second, third, fourth, fifth, sixth) }
    }

}
