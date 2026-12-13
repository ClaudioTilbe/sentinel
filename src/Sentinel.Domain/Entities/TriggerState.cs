using Sentinel.Domain.Enums;

namespace Sentinel.Domain.Entities;

public class TriggerState
{
    public long TriggerId { get; set; }

    public TriggerStatus Status { get; set; } = TriggerStatus.Unknown;

    public DateTime? LastEvaluationAtUtc { get; set; }

    public DateTime? LastChangeAtUtc { get; set; }
}