import SwiftUI
import WidgetKit

/// Every desktop widget. To add one, list it here.
@main
struct MacWidgetsBundle: WidgetBundle {
    var body: some Widget {
        WorldClockWidget()
        USMarketWidget()
        RideWidget()
        UsageWidget()
    }
}
