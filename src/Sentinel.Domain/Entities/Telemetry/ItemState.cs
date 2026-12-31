using Sentinel.Domain.Enums.Telemetry;

namespace Sentinel.Domain.Entities.Telemetry;

public class ItemState
{
    public long ItemId { get; set; }

    public double? LastValue { get; set; }

    public DateTime? LastCheckAtUtc { get; set; }

    public DateTime? LastSuccessAtUtc { get; set; }

    public ItemStatus Status { get; set; } = ItemStatus.Unknown;

    public int ConsecutiveFailures { get; set; }

    public string? LastError { get; set; }
}