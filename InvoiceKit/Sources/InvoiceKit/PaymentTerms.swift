import Foundation

/// Payment terms in days ("Net 14"): the due date from the issue date, and the terms an edited due date amounts
/// to. Counted in whole calendar days in the calendar's time zone.
public enum PaymentTerms {
    public static func dueDate(issued: Date, days: Int, calendar: Calendar) -> Date {
        calendar.date(byAdding: .day, value: days, to: issued) ?? issued
    }

    /// The whole days from the issue date to the due date, ignoring the time of day.
    public static func days(issued: Date, due: Date, calendar: Calendar) -> Int {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: issued), to: calendar.startOfDay(for: due))
            .day ?? 0
    }

    /// "Overdue 9 days": whole days since the due date, never negative.
    public static func daysOverdue(due: Date, today: Date, calendar: Calendar) -> Int {
        max(0, days(issued: due, due: today, calendar: calendar))
    }
}
