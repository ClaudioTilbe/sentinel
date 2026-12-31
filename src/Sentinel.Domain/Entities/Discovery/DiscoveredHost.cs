using Sentinel.Domain.Enums.Discovery;

namespace Sentinel.Domain.Entities.Discovery;

public class DiscoveredHost
{
    public long Id { get; set; }

    public long DiscoveryRuleId { get; set; }

    public long? HostId { get; set; }

    public string IpAddress { get; set; } = string.Empty;

    public string? DnsName { get; set; }

    public string? MacAddress { get; set; }

    public string? SystemName { get; set; }

    public string? SystemDescription { get; set; }

    public DiscoveryStatus Status { get; set; }
        = DiscoveryStatus.Unknown;

    public int ConsecutiveFailures { get; set; }

    public DateTime FirstSeenAtUtc { get; set; }

    public DateTime LastSeenAtUtc { get; set; }

    public DateTime LastCheckedAtUtc { get; set; }

    public DateTime? LastStatusChangeAtUtc { get; set; }

    public DateTime? ImportedAtUtc { get; set; }

    public bool IsImported => HostId.HasValue;
}