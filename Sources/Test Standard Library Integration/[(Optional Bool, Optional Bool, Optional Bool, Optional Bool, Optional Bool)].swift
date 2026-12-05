extension [(Bool?, Bool?, Bool?, Bool?, Bool?)] {

    public static let allCases: Self = [(Bool?, Bool?, Bool?, Bool?)].allCases.flatMap {
        first,
        second,
        third,
        fourth in
        Bool?.allCases.map { fifth in (first, second, third, fourth, fifth) }
    }
}
