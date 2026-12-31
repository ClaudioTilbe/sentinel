using Sentinel.Domain.Enums.Notifications;

namespace Sentinel.Domain.Entities.Notifications;

public class Alert
{
    public long Id { get; set; }

    public long MonitoringEventId { get; set; }

    public long ActionOperationId { get; set; }

    public long MediaTypeId { get; set; }

    public long? UserId { get; set; }

    public string Destination { get; set; } = string.Empty;

    public string? Subject { get; set; }

    public string Message { get; set; } = string.Empty;

    public AlertStatus Status { get; set; }
        = AlertStatus.Pending;

    public int AttemptCount { get; set; }

    public int MaxAttempts { get; set; }

    public int RetryIntervalSeconds { get; set; }

    public DateTime CreatedAtUtc { get; set; }

    public DateTime ScheduledAtUtc { get; set; }

    public DateTime? NextAttemptAtUtc { get; set; }

    public DateTime? LastAttemptAtUtc { get; set; }

    public DateTime? SentAtUtc { get; set; }

    public DateTime? CompletedAtUtc { get; set; }

    public Guid? LockToken { get; set; }

    public DateTime? LockedUntilUtc { get; set; }

    public string? ProviderMessageId { get; set; }

    public string? LastError { get; set; }

    public bool IsCompleted =>
        Status is AlertStatus.Sent
            or AlertStatus.Failed
            or AlertStatus.Cancelled;
}