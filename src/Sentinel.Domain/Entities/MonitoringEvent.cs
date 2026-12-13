using Sentinel.Domain.Enums;

namespace Sentinel.Domain.Entities;

public class MonitoringEvent
{
    public long Id { get; set; }

    public long TriggerId { get; set; }

    public EventType Type { get; set; }

    public DateTime OccurredAtUtc { get; set; }

    public required string Message { get; set; }
}