using Sentinel.Domain.Enums;

namespace Sentinel.Domain.Entities;

public class Item
{
    public long Id { get; set; }

    public long HostId { get; set; }

    public long? HostInterfaceId { get; set; }

    public required string Name { get; set; }

    public required string Key { get; set; }

    public ItemType ItemType { get; set; }

    public MetricValueType ValueType { get; set; }

    public string? ParametersJson { get; set; }

    public string? Unit { get; set; }

    public int IntervalSeconds { get; set; } = 60;

    public int TimeoutSeconds { get; set; } = 5;

    public int HistoryRetentionDays { get; set; } = 30;

    public bool IsEnabled { get; set; } = true;
}