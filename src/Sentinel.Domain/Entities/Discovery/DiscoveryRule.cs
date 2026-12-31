using Sentinel.Domain.Enums.Discovery;

namespace Sentinel.Domain.Entities.Discovery;

public class DiscoveryRule
{
    public long Id { get; set; }

    public long? ProxyId { get; set; }

    public string Name { get; set; } = string.Empty;

    public string? Description { get; set; }

    public string IpRange { get; set; } = string.Empty;

    public int IntervalSeconds { get; set; } = 1800;

    public int MaxConcurrency { get; set; } = 16;

    public DiscoveryRuleStatus Status { get; set; }
        = DiscoveryRuleStatus.Idle;

    public DateTime? LastExecutionStartedAtUtc { get; set; }

    public DateTime? LastExecutionCompletedAtUtc { get; set; }

    public DateTime? LastSuccessfulExecutionAtUtc { get; set; }

    public string? LastError { get; set; }

    public bool IsEnabled { get; set; } = true;

    public DateTime CreatedAtUtc { get; set; }

    public DateTime? UpdatedAtUtc { get; set; }
}