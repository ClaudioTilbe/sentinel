namespace Sentinel.Domain.Entities.Topology;

public class NetworkMap
{
    public long Id { get; set; }

    public long? CreatedByUserId { get; set; }

    public string Name { get; set; } = string.Empty;

    public string? Description { get; set; }

    public int Width { get; set; } = 1920;

    public int Height { get; set; } = 1080;

    public string? BackgroundColor { get; set; }

    public string? BackgroundAssetKey { get; set; }

    public int GridSize { get; set; } = 20;

    public bool ShowGrid { get; set; } = true;

    public bool SnapToGrid { get; set; } = true;

    public bool IsEnabled { get; set; } = true;

    public DateTime CreatedAtUtc { get; set; }

    public DateTime? UpdatedAtUtc { get; set; }

    public byte[] RowVersion { get; set; }
        = Array.Empty<byte>();
}