using Sentinel.Domain.Enums;

namespace Sentinel.Domain.Entities;

public class HostInterface
{
    public long Id { get; set; }

    public long HostId { get; set; }

    public required string Address { get; set; }

    public int? Port { get; set; }

    public InterfaceType InterfaceType { get; set; }

    public bool IsPrimary { get; set; }
}