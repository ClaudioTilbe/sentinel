using Sentinel.Domain.Enums.Monitoring;

namespace Sentinel.Domain.Entities.Notifications;

public class UserMedia
{
    public long Id { get; set; }

    public long UserId { get; set; }

    public long MediaTypeId { get; set; }

    public string Destination { get; set; } = string.Empty;

    public TriggerSeverity MinimumSeverity { get; set; }
        = TriggerSeverity.Information;

    public bool IsEnabled { get; set; } = true;

    public DateTime CreatedAtUtc { get; set; }
}