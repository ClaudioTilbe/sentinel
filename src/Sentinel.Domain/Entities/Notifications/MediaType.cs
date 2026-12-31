using Sentinel.Domain.Enums.Notifications;

namespace Sentinel.Domain.Entities.Notifications;

public class MediaType
{
    public long Id { get; set; }

    public long? CredentialId { get; set; }

    public string Name { get; set; } = string.Empty;

    public string? Description { get; set; }

    public NotificationChannelType ChannelType { get; set; }

    public string? ParametersJson { get; set; }

    public int MaxAttempts { get; set; } = 3;

    public int RetryIntervalSeconds { get; set; } = 60;

    public int TimeoutSeconds { get; set; } = 30;

    public bool IsEnabled { get; set; } = true;

    public DateTime CreatedAtUtc { get; set; }

    public DateTime? UpdatedAtUtc { get; set; }
}