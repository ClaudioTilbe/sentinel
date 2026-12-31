using Sentinel.Domain.Enums.Events;
using Sentinel.Domain.Enums.Notifications;

namespace Sentinel.Domain.Entities.Notifications;

public class Action
{
    public long Id { get; set; }

    public string Name { get; set; } = string.Empty;

    public string? Description { get; set; }

    public EventType EventType { get; set; }

    public ActionEvaluationMode EvaluationMode { get; set; }
        = ActionEvaluationMode.And;

    public bool IsEnabled { get; set; } = true;

    public DateTime CreatedAtUtc { get; set; }

    public DateTime? UpdatedAtUtc { get; set; }
}