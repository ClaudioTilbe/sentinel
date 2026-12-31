using Sentinel.Domain.Enums.Discovery;

namespace Sentinel.Domain.Entities.Discovery;

public class DiscoveryCheck
{
    public long Id { get; set; }

    public long DiscoveryRuleId { get; set; }

    public long? CredentialId { get; set; }

    public string Name { get; set; } = string.Empty;

    public DiscoveryCheckType CheckType { get; set; }

    public int? Port { get; set; }

    public string? ParametersJson { get; set; }

    public int TimeoutSeconds { get; set; } = 5;

    public bool IsEnabled { get; set; } = true;
}