import Source
import Test

extension Source.Location {

    static func stub(
        fileID: String = "TestModule/File.swift",
        filePath: String? = nil,
        line: Int = 1,
        column: Int = 1
    ) -> Self {
        .init(fileID: fileID, filePath: filePath, line: Text.Line.Number(UInt(line)), column: Text.Line.Column(_unchecked: Cardinal(UInt(column))))
    }
}

extension Test.ID {

    static func stub(
        _ name: String,
        module: String = "TestModule",
        suite: String? = nil,
        line: Int = 1
    ) -> Self {
        .init(
            module: module,
            suite: suite,
            name: name,
            sourceLocation: .stub(line: line)
        )
    }
}

extension Test.Text {

    static func stub(_ string: String) -> Self {
        Self(string)
    }
}
