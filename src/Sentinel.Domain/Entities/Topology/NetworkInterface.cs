using Sentinel.Domain.Enums.Topology;

namespace Sentinel.Domain.Entities.Topology;

public class NetworkInterface
{
    public long Id { get; set; }

    public long HostId { get; set; }

    public int? InterfaceIndex { get; set; }

    public string Name { get; set; } = string.Empty;

    public string? Alias { get; set; }

    public string? Description { get; set; }

    public NetworkInterfaceType InterfaceType { get; set; }
        = NetworkInterfaceType.Unknown;

    public string? MacAddress { get; set; }

    public int? Mtu { get; set; }

    public long? SpeedBps { get; set; }

    public InterfaceAdministrativeStatus AdministrativeStatus { get; set; }
        = InterfaceAdministrativeStatus.Unknown;

    public InterfaceOperationalStatus OperationalStatus { get; set; }
        = InterfaceOperationalStatus.Unknown;

    public bool IsDiscovered { get; set; }

    public bool IsEnabled { get; set; } = true;

    public DateTime? LastSeenAtUtc { get; set; }

    public DateTime? LastStatusChangeAtUtc { get; set; }

    public DateTime CreatedAtUtc { get; set; }

    public DateTime? UpdatedAtUtc { get; set; }
}