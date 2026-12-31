using Sentinel.Domain.Enums.Monitoring;
using Sentinel.Domain.Enums.Notifications;

namespace Sentinel.Domain.Entities.Notifications;

public class ActionCondition
{
    public long Id { get; set; }

    public long ActionId { get; set; }

    public ActionConditionType ConditionType { get; set; }

    public ActionConditionOperator Operator { get; set; }

    public TriggerSeverity? SeverityValue { get; set; }

    public long? HostId { get; set; }

    public long? HostGroupId { get; set; }

    public long? TriggerId { get; set; }

    public string? TextValue { get; set; }
}