namespace Sentinel.Domain.Entities.Telemetry;

public class MetricValue
{
    public long Id { get; set; }

    public long ItemId { get; set; }

    public DateTime TimestampUtc { get; set; }

    public double Value { get; set; }
}