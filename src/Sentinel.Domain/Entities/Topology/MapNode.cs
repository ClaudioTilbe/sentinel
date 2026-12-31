using Sentinel.Domain.Enums.Topology;

namespace Sentinel.Domain.Entities.Topology;

public class MapNode
{
    public long Id { get; set; }

    public long NetworkMapId { get; set; }

    public long? HostId { get; set; }

    public long? HostGroupId { get; set; }

    public long? LinkedNetworkMapId { get; set; }

    public MapNodeType NodeType { get; set; }

    public string? Label { get; set; }

    public string? IconKey { get; set; }

    public string? AssetKey { get; set; }

    public decimal PositionX { get; set; }

    public decimal PositionY { get; set; }

    public decimal Width { get; set; } = 64m;

    public decimal Height { get; set; } = 64m;

    public decimal Rotation { get; set; }

    public int ZIndex { get; set; }

    public string? StyleJson { get; set; }

    public bool IsLocked { get; set; }

    public bool IsVisible { get; set; } = true;

    public DateTime CreatedAtUtc { get; set; }

    public DateTime? UpdatedAtUtc { get; set; }

    public byte[] RowVersion { get; set; }
        = Array.Empty<byte>();
}