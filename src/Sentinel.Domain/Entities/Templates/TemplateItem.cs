using Sentinel.Domain.Enums.Monitoring;

namespace Sentinel.Domain.Entities.Templates;

public class TemplateItem
{
    public long Id { get; set; }

    public long TemplateId { get; set; }

    public string Name { get; set; } = string.Empty;

    public string Key { get; set; } = string.Empty;

    public ItemType ItemType { get; set; }

    public MetricValueType ValueType { get; set; }

    public string? ParametersJson { get; set; }

    public string? Unit { get; set; }

    public int IntervalSeconds { get; set; } = 60;

    public int TimeoutSeconds { get; set; } = 5;

    public int HistoryRetentionDays { get; set; } = 30;

    public bool IsEnabled { get; set; } = true;
}