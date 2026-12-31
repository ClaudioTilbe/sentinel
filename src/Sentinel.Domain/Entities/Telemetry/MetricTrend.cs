namespace Sentinel.Domain.Entities.Telemetry;

public class MetricTrend
{
    public long ItemId { get; set; }

    public DateTime HourUtc { get; set; }

    public long Count { get; set; }

    public double Minimum { get; set; }

    public double Maximum { get; set; }

    public double Average { get; set; }
}