using Sentinel.Domain.Enums.Discovery;

namespace Sentinel.Domain.Entities.Discovery;

public class DiscoveredService
{
    public long Id { get; set; }

    public long DiscoveryRuleId { get; set; }

    public long DiscoveredHostId { get; set; }

    public long DiscoveryCheckId { get; set; }

    public string? ServiceName { get; set; }

    public string? ServiceValue { get; set; }

    public DiscoveryStatus Status { get; set; }
        = DiscoveryStatus.Unknown;

    public int ConsecutiveFailures { get; set; }

    public DateTime FirstSeenAtUtc { get; set; }

    public DateTime LastSeenAtUtc { get; set; }

    public DateTime LastCheckedAtUtc { get; set; }

    public DateTime? LastStatusChangeAtUtc { get; set; }

    public string? LastError { get; set; }
}