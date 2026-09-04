import ActivityKit
import Foundation

@MainActor
final class WorkoutLiveActivityController {
    static let shared = WorkoutLiveActivityController()

    /// The running activity, kept as a reference. `Activity.activities` is a
    /// cross-process query, and the store refreshes the activity after every
    /// change of the plan — several times per logged set.
    private var activity: Activity<WorkoutActivityAttributes>?
    /// Whether the list of activities has been looked at in this run. Before
    /// that, "no activity" only means "not started here": one from an earlier
    /// run may still be on screen.
    private var didLookForExistingActivities = false
    private var restEndDate: Date?

    private init() {}

    func refresh(for plan: WorkoutPlan) {
        guard let state = WorkoutActivitySnapshot.contentState(for: plan, restEndDate: restEndDate) else {
            end()
            return
        }

        let content = ActivityContent(state: state, staleDate: restEndDate)

        if let activity = activeActivity(for: plan) {
            Task {
                await activity.update(content)
            }
            return
        }

        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }

        do {
            let attributes = WorkoutActivityAttributes(planIDString: plan.id.uuidString)
            activity = try Activity.request(attributes: attributes, content: content, pushType: nil)
            didLookForExistingActivities = true
        } catch {
            activity = nil
        }
    }

    func setRest(seconds: Int, for plan: WorkoutPlan) {
        restEndDate = seconds > 0 ? Date().addingTimeInterval(TimeInterval(seconds)) : nil
        refresh(for: plan)
    }

    func clearRest(for plan: WorkoutPlan) {
        restEndDate = nil
        refresh(for: plan)
    }

    func end() {
        restEndDate = nil

        // Outside a workout this runs after every change of the plan. Once it
        // is known that nothing is live, there is nothing left to ask.
        if didLookForExistingActivities, activity == nil {
            return
        }

        let activities = Activity<WorkoutActivityAttributes>.activities
        activity = nil
        didLookForExistingActivities = true

        Task {
            for activity in activities {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
        }
    }

    private func activeActivity(for plan: WorkoutPlan) -> Activity<WorkoutActivityAttributes>? {
        if let activity, activity.activityState == .active {
            return activity
        }

        let matching = Activity<WorkoutActivityAttributes>.activities.first {
            $0.attributes.planIDString == plan.id.uuidString
        }
        activity = matching
        didLookForExistingActivities = true
        return matching
    }
}
