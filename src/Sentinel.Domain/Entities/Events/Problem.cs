using Sentinel.Domain.Enums.Monitoring;

namespace Sentinel.Domain.Entities.Events;

public class Problem
{
    public long Id { get; set; }

    public long TriggerId { get; set; }

    public long OpeningEventId { get; set; }

    public long? RecoveryEventId { get; set; }

    public DateTime StartedAtUtc { get; set; }

    public DateTime? ResolvedAtUtc { get; set; }

    public TriggerSeverity Severity { get; set; }

    public bool IsAcknowledged { get; set; }

    public bool IsResolved => ResolvedAtUtc.HasValue;
}