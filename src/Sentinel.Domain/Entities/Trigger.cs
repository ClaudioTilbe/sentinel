using Sentinel.Domain.Enums;

namespace Sentinel.Domain.Entities;

public class Trigger
{
    public long Id { get; set; }

    public required string Name { get; set; }

    public TriggerSeverity Severity { get; set; }

    public TriggerOperator Operator { get; set; }

    public TriggerAggregation Aggregation { get; set; }

    public double Threshold { get; set; }

    public double? RecoveryThreshold { get; set; }

    public int? EvaluationWindowSeconds { get; set; }

    public bool IsEnabled { get; set; } = true;
}