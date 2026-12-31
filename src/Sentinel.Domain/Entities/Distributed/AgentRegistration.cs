using Sentinel.Domain.Enums.Distributed;

namespace Sentinel.Domain.Entities.Distributed;

public class AgentRegistration
{
    public long Id { get; set; }

    public long HostId { get; set; }

    public Guid RegistrationId { get; set; }

    public long? CredentialId { get; set; }

    public string? MachineName { get; set; }

    public string? OperatingSystem { get; set; }

    public string? Architecture { get; set; }

    public string? SoftwareVersion { get; set; }

    public NodeStatus Status { get; set; } = NodeStatus.Unknown;

    public int HeartbeatIntervalSeconds { get; set; } = 30;

    public long ConfigurationVersion { get; set; } = 1;

    public long? AppliedConfigurationVersion { get; set; }

    public DateTime? LastSeenAtUtc { get; set; }

    public DateTime? LastConfigurationSyncAtUtc { get; set; }

    public bool IsEnabled { get; set; } = true;

    public DateTime RegisteredAtUtc { get; set; }

    public DateTime? UpdatedAtUtc { get; set; }
}