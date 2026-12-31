namespace Sentinel.Domain.Enums.Notifications;

public enum AlertStatus
{
    Pending = 0,
    Processing = 1,
    Sent = 2,
    Failed = 3,
    RetryScheduled = 4,
    Cancelled = 5
}