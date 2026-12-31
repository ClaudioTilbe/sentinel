using Sentinel.Domain.Enums.Topology;

namespace Sentinel.Domain.Entities.Topology;

public class MapLink
{
    public long Id { get; set; }

    public long NetworkMapId { get; set; }

    public long SourceNodeId { get; set; }

    public long TargetNodeId { get; set; }

    public long? SourceNetworkInterfaceId { get; set; }

    public long? TargetNetworkInterfaceId { get; set; }

    public long? TriggerId { get; set; }

    public string? Label { get; set; }

    public MapLinkType LinkType { get; set; }

    public MapLineStyle LineStyle { get; set; }
        = MapLineStyle.Solid;

    public decimal LineWidth { get; set; } = 2m;

    public string? LineColor { get; set; }

    public string? ProblemColor { get; set; }

    public long? CapacityBps { get; set; }

    public string? StyleJson { get; set; }

    public bool IsDiscovered { get; set; }

    public bool IsVisible { get; set; } = true;

    public DateTime CreatedAtUtc { get; set; }

    public DateTime? UpdatedAtUtc { get; set; }

    public byte[] RowVersion { get; set; }
        = Array.Empty<byte>();
}