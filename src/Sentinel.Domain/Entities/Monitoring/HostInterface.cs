using Sentinel.Domain.Enums.Monitoring;

namespace Sentinel.Domain.Entities.Monitoring;

public class HostInterface
{
    public long Id { get; set; }

    public long HostId { get; set; }

    public long? CredentialId { get; set; }

    public string Address { get; set; } = string.Empty;

    public int? Port { get; set; }

    public InterfaceType InterfaceType { get; set; }

    public bool IsPrimary { get; set; }
}