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
}

extension Tagged where Tag == Test.Event, Underlying == Swift::String {

    @available(*, deprecated, renamed: "run.started")
    public static var runStarted: Self { run.started }

    @available(*, deprecated, renamed: "run.ended")
    public static var runEnded: Self { run.ended }

    @available(*, deprecated, renamed: "test.started")
    public static var testStarted: Self { test.started }

    @available(*, deprecated, renamed: "test.ended")
    public static var testEnded: Self { test.ended }

    @available(*, deprecated, renamed: "test.skipped")
    public static var testSkipped: Self { test.skipped }

    @available(*, deprecated, renamed: "case.started")
    public static var caseStarted: Self { `case`.started }

    @available(*, deprecated, renamed: "case.ended")
    public static var caseEnded: Self { `case`.ended }
}
