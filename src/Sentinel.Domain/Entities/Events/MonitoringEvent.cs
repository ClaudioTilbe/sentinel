using Sentinel.Domain.Enums.Events;

namespace Sentinel.Domain.Entities.Events;

public class MonitoringEvent
{
    public long Id { get; set; }

    public long TriggerId { get; set; }

    public EventType Type { get; set; }

    public DateTime OccurredAtUtc { get; set; }

    public string Message { get; set; } = string.Empty;
}