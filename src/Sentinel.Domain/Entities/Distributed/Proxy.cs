using Sentinel.Domain.Enums.Distributed;

namespace Sentinel.Domain.Entities.Distributed;

public class Proxy
{
    public long Id { get; set; }

    public Guid RegistrationId { get; set; }

    public long? CredentialId { get; set; }

    public string Name { get; set; } = string.Empty;

    public string DisplayName { get; set; } = string.Empty;

    public string? Description { get; set; }

    public string? Address { get; set; }

    public int? Port { get; set; }

    public ProxyMode Mode { get; set; }

    public string? SoftwareVersion { get; set; }

    public NodeStatus Status { get; set; } = NodeStatus.Unknown;

    public int HeartbeatIntervalSeconds { get; set; } = 30;

    public long ConfigurationVersion { get; set; } = 1;

    public long? AppliedConfigurationVersion { get; set; }

    public DateTime? LastSeenAtUtc { get; set; }

    public DateTime? LastConfigurationSyncAtUtc { get; set; }

    public bool IsEnabled { get; set; } = true;

    public DateTime CreatedAtUtc { get; set; }

    public DateTime? UpdatedAtUtc { get; set; }
}