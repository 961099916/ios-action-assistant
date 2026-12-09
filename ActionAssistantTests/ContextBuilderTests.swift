import XCTest
@testable import ActionAssistant

final class ContextBuilderTests: XCTestCase {
    func testFixtureAggregatesSleepRHRAndHRV() throws {
        let raw = HealthContextFixture.overnightWithHRV()
        let context = ContextBuilder.build(from: raw)
        let expected = HealthContextFixture.expectedMinutesWithHRV()

        XCTAssertEqual(context.sleepMinutesLastNight, expected.sleep)
        XCTAssertEqual(context.deepMinutes, expected.deep)
        XCTAssertEqual(context.coreOrLightMinutes, expected.core)
        XCTAssertEqual(context.remMinutes, expected.rem)
        XCTAssertEqual(context.awakeMinutes, expected.awake)
        XCTAssertEqual(context.restingHeartRate, expected.rhr)
        XCTAssertEqual(context.hrvSDNN, expected.hrv)
        XCTAssertNotNil(context.sleepStart)
        XCTAssertNotNil(context.sleepEnd)
        XCTAssertTrue(context.hasAnyPrimaryMetric)
    }

    func testMissingHRVDoesNotThrowAndStaysNil() throws {
        let raw = HealthContextFixture.overnightWithoutHRV()
        let context = ContextBuilder.build(from: raw)
        let expected = HealthContextFixture.expectedMinutesWithHRV()

        XCTAssertEqual(context.sleepMinutesLastNight, expected.sleep)
        XCTAssertEqual(context.restingHeartRate, expected.rhr)
        XCTAssertNil(context.hrvSDNN)
    }

    func testEmptyRawYieldsEmptyPrimaryMetrics() {
        let raw = HealthRawSnapshot(asOf: Date())
        let context = ContextBuilder.build(from: raw)
        XCTAssertNil(context.sleepMinutesLastNight)
        XCTAssertNil(context.restingHeartRate)
        XCTAssertNil(context.hrvSDNN)
        XCTAssertFalse(context.hasAnyPrimaryMetric)
    }

    func testFixtureJSONRoundTrip() throws {
        let raw = HealthContextFixture.overnightWithHRV()
        let data = try HealthContextFixture.encodeJSON(raw)
        let decoded = try HealthContextFixture.decodeJSON(data)
        let context = ContextBuilder.build(from: decoded)
        XCTAssertEqual(context.sleepMinutesLastNight, 405)
        XCTAssertEqual(context.hrvSDNN, 42)
    }
}
