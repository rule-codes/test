public import Tagged

extension Tagged where Tag == Test.Event, Underlying == Swift::String {

    public static var run: Test.Event.Scope {
        Test.Event.Scope(name: "run")
    }

    public static var test: Test.Event.Scope {
        Test.Event.Scope(name: "test")
    }

    public static var `case`: Test.Event.Scope {
        Test.Event.Scope(name: "case")
    }

    public static let planCreated: Self = "planCreated"

    public static let expectationChecked: Self = "expectationChecked"

    public static let issueRecorded: Self = "issueRecorded"

    public static let attachmentRecorded: Self = "attachmentRecorded"
}
