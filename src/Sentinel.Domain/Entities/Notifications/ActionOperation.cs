namespace Sentinel.Domain.Entities.Notifications;

public class ActionOperation
{
    public long Id { get; set; }

    public long ActionId { get; set; }

    public long MediaTypeId { get; set; }

    public long? UserId { get; set; }

    public string? Destination { get; set; }

    public string? SubjectTemplate { get; set; }

    public string MessageTemplate { get; set; } = string.Empty;

    public int ExecutionOrder { get; set; } = 1;

    public int DelaySeconds { get; set; }

    public bool IsEnabled { get; set; } = true;
}