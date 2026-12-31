using Sentinel.Domain.Enums.Monitoring;

namespace Sentinel.Domain.Entities.Templates;

public class TemplateTrigger
{
    public long Id { get; set; }

    public long TemplateId { get; set; }

    public string Name { get; set; } = string.Empty;

    public TriggerSeverity Severity { get; set; }

    public TriggerOperator Operator { get; set; }

    public TriggerAggregation Aggregation { get; set; }

    public double Threshold { get; set; }

    public double? RecoveryThreshold { get; set; }

    public int? EvaluationWindowSeconds { get; set; }

    public bool IsEnabled { get; set; } = true;
}